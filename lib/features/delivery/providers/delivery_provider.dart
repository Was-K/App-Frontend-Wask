import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../orders/data/orders_service.dart';
import '../../shared/models/app_models.dart';
import '../../shared/providers/app_state_provider.dart';

/// Estado de la app del repartidor: pedidos disponibles + mis entregas.
/// Se actualiza cada 15 s mientras la pantalla está abierta. Desconectado no
/// recibe pedidos nuevos, pero sigue viendo los que ya tomó.
class DeliveryProvider extends ChangeNotifier {
  DeliveryProvider(this._orders, {required String userId}) : _onlineKey = 'wask_delivery_online_$userId' {
    _init();
  }

  /// Igual que MAX_ACTIVE_DELIVERIES del backend (orders/order-rules.ts).
  static const int maxActive = 3;

  final OrdersService _orders;
  final String _onlineKey;
  Timer? _poll;
  bool _disposed = false;

  List<Order> available = <Order>[];
  List<Order> mine = <Order>[];
  bool loading = true;
  bool online = true;
  String? error;
  final Set<String> _busy = <String>{};

  /// IDs de disponibles ya vistos; null hasta la primera carga (no alertar al abrir).
  Set<String>? _knownAvailable;

  /// Sube cada vez que aparecen pedidos disponibles nuevos; la UI lo escucha
  /// para sonar/vibrar. [lastNewCount] dice cuántos llegaron.
  int newOrdersSignal = 0;
  int lastNewCount = 0;

  List<Order> get active => mine.where((o) => o.isActive).toList();
  List<Order> get history => mine.where((o) => !o.isActive).toList();
  bool get atCapacity => active.length >= maxActive;
  bool isBusy(String orderId) => _busy.contains(orderId);

  List<Order> get _deliveredToday {
    final now = DateTime.now();
    return mine.where((o) {
      final at = o.reachedAt(OrderStatus.delivered);
      return o.status == OrderStatus.delivered &&
          at != null &&
          at.year == now.year &&
          at.month == now.month &&
          at.day == now.day;
    }).toList();
  }

  int get deliveredToday => _deliveredToday.length;
  int get deliveredTotal => mine.where((o) => o.status == OrderStatus.delivered).length;

  /// Lo cobrado hoy a clientes (a rendir a las tiendas), total y en efectivo.
  double get collectedToday => _deliveredToday.fold(0, (sum, o) => sum + o.total);
  double get cashToday => _deliveredToday
      .where((o) => (o.paymentMethod ?? PaymentMethod.cash) == PaymentMethod.cash)
      .fold(0, (sum, o) => sum + o.total);

  Future<void> _init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      online = prefs.getBool(_onlineKey) ?? true;
    } catch (_) {
      // Sin preferencias: queda conectado.
    }
    if (_disposed) return;
    await refresh();
    if (_disposed) return;
    _poll = Timer.periodic(const Duration(seconds: 15), (_) => refresh(silent: true));
  }

  Future<void> setOnline(bool value) async {
    if (online == value) return;
    online = value;
    _knownAvailable = null; // al reconectarse no alertar por lo que ya estaba
    if (!value) available = <Order>[];
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_onlineKey, value);
    } catch (_) {}
    await refresh(silent: true);
  }

  Future<void> refresh({bool silent = false}) async {
    if (_disposed) return;
    if (!silent) {
      loading = available.isEmpty && mine.isEmpty;
      notifyListeners();
    }
    try {
      final results = await Future.wait([
        online ? _orders.getAvailableForDelivery() : Future.value(<Order>[]),
        _orders.getOrders(),
      ]);
      if (_disposed) return;
      _trackNewArrivals(results[0]);
      available = results[0];
      mine = results[1];
      error = null;
    } catch (e) {
      error = friendlyError(e);
    } finally {
      loading = false;
      if (!_disposed) notifyListeners();
    }
  }

  void _trackNewArrivals(List<Order> fresh) {
    final ids = fresh.map((o) => o.id).toSet();
    final known = _knownAvailable;
    if (online && known != null) {
      final newCount = ids.difference(known).length;
      if (newCount > 0) {
        lastNewCount = newCount;
        newOrdersSignal++;
      }
    }
    _knownAvailable = online ? ids : null;
  }

  /// Devuelve null si salió bien, o el mensaje de error.
  Future<String?> accept(String id) => _run(id, () => _orders.acceptDelivery(id));
  Future<String?> release(String id) => _run(id, () => _orders.releaseDelivery(id));
  Future<String?> markPickedUp(String id) => _run(id, () => _orders.updateStatus(id, OrderStatus.shipped));
  Future<String?> markDelivered(String id, {String? message}) =>
      _run(id, () => _orders.updateStatus(id, OrderStatus.delivered, message: message));

  /// "No se pudo entregar" (solo pedidos ya recogidos). [reason] es obligatorio.
  Future<String?> markFailed(String id, String reason) =>
      _run(id, () => _orders.updateStatus(id, OrderStatus.cancelled, message: 'No se pudo entregar: $reason'));

  Future<String?> _run(String id, Future<Object?> Function() action) async {
    _busy.add(id);
    notifyListeners();
    try {
      await action();
      return null;
    } catch (e) {
      return friendlyError(e);
    } finally {
      _busy.remove(id);
      await refresh(silent: true);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _poll?.cancel();
    super.dispose();
  }
}
