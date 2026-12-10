import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/navigation/wask_routes.dart';
import '../../../core/theme/wask_theme.dart';
import '../../../core/utils/format.dart';
import '../../shared/models/app_models.dart';
import '../../shared/providers/app_state_provider.dart';
import '../../shared/widgets/common_widgets.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => OrdersScreenState();
}

class OrdersScreenState extends State<OrdersScreen> {
  List<Order> _orders = <Order>[];
  bool _loading = true;
  String? _error;
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    refresh();
    // Mientras haya pedidos en curso, el estado se actualiza solo.
    _poll = Timer.periodic(const Duration(seconds: 20), (_) {
      if (_orders.any((o) => o.isActive)) refresh();
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> refresh() async {
    try {
      final orders = await context.read<AppStateProvider>().ordersService.getOrders();
      if (mounted) {
        setState(() {
          _orders = orders;
          _error = null;
        });
      }
    } catch (error) {
      if (mounted) setState(() => _error = friendlyError(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final active = _orders.where((o) => o.isActive).toList();
    final past = _orders.where((o) => !o.isActive).toList();

    Widget body;
    if (_loading) {
      body = const LoadingView();
    } else if (_error != null && _orders.isEmpty) {
      body = MessageView(
        icon: Icons.wifi_off_rounded,
        title: 'No pudimos cargar tus pedidos',
        subtitle: _error,
        actionLabel: 'Reintentar',
        onAction: refresh,
        isError: true,
      );
    } else if (_orders.isEmpty) {
      body = const MessageView(
        icon: Icons.receipt_long_outlined,
        title: 'Aún no tienes pedidos',
        subtitle: 'Cuando hagas un pedido podrás seguirlo aquí en tiempo real.',
      );
    } else {
      body = ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (active.isNotEmpty) ...[
            const _GroupTitle('En curso'),
            for (final o in active) _OrderTile(order: o, onReturn: refresh),
            const SizedBox(height: 12),
          ],
          if (past.isNotEmpty) ...[
            const _GroupTitle('Anteriores'),
            for (final o in past) _OrderTile(order: o, onReturn: refresh),
          ],
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Mis pedidos')),
      body: RefreshIndicator(onRefresh: refresh, child: body),
    );
  }
}

class _GroupTitle extends StatelessWidget {
  const _GroupTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(text, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
      );
}

class _OrderTile extends StatelessWidget {
  const _OrderTile({required this.order, required this.onReturn});

  final Order order;
  final Future<void> Function() onReturn;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: WaskColors.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () async {
            await Navigator.pushNamed(context, WaskRoutes.orderDetail, arguments: order.id);
            onReturn();
          },
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: order.isActive ? WaskColors.electricBlue.withOpacity(0.4) : WaskColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(order.shop.name,
                          maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800)),
                    ),
                    OrderStatusChip(order: order),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${order.itemCount} producto(s) · ${shortDate(order.createdAt)}',
                  style: const TextStyle(color: WaskColors.secondaryText, fontSize: 12.5),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Text('#${order.orderNumber}', style: const TextStyle(color: Colors.white38, fontSize: 12)),
                    const Spacer(),
                    Text(money(order.total),
                        style: const TextStyle(color: WaskColors.energyOrange, fontWeight: FontWeight.w800)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
