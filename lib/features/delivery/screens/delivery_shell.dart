import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/navigation/wask_routes.dart';
import '../../../core/theme/wask_theme.dart';
import '../../../core/utils/format.dart';
import '../../account/screens/account_screen.dart';
import '../../shared/models/app_models.dart';
import '../../shared/providers/app_state_provider.dart';
import '../../shared/widgets/common_widgets.dart';
import '../providers/delivery_provider.dart';

/// App del repartidor: Disponibles, Mis entregas y Cuenta.
class DeliveryShell extends StatelessWidget {
  const DeliveryShell({super.key});

  @override
  Widget build(BuildContext context) {
    final appState = context.read<AppStateProvider>();
    return ChangeNotifierProvider<DeliveryProvider>(
      create: (_) => DeliveryProvider(appState.ordersService, userId: appState.currentUser?.id ?? ''),
      child: const _DeliveryTabs(),
    );
  }
}

/// Abre el detalle y, al volver, refresca las listas del repartidor.
Future<void> _openOrder(BuildContext context, String orderId) async {
  final delivery = context.read<DeliveryProvider>();
  await Navigator.pushNamed(context, WaskRoutes.deliveryOrder, arguments: orderId);
  await delivery.refresh(silent: true);
}

class _DeliveryTabs extends StatefulWidget {
  const _DeliveryTabs();

  @override
  State<_DeliveryTabs> createState() => _DeliveryTabsState();
}

class _DeliveryTabsState extends State<_DeliveryTabs> {
  int _index = 0;
  late final DeliveryProvider _delivery;
  int _lastSignal = 0;

  @override
  void initState() {
    super.initState();
    _delivery = context.read<DeliveryProvider>();
    _delivery.addListener(_onDeliveryChanged);
  }

  @override
  void dispose() {
    _delivery.removeListener(_onDeliveryChanged);
    super.dispose();
  }

  /// Pedido nuevo disponible → vibrar, sonar y avisar.
  void _onDeliveryChanged() {
    if (_delivery.newOrdersSignal == _lastSignal) return;
    _lastSignal = _delivery.newOrdersSignal;
    if (!mounted) return;
    HapticFeedback.vibrate();
    SystemSound.play(SystemSoundType.alert);
    final count = _delivery.lastNewCount;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: WaskColors.energyOrange,
          duration: const Duration(seconds: 6),
          content: Text(
            count == 1 ? '¡Nuevo pedido disponible!' : '¡$count pedidos nuevos disponibles!',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
          ),
          action: _index == 0
              ? null
              : SnackBarAction(label: 'VER', textColor: Colors.white, onPressed: () => setState(() => _index = 0)),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final delivery = context.watch<DeliveryProvider>();
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          _AvailableTab(
            onAccepted: () => setState(() => _index = 1),
            onShowMine: () => setState(() => _index = 1),
          ),
          const _MyDeliveriesTab(),
          AccountScreen(header: _StatsCard(delivery: delivery)),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) {
          setState(() => _index = i);
          delivery.refresh(silent: true);
        },
        destinations: [
          NavigationDestination(
            icon: Badge(
              isLabelVisible: delivery.available.isNotEmpty,
              label: Text('${delivery.available.length}'),
              child: Icon(delivery.online ? Icons.notifications_active_outlined : Icons.notifications_off_outlined),
            ),
            label: 'Disponibles',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: delivery.active.isNotEmpty,
              label: Text('${delivery.active.length}'),
              backgroundColor: WaskColors.energyOrange,
              child: const Icon(Icons.delivery_dining_outlined),
            ),
            label: 'Mis entregas',
          ),
          const NavigationDestination(icon: Icon(Icons.person_outline_rounded), label: 'Cuenta'),
        ],
      ),
    );
  }
}

class _AvailableTab extends StatelessWidget {
  const _AvailableTab({required this.onAccepted, required this.onShowMine});

  final VoidCallback onAccepted;
  final VoidCallback onShowMine;

  Future<void> _accept(BuildContext context, Order order) async {
    final provider = context.read<DeliveryProvider>();
    final error = await provider.accept(order.id);
    if (!context.mounted) return;
    if (error != null) {
      showSnack(context, error);
      return;
    }
    HapticFeedback.mediumImpact();
    showSnack(context, 'Pedido aceptado. Ve a recogerlo a ${order.shop.name}.');
    onAccepted();
    await _openOrder(context, order.id);
  }

