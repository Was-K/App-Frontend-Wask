import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../shared/models/app_models.dart';
import '../../shared/providers/app_state_provider.dart';
import '../../shared/widgets/common_widgets.dart';
import '../../shop/widgets/product_widgets.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  static const _suggestions = ['Cerveza', 'Pisco', 'Ron', 'Whisky', 'Vino', 'Vodka'];

  final _controller = TextEditingController();
  Timer? _debounce;
  List<Product> _results = <Product>[];
  bool _loading = false;
  String? _error;
  String _lastQuery = '';

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () => _search(value));
    setState(() {});
  }

  Future<void> _search(String raw) async {
    final query = raw.trim();
    if (query.length < 2) {
      setState(() {
        _results = <Product>[];
        _lastQuery = '';
        _error = null;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await context.read<AppStateProvider>().productsService.getProducts(q: query);
      // Ignora respuestas viejas si el usuario siguió escribiendo.
      if (!mounted || _controller.text.trim() != query) return;
      setState(() {
        _results = results;
        _lastQuery = query;
      });
    } catch (error) {
      if (mounted) setState(() => _error = friendlyError(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _useSuggestion(String value) {
    _controller.text = value;
    _search(value);
  }

  @override
  Widget build(BuildContext context) {
    final hasQuery = _controller.text.trim().length >= 2;

    return Scaffold(
      appBar: AppBar(title: const Text('Buscar')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: TextField(
              controller: _controller,
              onChanged: _onChanged,
              textInputAction: TextInputAction.search,
              onSubmitted: _search,
              decoration: InputDecoration(
                hintText: 'Producto, marca o categoría',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _controller.text.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () {
                          _controller.clear();
                          _search('');
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
              ),
            ),
          ),
          if (_loading) const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: !hasQuery
                ? ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      const Text('Búsquedas populares', style: TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final s in _suggestions)
                            ActionChip(label: Text(s), onPressed: () => _useSuggestion(s)),
                        ],
                      ),
                    ],
                  )
                : _error != null
                    ? MessageView(
                        icon: Icons.wifi_off_rounded,
                        title: 'No pudimos buscar',
                        subtitle: _error,
                        isError: true,
                        actionLabel: 'Reintentar',
                        onAction: () => _search(_controller.text),
                      )
                    : (_results.isEmpty && !_loading && _lastQuery.isNotEmpty)
                        ? MessageView(
                            icon: Icons.search_off_rounded,
                            title: 'Sin resultados para "$_lastQuery"',
                            subtitle: 'Prueba con otra marca o categoría.',
                          )
                        : CustomScrollView(slivers: [
                            ProductSliverGrid(products: _results),
                            const SliverToBoxAdapter(child: SizedBox(height: 24)),
                          ]),
          ),
        ],
      ),
    );
  }
}
