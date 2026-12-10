import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/wask_theme.dart';
import '../../../core/utils/format.dart';
import '../../orders/data/orders_service.dart';
import '../../shared/models/app_models.dart';
import '../../shared/providers/app_state_provider.dart';
import '../../shared/widgets/common_widgets.dart';
import '../../shared/widgets/wask_button.dart';

/// Detalle de un pedido asignado al repartidor: recoger → entregar → cobrar.
class DeliveryOrderScreen extends StatefulWidget {
  const DeliveryOrderScreen({super.key, required this.orderId});

  final String orderId;

  @override
  State<DeliveryOrderScreen> createState() => _DeliveryOrderScreenState();
}

class _DeliveryOrderScreenState extends State<DeliveryOrderScreen> {
  late final OrdersService _orders = context.read<AppStateProvider>().ordersService;
  Order? _order;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final order = await _orders.getOrder(widget.orderId);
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

  Future<void> _act(Future<Object?> Function() action, String success, {bool popAfter = false}) async {
    setState(() => _busy = true);
    try {
      await action();
      if (!mounted) return;
      showSnack(context, success);
      if (popAfter) {
        Navigator.pop(context);
        return;
      }
      await _load();
    } catch (error) {
      if (mounted) showSnack(context, friendlyError(error));
      await _load();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _confirm(String title, String body, String action) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: WaskColors.surface,
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          ElevatedButton(onPressed: () => Navigator.pop(context, true), child: Text(action)),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _deliver(Order order) async {
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: WaskColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _DeliverSheet(order: order),
    );
    if (ok != true) return;
    final method = PaymentMethod.label(order.paymentMethod);
    await _act(
      () => _orders.updateStatus(
        order.id,
        OrderStatus.delivered,
        message: 'Entregado · DNI verificado (+18) · cobrado ${money(order.total)} con $method',
      ),
      '¡Entrega completada!',
    );
  }

  Future<void> _reportFailed(Order order) async {
    final reason = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: WaskColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _FailedDeliverySheet(shopName: order.shop.name),
    );
    if (reason == null) return;
    await _act(
      () => _orders.updateStatus(order.id, OrderStatus.cancelled, message: 'No se pudo entregar: $reason'),
      'Reportado. Devuelve los productos a ${order.shop.name}.',
    );
  }

