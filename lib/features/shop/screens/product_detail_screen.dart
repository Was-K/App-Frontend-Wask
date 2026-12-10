import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/wask_theme.dart';
import '../../../core/utils/format.dart';
import '../../shared/models/app_models.dart';
import '../../shared/providers/app_state_provider.dart';
import '../../shared/widgets/common_widgets.dart';
import '../../shared/widgets/wask_button.dart';
import '../providers/cart_provider.dart';
import '../widgets/product_widgets.dart';

class ProductDetailScreen extends StatefulWidget {
  const ProductDetailScreen({super.key, required this.product});

  final Product product;

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  late Product _product = widget.product;
  int _quantity = 1;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  /// Trae el detalle completo (descripción, precio vigente).
  Future<void> _refresh() async {
    try {
      final fresh = await context.read<AppStateProvider>().productsService.getProduct(widget.product.id);
      if (mounted) setState(() => _product = fresh);
    } catch (_) {
      // Se muestra lo que ya teníamos del listado.
    }
  }

  Future<void> _add() async {
    final added = await addToCart(context, _product, quantity: _quantity);
    if (added && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final p = _product;
    final inCart = context.select<CartProvider, int>((c) => c.quantityOf(p.id));

    return Scaffold(
      appBar: AppBar(title: Text(p.shopName ?? 'Producto')),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(
            children: [
              Container(
                decoration: BoxDecoration(
                  color: WaskColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: WaskColors.border),
                ),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: _quantity > 1 ? () => setState(() => _quantity--) : null,
                      icon: const Icon(Icons.remove_rounded),
                    ),
                    Text('$_quantity', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                    IconButton(
                      onPressed: _quantity < CartProvider.maxPerProduct ? () => setState(() => _quantity++) : null,
                      icon: const Icon(Icons.add_rounded),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: WaskButton(
                  label: 'Agregar · ${money(p.price * _quantity)}',
                  icon: Icons.add_shopping_cart_rounded,
                  expanded: true,
                  onPressed: _add,
                ),
              ),
            ],
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AspectRatio(aspectRatio: 1.3, child: ProductImage(url: p.imageUrl, radius: 20, iconSize: 64)),
          const SizedBox(height: 20),
          if (p.brand != null)
            Text(p.brand!.toUpperCase(),
                style: const TextStyle(color: WaskColors.electricBlue, fontWeight: FontWeight.w800, letterSpacing: 1)),
          const SizedBox(height: 4),
          Text(p.name, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          Text(money(p.price),
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: WaskColors.energyOrange)),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (p.category != null) Chip(label: Text(p.category!)),
              if (p.specs.isNotEmpty) Chip(label: Text(p.specs)),
              if (inCart > 0) Chip(label: Text('$inCart en tu carrito')),
            ],
          ),
          if (p.description != null) ...[
            const SizedBox(height: 16),
            Text(p.description!, style: const TextStyle(color: WaskColors.secondaryText, height: 1.45)),
          ],
          const SizedBox(height: 20),
          const SectionCard(
            child: Row(
              children: [
                Icon(Icons.verified_user_outlined, color: WaskColors.secondaryText),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Venta solo a mayores de 18 años. El repartidor puede pedir tu DNI al entregar.',
                    style: TextStyle(color: WaskColors.secondaryText, fontSize: 12.5),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
