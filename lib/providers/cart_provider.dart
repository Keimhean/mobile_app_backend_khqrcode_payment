import 'package:flutter/foundation.dart';

import '../models/models.dart';

class CartItem {
  CartItem({
    required this.product,
    this.qty = 1,
    this.selectedColor,
    this.selectedSize,
  });

  final Product product;
  int qty;
  final String? selectedColor;
  final String? selectedSize;

  double get subtotal => product.price * qty;

  String get id => '${product.id}-${selectedColor ?? 'default'}-${selectedSize ?? 'default'}';
}

class CartProvider extends ChangeNotifier {
  final Map<String, CartItem> _items = {};

  List<CartItem> get items => _items.values.toList();
  bool get isEmpty => _items.isEmpty;
  int get count => _items.values.fold(0, (sum, item) => sum + item.qty);

  double get subtotal => _items.values.fold(0, (sum, item) => sum + item.subtotal);
  double get shipping => subtotal >= 50 ? 0 : 2.5;
  double get grandTotal => subtotal + shipping;

  void add(Product product, {String? color, String? size, int qty = 1}) {
    final key = '${product.id}-${color ?? 'default'}-${size ?? 'default'}';
    if (_items.containsKey(key)) {
      _items[key]!.qty += qty;
    } else {
      _items[key] = CartItem(
        product: product,
        qty: qty,
        selectedColor: color,
        selectedSize: size,
      );
    }
    notifyListeners();
  }

  void increment(String itemId) {
    final item = _items[itemId];
    if (item == null) return;
    item.qty += 1;
    notifyListeners();
  }

  void decrement(String itemId) {
    final item = _items[itemId];
    if (item == null) return;
    if (item.qty <= 1) {
      _items.remove(itemId);
    } else {
      item.qty -= 1;
    }
    notifyListeners();
  }

  void remove(String itemId) {
    _items.remove(itemId);
    notifyListeners();
  }

  void clear() {
    _items.clear();
    notifyListeners();
  }
}
