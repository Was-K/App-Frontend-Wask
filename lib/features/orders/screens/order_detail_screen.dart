import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/wask_theme.dart';
import '../../../core/utils/format.dart';
import '../../shared/models/app_models.dart';
import '../../shared/providers/app_state_provider.dart';
import '../../shared/widgets/common_widgets.dart';

/// Seguimiento del pedido para el cliente. Se actualiza solo cada 15 s
/// mientras el pedido está en curso.
class OrderDetailScreen extends StatefulWidget {
  const OrderDetailScreen({super.key, required this.orderId});

  final String orderId;

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  Order? _order;
  String? _error;
  Timer? _poll;
  bool _cancelling = false;

  @override
  void initState() {
    super.initState();
    _load();
    _poll = Timer.periodic(const Duration(seconds: 15), (_) {
      if (_order?.isActive ?? true) _load();
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final order = await context.read<AppStateProvider>().ordersService.getOrder(widget.orderId);
      if (mounted) {
        setState(() {
          _order = order;
          _error = null;
        });
      }
    } catch (error) {
      if (mounted) setState(() => _error = friendlyError(error));
    }
  }

  Future<void> _cancel() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: WaskColors.surface,
        title: const Text('¿Cancelar pedido?'),
        content: const Text('La tienda aún no lo acepta, así que no tiene costo.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('No')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: WaskColors.danger),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sí, cancelar'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    setState(() => _cancelling = true);
    try {
      final order = await context.read<AppStateProvider>().ordersService.cancelOrder(widget.orderId);
      if (mounted) setState(() => _order = order);
    } catch (error) {
      if (mounted) showSnack(context, friendlyError(error));
      await _load();
    } finally {
      if (mounted) setState(() => _cancelling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = _order;

    return Scaffold(
      appBar: AppBar(title: Text(order == null ? 'Pedido' : 'Pedido #${order.orderNumber}')),
      body: order == null
          ? (_error == null
              ? const LoadingView()
              : MessageView(
                  icon: Icons.wifi_off_rounded,
                  title: 'No pudimos cargar el pedido',
                  subtitle: _error,
                  actionLabel: 'Reintentar',
                  onAction: _load,
                  isError: true,
                ))
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _StatusHero(order: order),
                  const SizedBox(height: 12),
                  if (order.status != OrderStatus.cancelled) ...[
                    SectionCard(title: 'Seguimiento', child: _Timeline(order: order)),
                    const SizedBox(height: 12),
                  ],
                  if (order.deliveryUser != null && order.isActive) ...[
                    SectionCard(
                      title: 'Tu repartidor',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const CircleAvatar(
                                backgroundColor: WaskColors.surfaceHigh,
                                child: Icon(Icons.delivery_dining_rounded, color: WaskColors.energyOrange),
                              ),
                              const SizedBox(width: 12),
                              Text(order.deliveryUser!.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                            ],
                          ),
                          if (order.deliveryUser!.phone != null) ...[
                            const SizedBox(height: 12),
                            ContactButtons(phone: order.deliveryUser!.phone!),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  SectionCard(
                    title: order.shop.name,
                    child: Column(
                      children: [
                        for (final item in order.items)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 3),
                            child: Row(
                              children: [
                                Text('${item.quantity}×', style: const TextStyle(fontWeight: FontWeight.w700)),
                                const SizedBox(width: 8),
                                Expanded(child: Text(item.name)),
                                Text(money(item.lineTotal)),
                              ],
                            ),
                          ),
                        const Divider(height: 20),
                        AmountRow(label: 'Subtotal', value: order.subtotal),
                        AmountRow(
                          label: 'Delivery',
                          value: order.deliveryFee,
                          valueText: order.deliveryFee == 0 ? 'Gratis' : null,
                        ),
                        const Divider(height: 20),
                        AmountRow(label: 'Total', value: order.total, bold: true),
                        AmountRow(label: 'Pago', value: 0, valueText: PaymentMethod.label(order.paymentMethod)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  SectionCard(
                    title: 'Entrega',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(order.deliveryAddress ?? 'Sin dirección'),
                        if (order.notes != null) ...[
                          const SizedBox(height: 6),
                          Text('Nota: ${order.notes}', style: const TextStyle(color: WaskColors.secondaryText)),
                        ],
                      ],
                    ),
                  ),
                  if (order.status == OrderStatus.pending) ...[
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: WaskColors.danger,
                        side: const BorderSide(color: WaskColors.danger),
                      ),
                      onPressed: _cancelling ? null : _cancel,
                      icon: const Icon(Icons.close_rounded),
                      label: Text(_cancelling ? 'Cancelando…' : 'Cancelar pedido'),
                    ),
                  ],
                  if (order.status == OrderStatus.cancelled && order.shop.phone != null) ...[
                    const SizedBox(height: 16),
                    const Text('¿Dudas? Comunícate con la tienda:', style: TextStyle(color: WaskColors.secondaryText)),
                    const SizedBox(height: 8),
                    ContactButtons(phone: order.shop.phone!),
                  ],
                ],
              ),
            ),
    );
  }
}

