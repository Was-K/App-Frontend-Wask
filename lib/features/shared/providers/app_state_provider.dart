import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/token_storage.dart';
import '../../auth/data/auth_service.dart';
import '../../orders/data/orders_service.dart';
import '../../products/data/products_service.dart';
import '../../shops/data/shops_service.dart';
import '../models/app_models.dart';

/// Sesión del usuario (cliente o repartidor) + direcciones guardadas en el
/// dispositivo. Expone los servicios de API para el resto de la app.
class AppStateProvider extends ChangeNotifier {
  AppStateProvider._(this._prefs, this._tokenStorage, this.apiClient)
      : authService = AuthService(apiClient: apiClient, tokenStorage: _tokenStorage),
        ordersService = OrdersService(apiClient: apiClient),
        productsService = ProductsService(apiClient: apiClient),
        shopsService = ShopsService(apiClient: apiClient) {
    apiClient.onSessionExpired = _handleSessionExpired;
  }

  final SharedPreferences _prefs;
  final TokenStorage _tokenStorage;
  final ApiClient apiClient;
  final AuthService authService;
  final OrdersService ordersService;
  final ProductsService productsService;
  final ShopsService shopsService;

  AppUser? _currentUser;
  List<DeliveryAddress> _addresses = <DeliveryAddress>[];
  String? _selectedAddressId;
  bool _isLoading = false;
  String? _sessionNotice;

  AppUser? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;
  bool get isLoading => _isLoading;
  List<DeliveryAddress> get addresses => List.unmodifiable(_addresses);

  /// Mensaje a mostrar en el login (p. ej. sesión expirada). Se consume una vez.
  String? takeSessionNotice() {
    final notice = _sessionNotice;
    _sessionNotice = null;
    return notice;
  }

  DeliveryAddress? get selectedAddress {
    for (final address in _addresses) {
      if (address.id == _selectedAddressId) return address;
    }
    return _addresses.isEmpty ? null : _addresses.first;
  }

  /// Última opción elegida en el inicio ("Soy repartidor" vs "Quiero pedir").
  bool get prefersDeliveryLogin => _prefs.getBool(_deliveryLoginKey) ?? false;

  Future<void> setPrefersDeliveryLogin(bool value) async {
    await _prefs.setBool(_deliveryLoginKey, value);
    notifyListeners();
  }

  static const String _deliveryLoginKey = 'wask_login_as_delivery';

  String get firstName {
    final name = _currentUser?.firstName.trim() ?? '';
    return name.isEmpty ? 'hola' : name.split(RegExp(r'\s+')).first;
  }

  static Future<AppStateProvider> create() async {
    final prefs = await SharedPreferences.getInstance();
    final tokenStorage = TokenStorage(prefs);
    final provider = AppStateProvider._(prefs, tokenStorage, ApiClient(tokenStorage: tokenStorage));
    await provider._restoreSession();
    return provider;
  }

  Future<void> _restoreSession() async {
    final token = await _tokenStorage.getAccessToken();
    if (token == null || token.isEmpty) return;
    try {
      final user = await authService.getCurrentUser();
      if (_isSupportedRole(user)) {
        _setUser(user);
      } else {
        await _tokenStorage.clearTokens();
      }
    } on ApiException catch (error) {
      // Sin conexión mantenemos los tokens para reintentar luego; si la API
      // rechazó la sesión, se limpia.
      if (error.statusCode == 401) await _tokenStorage.clearTokens();
      debugPrint('Restore session failed: $error');
    }
  }

  /// Devuelve null si entró, o el mensaje de error para mostrar.
  Future<String?> signIn({required String email, required String password}) async {
    _setLoading(true);
    try {
      await authService.login(email, password);
      final user = await authService.getCurrentUser();
      if (!_isSupportedRole(user)) {
        await authService.logout();
        return 'Esta cuenta es de un negocio o administrador. Ingresa desde el portal web de WAS-K.';
      }
      _setUser(user);
      return null;
    } catch (error) {
      return friendlyError(error);
    } finally {
      _setLoading(false);
    }
  }

