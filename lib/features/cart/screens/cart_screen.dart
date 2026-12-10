import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/navigation/wask_routes.dart';
import '../../../core/theme/wask_theme.dart';
import '../../../core/utils/format.dart';
import '../../shared/widgets/common_widgets.dart';
import '../../shared/widgets/wask_button.dart';
import '../../shop/providers/cart_provider.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tu carrito'),
        actions: [
          if (!cart.isEmpty)
            TextButton(
              onPressed: () => cart.clear(),
              child: const Text('Vaciar', style: TextStyle(color: WaskColors.danger)),
            ),
        ],
      ),
      bottomNavigationBar: cart.isEmpty
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: WaskButton(
                  label: 'Continuar · ${money(cart.total)}',
                  expanded: true,
                  onPressed: () => Navigator.pushNamed(context, WaskRoutes.checkout),
                ),
              ),
            ),
      body: cart.isEmpty
          ? MessageView(
              icon: Icons.shopping_cart_outlined,
              title: 'Tu carrito está vacío',
              subtitle: 'Agrega productos de una licorería para hacer tu pedido.',
              actionLabel: 'Ver tiendas',
              onAction: () => Navigator.pop(context),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  children: [
                    const Icon(Icons.storefront_rounded, color: WaskColors.electricBlue),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(cart.shopName ?? 'Tienda',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                for (final item in cart.items)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: WaskColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: WaskColors.border),
                    ),
                    child: Row(
                      children: [
                        SizedBox(width: 56, height: 56, child: ProductImage(url: item.product.imageUrl, iconSize: 22)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(item.product.name,
                                  maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                              const SizedBox(height: 4),
                              Text(money(item.lineTotal),
                                  style: const TextStyle(color: WaskColors.energyOrange, fontWeight: FontWeight.w800)),
                            ],
                          ),
                        ),
                        _QuantityStepper(
                          quantity: item.quantity,
                          onMinus: () => cart.decrement(item.product.id),
                          onPlus: () => cart.increment(item.product.id),
                        ),
                      ],
                    ),
                  ),
                if (cart.missingForFreeDelivery > 0)
                  Container(
                    margin: const EdgeInsets.only(top: 4, bottom: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: WaskColors.electricBlue.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.local_shipping_outlined, color: WaskColors.electricBlue),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text('Agrega ${money(cart.missingForFreeDelivery)} más y el delivery es gratis.'),
                        ),
                      ],
                    ),
                  ),
                SectionCard(
                  child: Column(
                    children: [
                      AmountRow(label: 'Subtotal', value: cart.subtotal),
                      AmountRow(
                        label: 'Delivery',
                        value: cart.deliveryFee,
                        valueText: cart.deliveryFee == 0 ? 'Gratis' : null,
                      ),
                      const Divider(height: 20),
                      AmountRow(label: 'Total', value: cart.total, bold: true),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

class _QuantityStepper extends StatelessWidget {
  const _QuantityStepper({required this.quantity, required this.onMinus, required this.onPlus});

  final int quantity;
  final VoidCallback onMinus;
  final VoidCallback onPlus;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(color: WaskColors.surfaceHigh, borderRadius: BorderRadius.circular(12)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: onMinus,
            icon: Icon(quantity <= 1 ? Icons.delete_outline_rounded : Icons.remove_rounded, size: 18),
          ),
          Text('$quantity', style: const TextStyle(fontWeight: FontWeight.w800)),
          IconButton(visualDensity: VisualDensity.compact, onPressed: onPlus, icon: const Icon(Icons.add_rounded, size: 18)),
        ],
      ),
    );
  }
}
