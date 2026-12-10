import '../../../core/network/api_client.dart';
import '../../shared/models/app_models.dart';

/// Tiendas visibles para el cliente: `GET /business/shops` devuelve solo
/// negocios aprobados (VERIFIED) y abiertos (ACTIVE).
class ShopsService {
  ShopsService({required ApiClient apiClient}) : _apiClient = apiClient;

  final ApiClient _apiClient;

  Future<List<Shop>> getShops({String? q}) {
    return _apiClient.get<List<Shop>>(
      '/business/shops',
      query: (q == null || q.trim().isEmpty) ? null : {'q': q.trim()},
      parser: (data) => data is List
          ? data.whereType<Map<String, dynamic>>().map(Shop.fromJson).toList()
          : <Shop>[],
    );
  }

  Future<Shop> getShop(String id) {
    return _apiClient.get<Shop>(
      '/business/shops/$id',
      parser: (data) => Shop.fromJson(data is Map<String, dynamic> ? data : {}),
    );
  }
}
