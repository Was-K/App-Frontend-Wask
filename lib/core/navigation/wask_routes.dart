class WaskRoutes {
  /// Decide la pantalla según la sesión: login, cliente o repartidor.
  static const String root = '/';
  static const String register = '/register'; // args: bool (true = repartidor)

  // Cliente
  static const String addresses = '/addresses';
  static const String shop = '/shop'; // args: Shop
  static const String productDetail = '/product'; // args: Product
  static const String cart = '/cart';
  static const String checkout = '/checkout';
  static const String orderDetail = '/order'; // args: String (orderId)
  static const String profile = '/profile';

  // Repartidor
  static const String deliveryOrder = '/delivery/order'; // args: String (orderId)
}