class _StatusHero extends StatelessWidget {
  const _StatusHero({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final (label, color) = orderStatusStyle(order);
    final minutes = DateTime.now().difference(order.createdAt).inMinutes;
    final remaining = AppConfig.deliveryPromiseMinutes - minutes;

    String subtitle;
    IconData icon;
    switch (order.status) {
      case OrderStatus.pending:
        subtitle = 'La tienda está revisando tu pedido.';
        icon = Icons.hourglass_top_rounded;
      case OrderStatus.approved:
        subtitle = order.hasRider ? 'Repartidor asignado. Tu pedido se está preparando.' : 'La tienda está preparando tu pedido.';
        icon = Icons.local_bar_rounded;
      case OrderStatus.processing:
        subtitle = order.hasRider ? 'El repartidor va a recogerlo.' : 'Buscando repartidor…';
        icon = Icons.inventory_2_rounded;
      case OrderStatus.shipped:
        subtitle = remaining > 0 ? 'Llega en aprox. $remaining min.' : 'Está por llegar.';
        icon = Icons.delivery_dining_rounded;
      case OrderStatus.delivered:
        final at = order.reachedAt(OrderStatus.delivered);
        subtitle = at == null ? '¡Salud! 🥂' : 'Entregado a las ${clock(at)}. ¡Salud! 🥂';
        icon = Icons.check_circle_rounded;
      default:
        final reason = order.events.isEmpty ? null : order.events.last.message;
        subtitle = reason ?? 'Este pedido fue cancelado.';
        icon = Icons.cancel_rounded;
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 40),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: color)),
                const SizedBox(height: 4),
                Text(subtitle),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Timeline extends StatelessWidget {
  const _Timeline({required this.order});

  final Order order;

  static const _labels = {
    OrderStatus.pending: 'Pedido recibido',
    OrderStatus.approved: 'Aceptado por la tienda',
    OrderStatus.processing: 'Listo para recoger',
    OrderStatus.shipped: 'En camino',
    OrderStatus.delivered: 'Entregado',
  };

  @override
  Widget build(BuildContext context) {
    final currentIndex = OrderStatus.flow.indexOf(order.status);
    return Column(
      children: [
        for (var i = 0; i < OrderStatus.flow.length; i++)
          _TimelineStep(
            label: _labels[OrderStatus.flow[i]]!,
            time: order.reachedAt(OrderStatus.flow[i]),
            done: i <= currentIndex,
            current: i == currentIndex,
            isLast: i == OrderStatus.flow.length - 1,
          ),
      ],
    );
  }
}

class _TimelineStep extends StatelessWidget {
  const _TimelineStep({
    required this.label,
    required this.time,
    required this.done,
    required this.current,
    required this.isLast,
  });

  final String label;
  final DateTime? time;
  final bool done;
  final bool current;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final color = done ? WaskColors.electricBlue : Colors.white24;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  color: done ? color : Colors.transparent,
                  shape: BoxShape.circle,
                  border: Border.all(color: color, width: 2),
                ),
                child: done ? const Icon(Icons.check, size: 12) : null,
              ),
              if (!isLast) Expanded(child: Container(width: 2, color: color)),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 18),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: TextStyle(
                        fontWeight: current ? FontWeight.w800 : FontWeight.w500,
                        color: done ? WaskColors.primaryText : WaskColors.secondaryText,
                      ),
                    ),
                  ),
                  if (time != null) Text(clock(time!), style: const TextStyle(color: WaskColors.secondaryText, fontSize: 12)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