  Widget? _primaryAction(Order order) {
    switch (order.status) {
      case OrderStatus.approved:
      case OrderStatus.processing:
        return WaskButton(
          label: _busy ? 'Actualizando…' : 'Ya recogí el pedido',
          icon: Icons.inventory_2_rounded,
          expanded: true,
          onPressed: _busy
              ? null
              : () async {
                  if (await _confirm(
                    '¿Recogiste el pedido?',
                    'Revisa que tengas los ${order.itemCount} producto(s) de ${order.shop.name}, bien sellados y sin roturas.',
                    'Sí, en camino',
                  )) {
                    await _act(() => _orders.updateStatus(order.id, OrderStatus.shipped), 'Pedido en camino');
                  }
                },
        );
      case OrderStatus.shipped:
        return WaskButton(
          label: _busy ? 'Actualizando…' : 'Entregar · cobrar ${money(order.total)}',
          icon: Icons.check_circle_rounded,
          expanded: true,
          onPressed: _busy ? null : () => _deliver(order),
        );
      default:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = _order;
    final action = order == null ? null : _primaryAction(order);
    final canRelease = order != null &&
        (order.status == OrderStatus.approved || order.status == OrderStatus.processing);
    final canFail = order != null && order.status == OrderStatus.shipped;

    return Scaffold(
      appBar: AppBar(
        title: Text(order == null ? 'Pedido' : '#${order.orderNumber}'),
        actions: [IconButton(onPressed: _busy ? null : _load, icon: const Icon(Icons.refresh_rounded))],
      ),
      bottomNavigationBar: action == null
          ? null
          : SafeArea(child: Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 12), child: action)),
      body: order == null
          ? (_error == null
              ? const LoadingView()
              : MessageView(
                  icon: Icons.error_outline_rounded,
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
                  Row(
                    children: [
                      OrderStatusChip(order: order, forDelivery: true),
                      const Spacer(),
                      Text('Creado ${timeAgo(order.createdAt)}',
                          style: const TextStyle(color: WaskColors.secondaryText, fontSize: 12)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _StatusHint(order: order),
                  const SizedBox(height: 12),
                  _StopCard(
                    step: '1',
                    title: 'Recoger en ${order.shop.name}',
                    address: order.shop.address,
                    phone: order.shop.phone,
                    color: WaskColors.electricBlue,
                    done: order.reachedAt(OrderStatus.shipped) != null || !order.isActive,
                  ),
                  const SizedBox(height: 12),
                  _StopCard(
                    step: '2',
                    title: 'Entregar a ${order.customer?.name ?? 'cliente'}',
                    address: order.deliveryAddress,
                    phone: order.customer?.phone,
                    note: order.notes,
                    color: WaskColors.energyOrange,
                    done: !order.isActive,
                  ),
                  const SizedBox(height: 12),
                  SectionCard(
                    title: 'Productos (${order.itemCount})',
                    child: Column(
                      children: [
                        for (final item in order.items)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 3),
                            child: Row(
                              children: [
                                Text('${item.quantity}×', style: const TextStyle(fontWeight: FontWeight.w800)),
                                const SizedBox(width: 8),
                                Expanded(child: Text(item.name)),
                                Text(money(item.lineTotal)),
                              ],
                            ),
                          ),
                        const Divider(height: 20),
                        AmountRow(label: 'Subtotal', value: order.subtotal),
                        AmountRow(label: 'Delivery', value: order.deliveryFee),
                        const Divider(height: 20),
                        AmountRow(label: 'Cobrar al cliente', value: order.total, bold: true),
                        AmountRow(label: 'Medio de pago', value: 0, valueText: PaymentMethod.label(order.paymentMethod)),
                      ],
                    ),
                  ),
                  if (canFail) ...[
                    const SizedBox(height: 16),
                    TextButton.icon(
                      onPressed: _busy ? null : () => _reportFailed(order),
                      icon: const Icon(Icons.report_gmailerrorred_rounded, color: WaskColors.danger),
                      label: const Text('No se pudo entregar', style: TextStyle(color: WaskColors.danger)),
                    ),
                  ],
                  if (canRelease) ...[
                    const SizedBox(height: 16),
                    TextButton.icon(
                      onPressed: _busy
                          ? null
                          : () async {
                              if (await _confirm('¿Liberar pedido?', 'Volverá a la lista de disponibles para otro repartidor.', 'Liberar')) {
                                await _act(() => _orders.releaseDelivery(order.id), 'Pedido liberado', popAfter: true);
                              }
                            },
                      icon: const Icon(Icons.undo_rounded, color: WaskColors.danger),
                      label: const Text('No puedo llevarlo, liberar pedido', style: TextStyle(color: WaskColors.danger)),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}

/// Qué debe hacer ahora el repartidor, según el estado.
class _StatusHint extends StatelessWidget {
  const _StatusHint({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final (IconData icon, Color color, String text) = switch (order.status) {
      OrderStatus.approved => (
          Icons.hourglass_top_rounded,
          WaskColors.electricBlue,
          'La tienda está preparando el pedido. Ve en camino; si quieres confirmar que está listo, llama a la tienda.',
        ),
      OrderStatus.processing => (
          Icons.storefront_rounded,
          WaskColors.electricBlue,
          '¡Listo para recoger! Ve a ${order.shop.name} y revisa los productos antes de salir.',
        ),
      OrderStatus.shipped => (
          Icons.badge_outlined,
          WaskColors.warning,
          'Al entregar pide el DNI: solo se entrega a mayores de 18 años. Cobra ${money(order.total)} con ${PaymentMethod.label(order.paymentMethod)}.',
        ),
      OrderStatus.delivered => (
          Icons.check_circle_rounded,
          WaskColors.success,
          'Entregado ${order.reachedAt(OrderStatus.delivered) == null ? '' : 'a las ${clock(order.reachedAt(OrderStatus.delivered)!)}'}. ¡Buen trabajo!',
        ),
      OrderStatus.cancelled => (
          Icons.cancel_rounded,
          WaskColors.danger,
          order.failedInTransit
              ? '${order.cancelReason ?? 'No se pudo entregar'}. Devuelve los productos a ${order.shop.name}.'
              : 'Pedido cancelado${order.cancelReason == null ? '' : ': ${order.cancelReason}'}. No tienes que hacer nada más.',
        ),
      _ => (Icons.info_outline_rounded, WaskColors.secondaryText, 'Estado: ${order.status}'),
    };

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: const TextStyle(height: 1.35))),
        ],
      ),
    );
  }
}

/// Confirmación de entrega: venta de alcohol → verificar DNI y cobro.
class _DeliverSheet extends StatefulWidget {
  const _DeliverSheet({required this.order});

  final Order order;

  @override
  State<_DeliverSheet> createState() => _DeliverSheetState();
}

class _DeliverSheetState extends State<_DeliverSheet> {
  bool _idChecked = false;
  bool _paid = false;

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final method = PaymentMethod.label(order.paymentMethod);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: WaskColors.border, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 16),
            const Text('Confirmar entrega', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
            const SizedBox(height: 4),
            Text('Cobra ${money(order.total)} con $method',
                style: const TextStyle(color: WaskColors.energyOrange, fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 12),
            CheckboxListTile(
              value: _idChecked,
              onChanged: (v) => setState(() => _idChecked = v ?? false),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: const Text('Verifiqué el DNI: es mayor de 18 años'),
              subtitle: const Text('Si es menor o no muestra DNI, NO entregues.'),
            ),
            CheckboxListTile(
              value: _paid,
              onChanged: (v) => setState(() => _paid = v ?? false),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: Text('Cobré ${money(order.total)} ($method)'),
              subtitle: Text(order.paymentMethod == PaymentMethod.yape || order.paymentMethod == PaymentMethod.plin
                  ? 'Revisa que el pago aparezca en tu app antes de irte.'
                  : 'Cuenta el dinero y entrega el vuelto.'),
            ),
            const SizedBox(height: 12),
            WaskButton(
              label: 'Confirmar entrega',
              icon: Icons.check_circle_rounded,
              expanded: true,
              onPressed: _idChecked && _paid ? () => Navigator.pop(context, true) : null,
            ),
            const SizedBox(height: 6),
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Volver')),
          ],
        ),
      ),
    );
  }
}

