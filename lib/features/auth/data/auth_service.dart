import '../../../core/network/api_client.dart';
import '../../../core/network/token_storage.dart';
import '../../shared/models/app_models.dart';

class AuthService {
  AuthService({
    required ApiClient apiClient,
    required TokenStorage tokenStorage,
  })  : _apiClient = apiClient,
        _tokenStorage = tokenStorage;

  final ApiClient _apiClient;
  final TokenStorage _tokenStorage;

  Future<AuthTokens> login(String email, String password) async {
    final tokens = await _apiClient.post<AuthTokens>(
      '/auth/login',
      body: {'email': email.trim().toLowerCase(), 'password': password},
      parser: (data) => AuthTokens.fromJson(_asMap(data)),
    );
    await _tokenStorage.saveAccessToken(tokens.accessToken);
    await _tokenStorage.saveRefreshToken(tokens.refreshToken);
    return tokens;
  }

  /// Registro público. El cliente queda activo; el repartidor queda PENDING
  /// hasta que un administrador lo apruebe desde el portal web.
  Future<AppUser> register({
    required bool asDelivery,
    required String firstName,
    required String lastName,
    required String email,
    required String password,
    required String phone,
  }) {
    return _apiClient.post<AppUser>(
      asDelivery ? '/auth/register-delivery' : '/auth/register-customer',
      body: {
        'firstName': firstName.trim(),
        'lastName': lastName.trim(),
        'email': email.trim().toLowerCase(),
        'password': password,
        'phone': phone.trim(),
      },
      parser: (data) => AppUser.fromJson(_asMap(data)),
    );
  }

  Future<void> logout() async {
    try {
      await _apiClient.post<void>('/auth/logout', parser: (_) {});
    } catch (_) {
      // Un error al cerrar sesión en el servidor no debe bloquear la limpieza local.
    } finally {
      await _tokenStorage.clearTokens();
    }
  }

  Future<AppUser> getCurrentUser() {
    return _apiClient.get<AppUser>(
      '/users/me',
      parser: (data) => AppUser.fromJson(_asMap(data)),
    );
  }

  Future<AppUser> updateProfile({String? firstName, String? lastName, String? phone}) {
    return _apiClient.patch<AppUser>(
      '/users/me',
      body: {
        if (firstName != null) 'firstName': firstName.trim(),
        if (lastName != null) 'lastName': lastName.trim(),
        if (phone != null) 'phone': phone.trim(),
      },
      parser: (data) => AppUser.fromJson(_asMap(data)),
    );
  }

  Map<String, dynamic> _asMap(dynamic data) =>
      data is Map<String, dynamic> ? data : <String, dynamic>{};
}
