import 'package:cloud_firestore/cloud_firestore.dart';

import '../model/product.dart';
import 'base_service.dart';

// Products live under each station: stations/{stationId}/products.
// That is what keeps every station's products separate (multi-tenant).
class ProductService extends BaseService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _col(String stationId) {
    return _db.collection('stations').doc(stationId).collection('products');
  }

  // Sorted in the app (by name), so no Firestore index is needed
  Stream<List<Product>> watchProducts(String stationId) {
    return _col(stationId).snapshots().map((snap) {
      final list =
          snap.docs.map((d) => Product.fromMap(d.id, d.data())).toList();
      list.sort(
          (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      return list;
    });
  }

  Future<bool> addProduct(String stationId, Product product) {
    return runGuarded(() async {
      await _col(stationId).add({
        ...product.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<bool> updateProduct(String stationId, Product product) {
    return runGuarded(() async {
      await _col(stationId).doc(product.id).update(product.toMap());
    });
  }

  Future<bool> setAvailability(
      String stationId, String productId, bool isAvailable) {
    return runGuarded(() async {
      await _col(stationId).doc(productId).update({'isAvailable': isAvailable});
    });
  }

  Future<bool> deleteProduct(String stationId, String productId) {
    return runGuarded(() async {
      await _col(stationId).doc(productId).delete();
    });
  }
}