  @override
  Widget build(BuildContext context) {
    final delivery = context.watch<DeliveryProvider>();
    final name = context.select<AppStateProvider, String>((s) => s.firstName);

    Widget body;
    if (delivery.loading) {
      body = const LoadingView(message: 'Buscando pedidos…');
    } else if (!delivery.online) {
      body = MessageView(
        icon: Icons.bedtime_outlined,
        title: 'Estás desconectado',
        subtitle: 'No te llegarán pedidos nuevos. Tus entregas en curso siguen en "Mis entregas".',
        actionLabel: 'Conectarme',
        onAction: () => delivery.setOnline(true),
      );
    } else if (delivery.error != null && delivery.available.isEmpty) {
      body = MessageView(
        icon: Icons.wifi_off_rounded,
        title: 'Sin conexión con WAS-K',
        subtitle: delivery.error,
        actionLabel: 'Reintentar',
        onAction: delivery.refresh,
        isError: true,
      );
    } else if (delivery.available.isEmpty) {
      body = const MessageView(
        icon: Icons.local_bar_outlined,
        title: 'No hay pedidos por ahora',
        subtitle: 'Te avisamos con sonido y vibración apenas una tienda acepte un pedido. La lista se actualiza sola.',
      );
    } else {
      body = ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        children: [
          for (final order in delivery.available)
            _AvailableCard(
              order: order,
              busy: delivery.isBusy(order.id),
              blocked: delivery.atCapacity,
              onAccept: () => _accept(context, order),
            ),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Hola, $name'),
        actions: [
          IconButton(onPressed: delivery.refresh, icon: const Icon(Icons.refresh_rounded)),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: _OnlineSwitch(delivery: delivery),
          ),
          if (delivery.active.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: _InProgressBanner(
                count: delivery.active.length,
                atCapacity: delivery.atCapacity,
                onTap: onShowMine,
              ),
            ),
          Expanded(child: RefreshIndicator(onRefresh: delivery.refresh, child: body)),
        ],
      ),
    );
  }
}

class _OnlineSwitch extends StatelessWidget {
  const _OnlineSwitch({required this.delivery});

  final DeliveryProvider delivery;

  @override
  Widget build(BuildContext context) {
    final online = delivery.online;
    final color = online ? WaskColors.success : WaskColors.secondaryText;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 6, 8, 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: Row(
        children: [
          Icon(Icons.circle, size: 12, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(online ? 'Conectado' : 'Desconectado', style: const TextStyle(fontWeight: FontWeight.w800)),
                Text(
                  online ? 'Recibes pedidos de las licorerías cercanas' : 'No recibes pedidos nuevos',
                  style: const TextStyle(color: WaskColors.secondaryText, fontSize: 12),
                ),
              ],
            ),
          ),
          Switch(value: online, activeColor: WaskColors.success, onChanged: delivery.setOnline),
        ],
      ),
    );
  }
}

class _InProgressBanner extends StatelessWidget {
  const _InProgressBanner({required this.count, required this.atCapacity, required this.onTap});

  final int count;
  final bool atCapacity;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: WaskColors.energyOrange.withOpacity(0.12),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              const Icon(Icons.delivery_dining_rounded, color: WaskColors.energyOrange),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  atCapacity
                      ? 'Tienes $count pedidos en curso (máximo ${DeliveryProvider.maxActive}). Entrega uno para tomar otro.'
                      : 'Tienes $count pedido(s) en curso',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      ),
    );
  }
}

class _AvailableCard extends StatelessWidget {
  const _AvailableCard({required this.order, required this.busy, required this.blocked, required this.onAccept});

