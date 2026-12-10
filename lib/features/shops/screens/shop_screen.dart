import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/wask_theme.dart';
import '../../shared/models/app_models.dart';
import '../../shared/providers/app_state_provider.dart';
import '../../shared/widgets/common_widgets.dart';
import '../../shop/widgets/product_widgets.dart';

class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key, required this.shop});

  final Shop shop;

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  List<Product> _products = <Product>[];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = _products.isEmpty;
      _error = null;
    });
    try {
      final products = await context.read<AppStateProvider>().productsService.getProducts(businessId: widget.shop.id);
      if (mounted) setState(() => _products = products);
    } catch (error) {
      if (mounted) setState(() => _error = friendlyError(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final shop = widget.shop;
    // Agrupado por categoría para que el catálogo se lea como una carta.
    final byCategory = <String, List<Product>>{};
    for (final p in _products) {
      byCategory.putIfAbsent(p.category ?? 'Otros', () => <Product>[]).add(p);
    }

    return Scaffold(
      appBar: AppBar(title: Text(shop.name)),
      bottomNavigationBar: const CartBar(),
      body: RefreshIndicator(
        onRefresh: _load,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: SectionCard(
                  child: Row(
                    children: [
                      SizedBox(width: 64, height: 64, child: ProductImage(url: shop.logo, radius: 16)),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(shop.name, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                            if (shop.address != null) ...[
                              const SizedBox(height: 4),
                              Text(shop.address!, style: const TextStyle(color: WaskColors.secondaryText, fontSize: 12.5)),
                            ],
                            const SizedBox(height: 6),
                            const Text('Abierto · Entrega ~30 min',
                                style: TextStyle(color: WaskColors.success, fontSize: 12.5, fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (_loading)
              const SliverFillRemaining(hasScrollBody: false, child: LoadingView())
            else if (_error != null)
              SliverFillRemaining(
                hasScrollBody: false,
                child: MessageView(
                  icon: Icons.wifi_off_rounded,
                  title: 'No pudimos cargar los productos',
                  subtitle: _error,
                  actionLabel: 'Reintentar',
                  onAction: _load,
                  isError: true,
                ),
              )
            else if (_products.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: MessageView(
                  icon: Icons.inventory_2_outlined,
                  title: 'Esta tienda aún no publica productos',
                ),
              )
            else
              for (final entry in byCategory.entries) ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 10),
                    child: Text(entry.key, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                  ),
                ),
                ProductSliverGrid(products: entry.value, showShop: false),
              ],
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        ),
      ),
    );
  }
}
