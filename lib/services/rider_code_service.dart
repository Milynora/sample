import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';
import '../model/rider_code.dart';
import '../model/station.dart';
import 'base_service.dart';

class _RiderCounts {
  const _RiderCounts({required this.joined, required this.pending});

  final int joined;
  final int pending;
}

class _RiderLimitReached implements Exception {}

class _StationUnavailable implements Exception {}

class _InvalidInvite implements Exception {}

class _UsedInvite implements Exception {}

class _CodeCollision implements Exception {}

// Rider invite codes. Unused codes reserve rider slots until they are deleted
// or redeemed.
class RiderCodeService extends BaseService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('riderCodes');

  DocumentReference<Map<String, dynamic>> _counter(String stationId) =>
      _db.collection('stations').doc(stationId).collection('counters').doc(
        'riders',
      );

  // Joined riders first, then unused codes
  Stream<List<RiderCode>> watchForStation(String stationId) {
    return _col.where('stationId', isEqualTo: stationId).snapshots().map((
      snap,
    ) {
      final list = snap.docs
          .map((d) => RiderCode.fromMap(d.id, d.data()))
          .toList();
      list.sort((a, b) {
        if (a.used != b.used) return a.used ? -1 : 1;
        return a.riderName.toLowerCase().compareTo(b.riderName.toLowerCase());
      });
      return list;
    });
  }

  // e.g. RIDER-K7M2QX (no look-alike letters or numbers)
  String _makeCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final random = Random();
    final tail = List.generate(
      6,
      (_) => chars[random.nextInt(chars.length)],
    ).join();
    return 'RIDER-$tail';
  }

  Future<_RiderCounts> _readCounts(String stationId) async {
    final snapshot = await _col.where('stationId', isEqualTo: stationId).get();
    var joined = 0;
    var pending = 0;
    for (final doc in snapshot.docs) {
      if (doc.data()['used'] == true) {
        joined++;
      } else {
        pending++;
      }
    }
    return _RiderCounts(joined: joined, pending: pending);
  }

  _RiderCounts _countsFrom(
    Map<String, dynamic>? stored,
    _RiderCounts fallback,
  ) {
    final joined = stored?['joinedRiders'];
    final pending = stored?['pendingInvites'];
    return _RiderCounts(
      joined: joined is num ? joined.toInt() : fallback.joined,
      pending: pending is num ? pending.toInt() : fallback.pending,
    );
  }

  bool _isStationAvailable(Station station) =>
      station.status == StationStatus.active && !station.isExpired;

  // Returns the new code, or null if it failed (see errorMessage).
  Future<String?> createCode(String stationId) async {
    clearError();
    if (stationId.isEmpty) {
      setError('station-unavailable', 'Your station could not be found.');
      return null;
    }

    try {
      final baseline = await _readCounts(stationId);
      final stationRef = _db.collection('stations').doc(stationId);
      final counterRef = _counter(stationId);

      for (var attempt = 0; attempt < 5; attempt++) {
        final code = _makeCode();
        final codeRef = _col.doc(code);
        try {
          await _db.runTransaction<void>((transaction) async {
            final stationSnapshot = await transaction.get(stationRef);
            final counterSnapshot = await transaction.get(counterRef);
            final codeSnapshot = await transaction.get(codeRef);
            if (codeSnapshot.exists) throw _CodeCollision();
            if (!stationSnapshot.exists || stationSnapshot.data() == null) {
              throw _StationUnavailable();
            }

            final station = Station.fromMap(
              stationId,
              stationSnapshot.data()!,
            );
            if (!_isStationAvailable(station)) throw _StationUnavailable();

            final counts = _countsFrom(counterSnapshot.data(), baseline);
            if (!RiderCapacity.canInvite(
              riderLimit: station.riderLimit,
              joinedRiders: counts.joined,
              pendingInvites: counts.pending,
            )) {
              throw _RiderLimitReached();
            }

            transaction.set(counterRef, {
              'joinedRiders': counts.joined,
              'pendingInvites': counts.pending + 1,
              'lastCode': code,
            }, SetOptions(merge: true));
            transaction.set(codeRef, {
              'stationId': stationId,
              'used': false,
              'usedBy': '',
              'riderName': '',
              'createdAt': FieldValue.serverTimestamp(),
            });
          });
          return code;
        } on _CodeCollision {
          if (attempt == 4) {
            setError(
              'code-generation-failed',
              'Could not create a unique invite code. Please try again.',
            );
            return null;
          }
        }
      }
      return null;
    } on _RiderLimitReached {
      setError(
        'rider-limit',
        'Your station has reached its rider limit. Upgrade your plan or remove a pending invite.',
      );
      return null;
    } on _StationUnavailable {
      setError(
        'station-unavailable',
        'Your station must be active to invite riders.',
      );
      return null;
    } on FirebaseException catch (e) {
      setFirestoreError(e);
      return null;
    } catch (_) {
      setError('unknown', 'Could not create a rider invite. Please try again.');
      return null;
    }
  }

  Future<bool> deleteCode(String code) async {
    clearError();
    try {
      final normalizedCode = code.trim().toUpperCase();
      final codeRef = _col.doc(normalizedCode);
      final initialSnapshot = await codeRef.get();
      final initialData = initialSnapshot.data();
      final stationId = initialData?['stationId'] as String?;
      if (!initialSnapshot.exists || stationId == null || stationId.isEmpty) {
        setError('invalid-code', 'This invite code could not be found.');
        return false;
      }
      final baseline = await _readCounts(stationId);
      final counterRef = _counter(stationId);

      await _db.runTransaction<void>((transaction) async {
        final codeSnapshot = await transaction.get(codeRef);
        final counterSnapshot = await transaction.get(counterRef);
        final data = codeSnapshot.data();
        if (!codeSnapshot.exists || data == null) throw _InvalidInvite();
        if (data['used'] == true) throw _UsedInvite();
        if (data['stationId'] != stationId) throw _InvalidInvite();

        final counts = _countsFrom(counterSnapshot.data(), baseline);
        transaction.set(counterRef, {
          'joinedRiders': counts.joined,
          'pendingInvites': counts.pending > 0 ? counts.pending - 1 : 0,
          'lastCode': normalizedCode,
        }, SetOptions(merge: true));
        transaction.delete(codeRef);
      });
      return true;
    } on _UsedInvite {
      setError(
        'invite-already-used',
        'Joined riders cannot be removed as invite codes.',
      );
      return false;
    } on _InvalidInvite {
      setError('invalid-code', 'This invite code could not be found.');
      return false;
    } on FirebaseException catch (e) {
      setFirestoreError(e);
      return false;
    } catch (_) {
      setError('unknown', 'Could not delete the invite. Please try again.');
      return false;
    }
  }

  Future<bool> redeemCode({
    required String code,
    required String userId,
    required String riderName,
    required Map<String, dynamic> Function(String stationId)
    userDataForStation,
  }) async {
    clearError();
    try {
      final normalizedCode = code.trim().toUpperCase();
      final codeRef = _col.doc(normalizedCode);
      final initialSnapshot = await codeRef.get();
      final initialData = initialSnapshot.data();
      final stationId = initialData?['stationId'] as String?;
      if (!initialSnapshot.exists ||
          initialData == null ||
          initialData['used'] == true ||
          stationId == null ||
          stationId.isEmpty) {
        throw _InvalidInvite();
      }

      // A new rider may not list invite codes (only the owner can), so the
      // counts come from the station's rider counter, read below.
      const baseline = _RiderCounts(joined: 0, pending: 0);
      final stationRef = _db.collection('stations').doc(stationId);
      final counterRef = _counter(stationId);
      final userRef = _db.collection('users').doc(userId);

      await _db.runTransaction<void>((transaction) async {
        final codeSnapshot = await transaction.get(codeRef);
        final stationSnapshot = await transaction.get(stationRef);
        final counterSnapshot = await transaction.get(counterRef);
        final data = codeSnapshot.data();
        if (!codeSnapshot.exists ||
            data == null ||
            data['used'] == true ||
            data['stationId'] != stationId) {
          throw _InvalidInvite();
        }
        if (!stationSnapshot.exists || stationSnapshot.data() == null) {
          throw _StationUnavailable();
        }

        final station = Station.fromMap(stationId, stationSnapshot.data()!);
        if (!_isStationAvailable(station)) throw _StationUnavailable();

        final counts = _countsFrom(counterSnapshot.data(), baseline);
        if (!RiderCapacity.canJoin(
          riderLimit: station.riderLimit,
          joinedRiders: counts.joined,
        )) {
          throw _RiderLimitReached();
        }

        transaction.set(counterRef, {
          'joinedRiders': counts.joined + 1,
          'pendingInvites': counts.pending > 0 ? counts.pending - 1 : 0,
          'lastCode': normalizedCode,
        }, SetOptions(merge: true));
        transaction.update(codeRef, {
          'used': true,
          'usedBy': userId,
          'riderName': riderName,
        });
        transaction.set(userRef, {
          ...userDataForStation(stationId),
          'riderInviteCode': normalizedCode,
        });
      });
      return true;
    } on _InvalidInvite {
      setError('invalid-code', 'Invalid or already used invite code.');
      return false;
    } on _RiderLimitReached {
      setError(
        'rider-limit',
        'Your station has reached its rider limit. Ask the station owner to upgrade the plan.',
      );
      return false;
    } on _StationUnavailable {
      setError(
        'station-unavailable',
        'This station is not active and cannot accept new riders.',
      );
      return false;
    } on FirebaseException catch (e) {
      setFirestoreError(e);
      return false;
    } catch (_) {
      setError('unknown', 'Could not join this station. Please try again.');
      return false;
    }
  }
}
