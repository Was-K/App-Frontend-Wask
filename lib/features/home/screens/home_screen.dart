import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/config/app_config.dart';
import '../../../core/navigation/wask_routes.dart';
import '../../../core/theme/wask_theme.dart';
import '../../../core/utils/format.dart';
import '../../shared/models/app_models.dart';
import '../../shared/providers/app_state_provider.dart';
import '../../shared/widgets/common_widgets.dart';
import '../../shop/widgets/product_widgets.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.onOpenSearch});

  final VoidCallback onOpenSearch;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Shop> _shops = <Shop>[];
  List<Product> _products = <Product>[];
  String? _category;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final appState = context.read<AppStateProvider>();
    setState(() {
      _loading = _products.isEmpty;
      _error = null;
    });
    try {
      final results = await Future.wait([
        appState.shopsService.getShops(),
        appState.productsService.getProducts(),
      ]);
      if (!mounted) return;
      setState(() {
        _shops = results[0] as List<Shop>;
        _products = results[1] as List<Product>;
      });
    } catch (error) {
      if (mounted) setState(() => _error = friendlyError(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<String> get _categories {
    final set = <String>{for (final p in _products) if ((p.category ?? '').isNotEmpty) p.category!};
    return set.toList()..sort();
  }

  List<Product> get _visibleProducts =>
      _category == null ? _products : _products.where((p) => p.category == _category).toList();

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppStateProvider>();

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _load,
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(child: _Header(appState: appState, onOpenSearch: widget.onOpenSearch)),
              if (_loading)
                const SliverFillRemaining(hasScrollBody: false, child: LoadingView(message: 'Cargando tiendas…'))
              else if (_error != null)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: MessageView(
                    icon: Icons.wifi_off_rounded,
                    title: 'No pudimos cargar el catálogo',
                    subtitle: _error,
                    actionLabel: 'Reintentar',
                    onAction: _load,
                    isError: true,
                  ),
                )
              else if (_shops.isEmpty && _products.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: MessageView(
                    icon: Icons.storefront_rounded,
                    title: 'Aún no hay tiendas abiertas',
                    subtitle: 'Las licorerías aliadas aparecerán aquí. Desliza hacia abajo para actualizar.',
                  ),
                )
              else ...[
                const SliverToBoxAdapter(child: _PromoBanner()),
                if (_shops.isNotEmpty) ...[
                  const SliverToBoxAdapter(child: _SectionTitle('Licorerías aliadas')),
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: 132,
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        scrollDirection: Axis.horizontal,
                        itemCount: _shops.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 12),
                        itemBuilder: (context, i) => _ShopCard(shop: _shops[i]),
                      ),
                    ),
                  ),
                ],
                const SliverToBoxAdapter(child: _SectionTitle('Productos')),
                if (_categories.length > 1)
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: 44,
                      child: ListView(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        scrollDirection: Axis.horizontal,
                        children: [
                          _CategoryChip(label: 'Todos', selected: _category == null, onTap: () => setState(() => _category = null)),
                          for (final c in _categories)
                            _CategoryChip(label: c, selected: _category == c, onTap: () => setState(() => _category = c)),
                        ],
                      ),
                    ),
                  ),
                const SliverToBoxAdapter(child: SizedBox(height: 8)),
                ProductSliverGrid(products: _visibleProducts),
                const SliverToBoxAdapter(child: SizedBox(height: 24)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.appState, required this.onOpenSearch});

  final AppStateProvider appState;
  final VoidCallback onOpenSearch;

  @override
  Widget build(BuildContext context) {
    final address = appState.selectedAddress;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => Navigator.pushNamed(context, WaskRoutes.addresses),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Icon(Icons.location_on_rounded,
                      color: address == null ? WaskColors.warning : WaskColors.energyOrange, size: 20),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      address == null ? 'Agrega tu dirección de entrega' : '${address.label} · ${address.street}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const Icon(Icons.keyboard_arrow_down_rounded),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text('Hola, ${appState.firstName} 👋', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
          const Text('¿Qué vamos a tomar hoy?', style: TextStyle(color: WaskColors.secondaryText)),
          const SizedBox(height: 14),
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onOpenSearch,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              decoration: BoxDecoration(
                color: WaskColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: WaskColors.border),
              ),
              child: const Row(
                children: [
                  Icon(Icons.search_rounded, color: WaskColors.secondaryText),
                  SizedBox(width: 10),
                  Text('Buscar cerveza, pisco, ron…', style: TextStyle(color: Colors.white38)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PromoBanner extends StatelessWidget {
  const _PromoBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(
          colors: [Color(0xFF0B3D91), WaskColors.electricBlue],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Delivery gratis desde ${money(AppConfig.freeDeliveryThreshold)}',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 4),
                Text(
                  'Llegamos en ~${AppConfig.deliveryPromiseMinutes} min a ${AppConfig.coverageDistricts.join(', ')}.',
                  style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                ),
              ],
            ),
          ),
          const Icon(Icons.delivery_dining_rounded, size: 48, color: Colors.white),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 22, 16, 12),
      child: Text(text, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
    );
  }
}

class _ShopCard extends StatelessWidget {
  const _ShopCard({required this.shop});

  final Shop shop;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: WaskColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => Navigator.pushNamed(context, WaskRoutes.shop, arguments: shop),
        child: Container(
          width: 210,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: WaskColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  SizedBox(width: 44, height: 44, child: ProductImage(url: shop.logo, radius: 12, iconSize: 22)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(shop.name,
                        maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800)),
                  ),
                ],
              ),
              const Spacer(),
              Text(
                shop.address ?? shop.industry ?? 'Licorería',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: WaskColors.secondaryText, fontSize: 12),
              ),
              const SizedBox(height: 4),
              const Row(
                children: [
                  Icon(Icons.circle, size: 8, color: WaskColors.success),
                  SizedBox(width: 6),
                  Text('Abierto', style: TextStyle(color: WaskColors.success, fontSize: 12, fontWeight: FontWeight.w700)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(label: Text(label), selected: selected, onSelected: (_) => onTap()),
    );
  }
}
