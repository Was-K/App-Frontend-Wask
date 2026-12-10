import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/navigation/wask_routes.dart';
import '../../../core/theme/wask_theme.dart';
import '../../../core/utils/format.dart';
import '../../shared/models/app_models.dart';
import '../../shared/providers/app_state_provider.dart';
import '../../shared/widgets/common_widgets.dart';
import '../../shared/widgets/wask_button.dart';
import '../../shop/providers/cart_provider.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _notesController = TextEditingController();
  String _payment = PaymentMethod.cash;
  bool _submitting = false;

  static const _paymentIcons = {
    PaymentMethod.cash: Icons.payments_outlined,
    PaymentMethod.yape: Icons.qr_code_2_rounded,
    PaymentMethod.plin: Icons.qr_code_rounded,
    PaymentMethod.card: Icons.credit_card_rounded,
  };

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _placeOrder() async {
    final appState = context.read<AppStateProvider>();
    final cart = context.read<CartProvider>();
    final address = appState.selectedAddress;
    if (address == null || cart.businessId == null || cart.isEmpty) return;

    setState(() => _submitting = true);
    try {
      final order = await appState.ordersService.createOrder(
        businessId: cart.businessId!,
        items: [for (final i in cart.items) (productId: i.product.id, quantity: i.quantity)],
        paymentMethod: _payment,
        deliveryAddress: address.formatted,
        notes: _notesController.text,
      );
      if (!mounted) return;
      cart.clear();
      Navigator.pushNamedAndRemoveUntil(
        context,
        WaskRoutes.orderDetail,
        (route) => route.isFirst,
        arguments: order.id,
      );
    } catch (error) {
      if (mounted) showSnack(context, friendlyError(error));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final address = context.watch<AppStateProvider>().selectedAddress;

    return Scaffold(
      appBar: AppBar(title: const Text('Confirmar pedido')),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: WaskButton(
            label: _submitting ? 'Enviando pedido…' : 'Hacer pedido · ${money(cart.total)}',
            expanded: true,
            onPressed: (_submitting || address == null || cart.isEmpty) ? null : _placeOrder,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SectionCard(
            title: 'Entregar en',
            trailing: TextButton(
              onPressed: () => Navigator.pushNamed(context, WaskRoutes.addresses, arguments: true),
              child: Text(address == null ? 'Agregar' : 'Cambiar'),
            ),
            child: address == null
                ? const Text('Agrega una dirección para continuar.', style: TextStyle(color: WaskColors.warning))
                : Row(
                    children: [
                      const Icon(Icons.location_on_rounded, color: WaskColors.energyOrange),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(address.label, style: const TextStyle(fontWeight: FontWeight.w700)),
                            Text(address.formatted, style: const TextStyle(color: WaskColors.secondaryText)),
                          ],
                        ),
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: 12),
          SectionCard(
            title: 'Pago contra entrega',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final method in PaymentMethod.all)
                      ChoiceChip(
                        avatar: Icon(_paymentIcons[method], size: 18),
                        label: Text(PaymentMethod.label(method)),
                        selected: _payment == method,
                        onSelected: (_) => setState(() => _payment = method),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  _payment == PaymentMethod.cash
                      ? 'Paga al repartidor. Si necesitas vuelto, indícalo en las notas.'
                      : _payment == PaymentMethod.card
                          ? 'El repartidor llevará POS para cobrar con tarjeta.'
                          : 'Paga con ${PaymentMethod.label(_payment)} al recibir tu pedido.',
                  style: const TextStyle(color: WaskColors.secondaryText, fontSize: 12.5),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SectionCard(
            title: 'Notas para la entrega',
            child: TextField(
              controller: _notesController,
              maxLines: 2,
              maxLength: 300,
              decoration: const InputDecoration(hintText: 'Ej: Tocar el timbre 402, vuelto de S/ 100'),
            ),
          ),
          const SizedBox(height: 12),
          SectionCard(
            title: 'Resumen · ${cart.shopName ?? ''}',
            child: Column(
              children: [
                for (final item in cart.items)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      children: [
                        Text('${item.quantity}×', style: const TextStyle(fontWeight: FontWeight.w700)),
                        const SizedBox(width: 8),
                        Expanded(child: Text(item.product.name, maxLines: 1, overflow: TextOverflow.ellipsis)),
                        Text(money(item.lineTotal)),
                      ],
                    ),
                  ),
                const Divider(height: 20),
                AmountRow(label: 'Subtotal', value: cart.subtotal),
                AmountRow(label: 'Delivery', value: cart.deliveryFee, valueText: cart.deliveryFee == 0 ? 'Gratis' : null),
                const Divider(height: 20),
                AmountRow(label: 'Total a pagar', value: cart.total, bold: true),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Al confirmar, la tienda revisará tu pedido. Podrás cancelarlo sin costo hasta que la tienda lo acepte.',
            style: TextStyle(color: Colors.white38, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
