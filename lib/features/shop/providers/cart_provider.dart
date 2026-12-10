import 'package:flutter/foundation.dart';

import '../../../core/config/app_config.dart';
import '../../shared/models/app_models.dart';

class CartItem {
  const CartItem({required this.product, required this.quantity});

  final Product product;
  final int quantity;

  double get lineTotal => product.price * quantity;

  CartItem withQuantity(int value) => CartItem(product: product, quantity: value);
}

/// Carrito de UNA sola tienda: cada pedido del backend pertenece a un negocio.
class CartProvider extends ChangeNotifier {
  static const int maxPerProduct = 99;

  final Map<String, CartItem> _items = <String, CartItem>{};
  String? _businessId;
  String? _shopName;

  List<CartItem> get items => _items.values.toList(growable: false);
  bool get isEmpty => _items.isEmpty;
  String? get businessId => _businessId;
  String? get shopName => _shopName;

  int get totalItems => _items.values.fold(0, (sum, item) => sum + item.quantity);
  double get subtotal => _items.values.fold(0, (sum, item) => sum + item.lineTotal);
  double get deliveryFee => isEmpty ? 0 : AppConfig.deliveryFeeFor(subtotal);
  double get total => subtotal + deliveryFee;

  /// Cuánto falta para el delivery gratis (0 si ya aplica).
  double get missingForFreeDelivery {
    final missing = AppConfig.freeDeliveryThreshold - subtotal;
    return missing > 0 ? missing : 0;
  }

  int quantityOf(String productId) => _items[productId]?.quantity ?? 0;

  /// true si agregar [product] obliga a vaciar el carrito (es de otra tienda).
  bool conflictsWith(Product product) =>
      _businessId != null && _items.isNotEmpty && _businessId != product.businessId;

  void add(Product product, {int quantity = 1, String? shopName}) {
    if (conflictsWith(product)) clear(notify: false);
    _businessId = product.businessId;
    _shopName = shopName ?? product.shopName ?? _shopName;
    final current = _items[product.id]?.quantity ?? 0;
    _items[product.id] = CartItem(
      product: product,
      quantity: (current + quantity).clamp(1, maxPerProduct),
    );
    notifyListeners();
  }

  void increment(String productId) {
    final item = _items[productId];
    if (item == null || item.quantity >= maxPerProduct) return;
    _items[productId] = item.withQuantity(item.quantity + 1);
    notifyListeners();
  }

  void decrement(String productId) {
    final item = _items[productId];
    if (item == null) return;
    if (item.quantity <= 1) {
      remove(productId);
      return;
    }
    _items[productId] = item.withQuantity(item.quantity - 1);
    notifyListeners();
  }

  void remove(String productId) {
    _items.remove(productId);
    if (_items.isEmpty) {
      _businessId = null;
      _shopName = null;
    }
    notifyListeners();
  }

  void clear({bool notify = true}) {
    _items.clear();
    _businessId = null;
    _shopName = null;
    if (notify) notifyListeners();
  }
}
