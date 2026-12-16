import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../core/constants.dart';
import '../model/app_user.dart';
import '../model/plan.dart';
import '../model/station.dart';
import '../model/subscription_request.dart';
import 'base_service.dart';
import 'rider_code_service.dart';
import 'station_service.dart';

// The three ways a new account can join H2Go: customer, owner, rider.
// Each one creates the users/{uid} document (the role comes from here,
// never from a button the user can fake).
class OnboardingService extends BaseService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final StationService _stations = StationService();

  Map<String, dynamic> _userData(
    User user,
    String name,
    String role,
    String? stationId, {
    String? phone,
    String? address,
    String? landmark,
  }) {
    final appUser = AppUser(
      uid: user.uid,
      name: name,
      email: user.email ?? '',
      role: role,
      stationId: stationId,
      phone: phone,
      address: address,
      landmark: landmark,
    );
    return {...appUser.toMap(), 'createdAt': FieldValue.serverTimestamp()};
  }

  DocumentReference<Map<String, dynamic>> _customerRef(String stationId, String uid) =>
      _db.collection('stations').doc(stationId).collection('customers').doc(uid);

  // e.g. "Trinity Star" -> TRIN-4821
  String _makeCode(String stationName) {
    final letters = stationName.toUpperCase().replaceAll(RegExp(r'[^A-Z]'), '');
    final prefix = '${letters}H2GO'.substring(0, 4);
    final number = 1000 + Random().nextInt(9000);
    return '$prefix-$number';
  }

  Future<String> _uniqueStationCode(String stationName) async {
    for (var i = 0; i < 5; i++) {
      final code = _makeCode(stationName);
      if (await _stations.findByCode(code) == null) return code;
    }
    return _makeCode(stationName);
  }

  Future<bool> joinAsCustomer({
    required User user,
    required String name,
    required String stationCode,
    String phone = '',
    String address = '',
    String landmark = '',
  }) async {
    clearError();
    try {
      final station = await _stations.findByCode(stationCode);
      if (station == null) {
        setError(_stations.errorCode ?? 'station-not-found',
            _stations.errorMessage ?? 'Station code not found.');
        return false;
      }
      if (station.status != StationStatus.active) {
        setError('station-inactive', 'This station is not accepting orders yet.');
        return false;
      }
      if (station.isExpired) {
        setError(
          'station-expired',
          'This station’s plan has expired. Please contact the station.',
        );
        return false;
      }
      final batch = _db.batch();
      batch.set(_db.collection('users').doc(user.uid),
          _userData(
            user,
            name,
            Roles.customer,
            station.id,
            phone: phone,
            address: address,
            landmark: landmark,
          ));
      batch.set(_customerRef(station.id, user.uid), {
        'name': name,
        'phone': phone,
        'address': address,
        'landmark': landmark,
        'createdAt': FieldValue.serverTimestamp(),
      });
      await batch.commit();
      return true;
    } on FirebaseException catch (e) {
      setFirestoreError(e);
      return false;
    } catch (_) {
      setError('unknown', 'Something went wrong. Please try again.');
      return false;
    }
  }

  // Customer registration (email account): saves the profile right after the
  // account is created, while the person is still signed in.
  Future<bool> createCustomerProfile({
    required User user,
    required String name,
    required String phone,
    required String address,
    String? landmark,
    required String stationId,
  }) {
    return runGuarded(() async {
      final batch = _db.batch();
      batch.set(
        _db.collection('users').doc(user.uid),
        _userData(user, name, Roles.customer, stationId,
            phone: phone, address: address, landmark: landmark),
      );
      // the owner sees this record in the Customers list
      batch.set(_customerRef(stationId, user.uid), {
        'name': name,
        'phone': phone,
        'address': address,
        'landmark': landmark ?? '',
        'createdAt': FieldValue.serverTimestamp(),
      });
      await batch.commit();
    });
  }

  // The invite code is a document in riderCodes/{code} made by the owner.
  Future<bool> joinAsRider({
    required User user,
    required String name,
    required String inviteCode,
  }) async {
    clearError();
    final riderCodeService = RiderCodeService();
    final success = await riderCodeService.redeemCode(
      code: inviteCode,
      userId: user.uid,
      riderName: name,
      userDataForStation: (stationId) =>
          _userData(user, name, Roles.rider, stationId),
    );
    if (!success) {
      setError(
        riderCodeService.errorCode ?? 'invalid-code',
        riderCodeService.errorMessage ?? 'Invalid or already used invite code.',
      );
    }
    return success;
  }

  // Creates the station AND the owner's user document together (batch =
  // both succeed or both fail).
  Future<bool> registerStation({
    required User user,
    required String name,
    required String stationName,
    required String address,
    required String contact,
    required double deliveryFee,
    String phone = '',
  }) async {
    clearError();
    try {
      final stationRef = _db.collection('stations').doc();
      final station = Station(
        id: stationRef.id,
        name: stationName,
        address: address,
        contact: contact,
        ownerId: user.uid,
        stationCode: await _uniqueStationCode(stationName),
        status: StationStatus.pending, // Super Admin approves later
        deliveryFee: deliveryFee,
      );
      final batch = _db.batch();
      batch.set(stationRef, {
        ...station.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      batch.set(
        _db.collection('users').doc(user.uid),
        _userData(user, name, Roles.owner, stationRef.id, phone: phone),
      );
      await batch.commit();
      return true;
    } on FirebaseException catch (e) {
      setFirestoreError(e);
      return false;
    } catch (_) {
      setError('unknown', 'Something went wrong. Please try again.');
      return false;
    }
  }

  // Full owner registration: station + owner profile + payment request in ONE
  // batch (all succeed or none). Called right after the account is created.
  Future<bool> registerStationWithPlan({
    required User user,
    required String ownerName,
    required String phone,
    required String stationName,
    required String address,
    required String contact,
    required double deliveryFee,
    required Plan plan,
    required String methodName,
    required String referenceNo,
    required String receiptUrl,
  }) {
    return runGuarded(() async {
      final stationRef = _db.collection('stations').doc();
      final station = Station(
        id: stationRef.id,
        name: stationName,
        address: address,
        contact: contact,
        ownerId: user.uid,
        stationCode: await _uniqueStationCode(stationName),
        status: StationStatus.pending, // Super Admin activates it
        deliveryFee: deliveryFee,
      );
      final request = SubscriptionRequest(
        stationId: stationRef.id,
        stationName: stationName,
        ownerId: user.uid,
        ownerName: ownerName,
        planId: plan.id,
        planName: plan.name,
        price: plan.price,
        durationDays: plan.durationDays,
        orderLimit: plan.orderLimit,
        riderLimit: plan.riderLimit,
        methodName: methodName,
        referenceNo: referenceNo,
        receiptUrl: receiptUrl,
      );
      final batch = _db.batch();
      batch.set(stationRef, {
        ...station.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      batch.set(
        _db.collection('users').doc(user.uid),
        _userData(user, ownerName, Roles.owner, stationRef.id, phone: phone),
      );
      batch.set(_db.collection('subscriptionRequests').doc(), {
        ...request.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      await batch.commit();
    });
  }
}