  final Order order;
  final bool busy;
  final bool blocked;
  final VoidCallback onAccept;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: WaskColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: WaskColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              OrderStatusChip(order: order, forDelivery: true),
              const Spacer(),
              Text(timeAgo(order.createdAt), style: const TextStyle(color: WaskColors.secondaryText, fontSize: 12)),
            ],
          ),
          const SizedBox(height: 14),
          _Stop(
            icon: Icons.storefront_rounded,
            color: WaskColors.electricBlue,
            title: 'Recoger en ${order.shop.name}',
            subtitle: order.shop.address ?? 'Dirección no registrada',
          ),
          const SizedBox(height: 10),
          _Stop(
            icon: Icons.location_on_rounded,
            color: WaskColors.energyOrange,
            title: 'Zona de entrega',
            subtitle: order.deliveryAddress ?? 'Sin dirección',
          ),
          if (order.items.isNotEmpty) ...[
            const SizedBox(height: 10),
            _Stop(
              icon: Icons.local_bar_rounded,
              color: const Color(0xFFA06BFF),
              title: '${order.itemCount} producto(s)',
              subtitle: order.itemsSummary(),
            ),
          ],
          const Divider(height: 26),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Cobrar al cliente', style: TextStyle(color: WaskColors.secondaryText, fontSize: 12)),
                    Text(
                      '${money(order.total)} · ${PaymentMethod.label(order.paymentMethod)}',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
              if (order.deliveryFee > 0)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text('Delivery', style: TextStyle(color: WaskColors.secondaryText, fontSize: 12)),
                    Text(money(order.deliveryFee),
                        style: const TextStyle(fontWeight: FontWeight.w800, color: WaskColors.success)),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: busy || blocked ? null : onAccept,
              icon: const Icon(Icons.check_rounded),
              label: Text(busy ? 'Aceptando…' : (blocked ? 'Límite de pedidos en curso' : 'Aceptar pedido')),
            ),
          ),
        ],
      ),
    );
  }
}

class _MyDeliveriesTab extends StatelessWidget {
  const _MyDeliveriesTab();

  @override
  Widget build(BuildContext context) {
    final delivery = context.watch<DeliveryProvider>();
    final active = delivery.active;
    final history = delivery.history;

    return Scaffold(
      appBar: AppBar(title: const Text('Mis entregas')),
      body: RefreshIndicator(
        onRefresh: delivery.refresh,
        child: (active.isEmpty && history.isEmpty)
            ? const MessageView(
                icon: Icons.delivery_dining_outlined,
                title: 'Aún no tomaste pedidos',
                subtitle: 'Acepta uno en la pestaña Disponibles.',
              )
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (active.isNotEmpty) ...[
                    const Text('En curso', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 10),
                    for (final o in active) _MyOrderTile(order: o),
                    const SizedBox(height: 16),
                  ],
                  if (history.isNotEmpty) ...[
                    const Text('Historial', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 10),
                    for (final o in history.take(30)) _MyOrderTile(order: o),
                  ],
                ],
              ),
      ),
    );
  }
}

class _MyOrderTile extends StatelessWidget {
  const _MyOrderTile({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: WaskColors.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _openOrder(context, order.id),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: order.isActive ? WaskColors.energyOrange.withOpacity(0.5) : WaskColors.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(order.shop.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 4),
                      Text(order.deliveryAddress ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: WaskColors.secondaryText, fontSize: 12.5)),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          OrderStatusChip(order: order, forDelivery: true),
                          if (order.failedInTransit) ...[
                            const SizedBox(width: 6),
                            const Flexible(
                              child: Text('No entregado',
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(color: WaskColors.danger, fontSize: 12, fontWeight: FontWeight.w700)),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(money(order.total), style: const TextStyle(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text(shortDate(order.createdAt), style: const TextStyle(color: Colors.white38, fontSize: 11.5)),
                  ],
                ),
                const Icon(Icons.chevron_right_rounded),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatsCard extends StatelessWidget {
  const _StatsCard({required this.delivery});

  final DeliveryProvider delivery;

  @override
  Widget build(BuildContext context) {
    Widget stat(String value, String label) => Expanded(
          child: Column(
            children: [
              Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
              Text(label, style: const TextStyle(color: WaskColors.secondaryText, fontSize: 12)),
            ],
          ),
        );
    return SectionCard(
      child: Column(
        children: [
          Row(
            children: [
              stat('${delivery.deliveredToday}', 'Entregas hoy'),
              stat('${delivery.active.length}', 'En curso'),
              stat('${delivery.deliveredTotal}', 'Total'),
            ],
          ),
          const Divider(height: 24),
          AmountRow(label: 'Cobrado hoy a clientes', value: delivery.collectedToday),
          AmountRow(label: 'En efectivo (por rendir)', value: delivery.cashToday, bold: true),
        ],
      ),
    );
  }
}

class _Stop extends StatelessWidget {
  const _Stop({required this.icon, required this.color, required this.title, required this.subtitle});

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(color: color.withOpacity(0.14), borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
              Text(subtitle, style: const TextStyle(color: WaskColors.secondaryText, fontSize: 13)),
            ],
          ),
        ),
      ],
    );
  }
}
