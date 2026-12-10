import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/navigation/wask_routes.dart';
import '../../../core/theme/wask_theme.dart';
import '../../../core/utils/format.dart';
import '../../shared/models/app_models.dart';
import '../../shared/widgets/common_widgets.dart';
import '../providers/cart_provider.dart';

/// Agrega al carrito; si es de otra tienda pide confirmación para vaciarlo.
Future<bool> addToCart(BuildContext context, Product product, {int quantity = 1, String? shopName}) async {
  final cart = context.read<CartProvider>();
  if (cart.conflictsWith(product)) {
    final replace = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: WaskColors.surface,
        title: const Text('¿Empezar un carrito nuevo?'),
        content: Text(
          'Tu carrito tiene productos de ${cart.shopName ?? 'otra tienda'}. '
          'Cada pedido es de una sola tienda.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text('Vaciar y agregar')),
        ],
      ),
    );
    if (replace != true) return false;
  }
  cart.add(product, quantity: quantity, shopName: shopName);
  if (context.mounted) showSnack(context, '${product.name} agregado al carrito');
  return true;
}

class ProductCard extends StatelessWidget {
  const ProductCard({super.key, required this.product, this.showShop = true});

  final Product product;
  final bool showShop;

  @override
  Widget build(BuildContext context) {
    final inCart = context.select<CartProvider, int>((c) => c.quantityOf(product.id));
    return Material(
      color: WaskColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => Navigator.pushNamed(context, WaskRoutes.productDetail, arguments: product),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: WaskColors.border),
          ),
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: SizedBox(width: double.infinity, child: ProductImage(url: product.imageUrl))),
              const SizedBox(height: 10),
              Text(
                product.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, height: 1.2),
              ),
              const SizedBox(height: 2),
              Text(
                showShop ? (product.shopName ?? product.specs) : (product.specs.isEmpty ? (product.brand ?? '') : product.specs),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: WaskColors.secondaryText, fontSize: 11.5),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      money(product.price),
                      style: const TextStyle(color: WaskColors.energyOrange, fontWeight: FontWeight.w800, fontSize: 15),
                    ),
                  ),
                  InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => addToCart(context, product),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: inCart > 0 ? WaskColors.energyOrange : WaskColors.electricBlue,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: inCart > 0
                          ? Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              child: Text('$inCart', style: const TextStyle(fontWeight: FontWeight.w800)),
                            )
                          : const Icon(Icons.add_rounded, size: 20),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Grilla de productos dentro de un CustomScrollView.
class ProductSliverGrid extends StatelessWidget {
  const ProductSliverGrid({super.key, required this.products, this.showShop = true});

  final List<Product> products;
  final bool showShop;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 220,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 0.66,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) => ProductCard(product: products[index], showShop: showShop),
          childCount: products.length,
        ),
      ),
    );
  }
}

/// Barra inferior "Ver carrito" que aparece cuando hay productos.
class CartBar extends StatelessWidget {
  const CartBar({super.key});

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    if (cart.isEmpty) return const SizedBox.shrink();
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        child: Material(
          color: WaskColors.electricBlue,
          borderRadius: BorderRadius.circular(16),
          elevation: 6,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => Navigator.pushNamed(context, WaskRoutes.cart),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                    decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(8)),
                    child: Text('${cart.totalItems}', style: const TextStyle(fontWeight: FontWeight.w800)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Ver carrito · ${cart.shopName ?? ''}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Text(money(cart.subtotal), style: const TextStyle(fontWeight: FontWeight.w800)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
