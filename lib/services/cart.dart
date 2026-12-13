import 'package:flutter/foundation.dart';

import '../model/product.dart';

class CartItem {
  final Product product;
  int qty;

  CartItem(this.product, this.qty);

  double get lineTotal => product.price * qty;
}

// The shopping cart: ONE shared copy for the whole app (like Sir's Userdata
// singleton). Screens listen to it with AnimatedBuilder(animation: Cart.instance).
class Cart extends ChangeNotifier {
  Cart._();
  static final Cart instance = Cart._();

  String? _stationId;
  final Map<String, CartItem> _items = {};

  List<CartItem> get items => _items.values.toList();
  bool get isEmpty => _items.isEmpty;
  int get count => _items.values.fold(0, (sum, i) => sum + i.qty);
  double get subtotal => _items.values.fold(0.0, (sum, i) => sum + i.lineTotal);
  int qtyOf(String productId) => _items[productId]?.qty ?? 0;

  void add(String stationId, Product product) {
    if (_stationId != stationId) {
      _items.clear(); // a cart belongs to one station only
      _stationId = stationId;
    }
    final item = _items[product.id];
    if (item == null) {
      _items[product.id] = CartItem(product, 1);
    } else if (item.qty < 99) {
      item.qty++;
    }
    notifyListeners();
  }

  void decrease(String productId) {
    final item = _items[productId];
    if (item == null) return;
    if (item.qty <= 1) {
      _items.remove(productId);
    } else {
      item.qty--;
    }
    notifyListeners();
  }

  void clear() {
    _items.clear();
    _stationId = null;
    notifyListeners();
  }
}