  /// Devuelve null si se registró, o el mensaje de error.
  Future<String?> register({
    required bool asDelivery,
    required String firstName,
    required String lastName,
    required String email,
    required String password,
    required String phone,
  }) async {
    _setLoading(true);
    try {
      await authService.register(
        asDelivery: asDelivery,
        firstName: firstName,
        lastName: lastName,
        email: email,
        password: password,
        phone: phone,
      );
      return null;
    } catch (error) {
      final message = friendlyError(error);
      return message.contains('already registered') ? 'Ese correo ya tiene una cuenta. Inicia sesión.' : message;
    } finally {
      _setLoading(false);
    }
  }

  Future<String?> updateProfile({required String firstName, required String lastName, required String phone}) async {
    try {
      final user = await authService.updateProfile(firstName: firstName, lastName: lastName, phone: phone);
      _currentUser = user;
      notifyListeners();
      return null;
    } catch (error) {
      return friendlyError(error);
    }
  }

  Future<void> logout() async {
    await authService.logout();
    _clearSession();
  }

  void _handleSessionExpired() {
    if (_currentUser == null) return;
    _sessionNotice = 'Tu sesión expiró. Inicia sesión nuevamente.';
    _clearSession();
  }

  void _clearSession() {
    _currentUser = null;
    _addresses = <DeliveryAddress>[];
    _selectedAddressId = null;
    notifyListeners();
  }

  bool _isSupportedRole(AppUser user) => user.isCustomer || user.isDelivery;

  void _setUser(AppUser user) {
    _currentUser = user;
    _addresses = _loadAddresses();
    _selectedAddressId = _prefs.getString(_selectedAddressKey);
    notifyListeners();
  }

  // --- Direcciones (se guardan en el dispositivo, por usuario) ---

  Future<void> addAddress({
    required String label,
    required String street,
    required String district,
    String reference = '',
  }) async {
    if (_currentUser == null) return;
    final address = DeliveryAddress(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      label: label.trim().isEmpty ? 'Dirección' : label.trim(),
      street: street.trim(),
      district: district,
      reference: reference.trim(),
    );
    _addresses = <DeliveryAddress>[address, ..._addresses];
    _selectedAddressId = address.id;
    await _saveAddresses();
    notifyListeners();
  }

  Future<void> removeAddress(String id) async {
    _addresses = _addresses.where((a) => a.id != id).toList();
    if (_selectedAddressId == id) _selectedAddressId = _addresses.isEmpty ? null : _addresses.first.id;
    await _saveAddresses();
    notifyListeners();
  }

  Future<void> selectAddress(String id) async {
    _selectedAddressId = id;
    await _prefs.setString(_selectedAddressKey, id);
    notifyListeners();
  }

  List<DeliveryAddress> _loadAddresses() {
    final raw = _prefs.getString(_addressesKey);
    if (raw == null || raw.isEmpty) return <DeliveryAddress>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return <DeliveryAddress>[];
      return decoded.whereType<Map<String, dynamic>>().map(DeliveryAddress.fromJson).toList();
    } catch (_) {
      return <DeliveryAddress>[];
    }
  }

  Future<void> _saveAddresses() async {
    await _prefs.setString(_addressesKey, jsonEncode(_addresses.map((a) => a.toJson()).toList()));
    if (_selectedAddressId == null) {
      await _prefs.remove(_selectedAddressKey);
    } else {
      await _prefs.setString(_selectedAddressKey, _selectedAddressId!);
    }
  }

  String get _addressesKey => 'wask_addresses_${_currentUser?.id ?? ''}';
  String get _selectedAddressKey => 'wask_selected_address_${_currentUser?.id ?? ''}';

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}

/// Traduce errores de red/API a un mensaje para el usuario.
String friendlyError(Object error) {
  if (error is ApiException) {
    if (error.statusCode == 403) return 'No tienes permisos para esta acción.';
    if (error.statusCode == 404) return 'No encontramos lo que buscabas.';
    if (error.statusCode != null && error.statusCode! >= 500) {
      return 'El servidor tuvo un problema. Intenta en unos minutos.';
    }
    return error.message;
  }
  return 'Ocurrió un error inesperado.';
}