/// Motivo de "no se pudo entregar". Devuelve el texto elegido o null.
class _FailedDeliverySheet extends StatefulWidget {
  const _FailedDeliverySheet({required this.shopName});

  final String shopName;

  @override
  State<_FailedDeliverySheet> createState() => _FailedDeliverySheetState();
}

class _FailedDeliverySheetState extends State<_FailedDeliverySheet> {
  static const _reasons = [
    'Cliente menor de edad',
    'No mostró DNI',
    'Cliente no responde / ausente',
    'Dirección incorrecta o inaccesible',
    'Cliente rechazó el pedido',
    'Otro',
  ];

  String? _reason;
  final _other = TextEditingController();

  @override
  void dispose() {
    _other.dispose();
    super.dispose();
  }

  String? get _result {
    if (_reason == null) return null;
    if (_reason != 'Otro') return _reason;
    final text = _other.text.trim();
    return text.isEmpty ? null : text;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('¿Por qué no se pudo entregar?', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
              const SizedBox(height: 4),
              Text(
                'Antes de reportar, intenta llamar al cliente. El pedido se cancelará y debes devolver los productos a ${widget.shopName}.',
                style: const TextStyle(color: WaskColors.secondaryText),
              ),
              const SizedBox(height: 8),
              for (final r in _reasons)
                RadioListTile<String>(
                  value: r,
                  groupValue: _reason,
                  onChanged: (v) => setState(() => _reason = v),
                  contentPadding: EdgeInsets.zero,
                  title: Text(r),
                ),
              if (_reason == 'Otro')
                TextField(
                  controller: _other,
                  maxLength: 200,
                  autofocus: true,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(labelText: 'Cuéntanos qué pasó'),
                ),
              const SizedBox(height: 8),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: WaskColors.danger, foregroundColor: Colors.white),
                onPressed: _result == null ? null : () => Navigator.pop(context, _result),
                icon: const Icon(Icons.report_rounded),
                label: const Text('Reportar y devolver a la tienda'),
              ),
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('Volver')),
            ],
          ),
        ),
      ),
    );
  }
}

class _StopCard extends StatelessWidget {
  const _StopCard({
    required this.step,
    required this.title,
    required this.color,
    required this.done,
    this.address,
    this.phone,
    this.note,
  });

  final String step;
  final String title;
  final Color color;
  final bool done;
  final String? address;
  final String? phone;
  final String? note;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: done ? 0.55 : 1,
      child: SectionCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 14,
                  backgroundColor: color,
                  child: done
                      ? const Icon(Icons.check, size: 16, color: Colors.white)
                      : Text(step, style: const TextStyle(fontWeight: FontWeight.w900, color: Colors.white)),
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
              ],
            ),
            const SizedBox(height: 10),
            Text(address ?? 'Dirección no registrada', style: const TextStyle(color: WaskColors.secondaryText)),
            if (note != null) ...[
              const SizedBox(height: 6),
              Text('Nota: $note', style: const TextStyle(color: WaskColors.warning)),
            ],
            if (!done) ...[
              const SizedBox(height: 12),
              if (address != null)
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => openMaps(context, address!),
                    icon: const Icon(Icons.map_outlined, size: 18),
                    label: const Text('Abrir en Maps'),
                  ),
                ),
              if (phone != null) ...[
                const SizedBox(height: 8),
                ContactButtons(phone: phone!),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
