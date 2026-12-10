import '../../../core/network/api_client.dart';
import '../../shared/models/app_models.dart';

/// Catálogo del cliente (solo lectura). El backend solo devuelve productos
/// APPROVED + ACTIVE de tiendas abiertas. La creación de productos es del
/// portal web de negocios.
class ProductsService {
  ProductsService({required ApiClient apiClient}) : _apiClient = apiClient;

  final ApiClient _apiClient;

  Future<List<Product>> getProducts({String? q, String? category, String? businessId}) {
    final query = <String, String>{
      if (q != null && q.trim().isNotEmpty) 'q': q.trim(),
      if (category != null && category.isNotEmpty) 'category': category,
      if (businessId != null && businessId.isNotEmpty) 'businessId': businessId,
    };
    return _apiClient.get<List<Product>>(
      '/products',
      query: query.isEmpty ? null : query,
      parser: (data) => data is List
          ? data.whereType<Map<String, dynamic>>().map(Product.fromJson).toList()
          : <Product>[],
    );
  }

  Future<Product> getProduct(String id) {
    return _apiClient.get<Product>(
      '/products/$id',
      parser: (data) => Product.fromJson(data is Map<String, dynamic> ? data : {}),
    );
  }
}
