import '../../../core/network/api_client.dart';
import '../../shared/models/app_models.dart';

/// Pedidos para cliente y repartidor. Enviar SOLO los campos del DTO: el
/// backend responde 400 ante cualquier campo extra (forbidNonWhitelisted).
class OrdersService {
  OrdersService({required ApiClient apiClient}) : _apiClient = apiClient;

  final ApiClient _apiClient;

  /// CUSTOMER: sus pedidos. DELIVERY: los asignados a él.
  Future<List<Order>> getOrders() =>
      _apiClient.get<List<Order>>('/orders', parser: _parseList);

  Future<Order> getOrder(String id) =>
      _apiClient.get<Order>('/orders/$id', parser: _parseOne);

  Future<Order> createOrder({
    required String businessId,
    required List<({String productId, int quantity})> items,
    required String paymentMethod,
    required String deliveryAddress,
    String? notes,
  }) {
    return _apiClient.post<Order>(
      '/orders',
      body: {
        'businessId': businessId,
        'items': items.map((i) => {'productId': i.productId, 'quantity': i.quantity}).toList(),
        'paymentMethod': paymentMethod,
        'deliveryAddress': deliveryAddress,
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      },
      parser: _parseOne,
    );
  }

  Future<Order> cancelOrder(String id, {String? reason}) {
    return _apiClient.post<Order>(
      '/orders/$id/cancel',
      body: {if (reason != null && reason.isNotEmpty) 'reason': reason},
      parser: _parseOne,
    );
  }

  // --- Repartidor ---

  Future<List<Order>> getAvailableForDelivery() =>
      _apiClient.get<List<Order>>('/orders/delivery/available', parser: _parseList);

  Future<Order> acceptDelivery(String id) =>
      _apiClient.post<Order>('/orders/$id/accept-delivery', parser: _parseOne);

  Future<void> releaseDelivery(String id) =>
      _apiClient.post<void>('/orders/$id/release-delivery', parser: (_) {});

  /// SHIPPED = recogido en tienda, DELIVERED = entregado al cliente,
  /// CANCELLED (desde SHIPPED, con [message] obligatorio) = no se pudo entregar.
  Future<Order> updateStatus(String id, String status, {String? message}) {
    return _apiClient.patch<Order>(
      '/orders/$id/status',
      body: {
        'status': status,
        if (message != null && message.trim().isNotEmpty) 'message': message.trim(),
      },
      parser: _parseOne,
    );
  }

  static List<Order> _parseList(dynamic data) => data is List
      ? data.whereType<Map<String, dynamic>>().map(Order.fromJson).toList()
      : <Order>[];

  static Order _parseOne(dynamic data) =>
      Order.fromJson(data is Map<String, dynamic> ? data : <String, dynamic>{});
}
