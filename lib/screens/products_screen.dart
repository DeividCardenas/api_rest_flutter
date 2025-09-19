// lib/screens/products_screen.dart
import 'dart:async';
import 'package:flutter/material.dart';
import '../models/product.dart';
import '../services/product_service.dart';
import '../widgets/product_card.dart';
import 'product_detail_screen.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({Key? key}) : super(key: key);

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final ProductService _service = ProductService();
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();

  final List<Product> _products = [];
  bool _loading = false;
  bool _loadingMore = false;
  String? _error;
  int _limit = 20;
  int _skip = 0;
  bool _hasMore = true;
  String? _query;

  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _searchController.addListener(_onSearchChanged);
    _fetchInitial();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      final q = _searchController.text.trim();
      if (q.isEmpty && _query == null) return;
      if (q.isNotEmpty && q == _query) return;
      _query = q.isEmpty ? null : q;
      _fetchInitial();
    });
  }

  Future<void> _fetchInitial() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
      _skip = 0;
      _hasMore = true;
    });

    try {
      final items = await _service.fetchProducts(limit: _limit, skip: _skip, search: _query);
      if (!mounted) return;
      _products.clear();
      _products.addAll(items);
      setState(() {
        _hasMore = items.length >= _limit;
      });
      // DEBUG: print('fetched ${items.length} products');
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _fetchMore() async {
    if (!_hasMore || _loadingMore || _loading) return;
    if (!mounted) return;
    setState(() => _loadingMore = true);
    try {
      _skip += _limit;
      final items = await _service.fetchProducts(limit: _limit, skip: _skip, search: _query);
      if (!mounted) return;
      _products.addAll(items);
      setState(() => _hasMore = items.length >= _limit);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error cargando más: $e')));
    } finally {
      if (!mounted) return;
      setState(() => _loadingMore = false);
    }
  }

  void _onScroll() {
    const threshold = 300.0;
    if (!_scrollController.hasClients) return;
    final maxScroll = _scrollController.position.maxScrollExtent;
    final current = _scrollController.position.pixels;
    if (maxScroll - current <= threshold) {
      _fetchMore();
    }
  }

  Widget _skeletonCard() {
    return Material(
      borderRadius: BorderRadius.circular(12),
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Column(children: [
          Expanded(child: Container(color: Colors.grey.shade200)),
          const SizedBox(height: 8),
          Container(height: 12, color: Colors.grey.shade200),
          const SizedBox(height: 6),
          Container(height: 10, width: 80, color: Colors.grey.shade200),
        ]),
      ),
    );
  }

  Widget _scrollableContent() {
    if (_loading && _products.isEmpty) {
      return GridView.builder(
        controller: _scrollController,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 0.68,
        ),
        itemCount: 6,
        itemBuilder: (_, __) => _skeletonCard(),
      );
    }

    if (_error != null && _products.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
        children: [
          Icon(Icons.error_outline, size: 72, color: Colors.red.shade400),
          const SizedBox(height: 12),
          Text('Error al cargar productos', textAlign: TextAlign.center, style: TextStyle(fontSize: 18, color: Colors.red.shade700)),
          const SizedBox(height: 8),
          Text(_error!, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          Center(child: ElevatedButton.icon(onPressed: _fetchInitial, icon: const Icon(Icons.refresh), label: const Text('Reintentar'))),
        ],
      );
    }

    if (_products.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
        children: [
          Icon(Icons.search_off, size: 72, color: Colors.grey.shade400),
          const SizedBox(height: 12),
          Text(
            _query == null || _query!.isEmpty ? 'No hay productos disponibles' : 'No se encontraron resultados para "${_query!}"',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, color: Colors.grey.shade700),
          ),
          const SizedBox(height: 16),
          Center(child: ElevatedButton.icon(onPressed: _fetchInitial, icon: const Icon(Icons.refresh), label: const Text('Reintentar'))),
        ],
      );
    }

    return LayoutBuilder(builder: (context, constraints) {
      final width = constraints.maxWidth;
      final crossAxisCount = width >= 1000 ? 4 : (width >= 700 ? 3 : 2);

      return GridView.builder(
        controller: _scrollController,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: crossAxisCount,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 0.68,
        ),
        itemCount: _products.length + (_loadingMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index >= _products.length) {
            return const Center(child: Padding(padding: EdgeInsets.all(8.0), child: CircularProgressIndicator()));
          }
          final p = _products[index];
          return ProductCard(
            product: p,
            onTap: () async {
              await Navigator.push<Product?>(
                context,
                MaterialPageRoute(builder: (_) => ProductDetailScreen(productId: p.id)),
              );
            },
          );
        },
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Productos'),
        centerTitle: true,
      ),
      body: Column(
        children: [
          // Search row: botón con ancho limitado para evitar errores de constraints.
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Row(children: [
              Expanded(
                child: ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _searchController,
                  builder: (context, value, child) {
                    return TextField(
                      controller: _searchController,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (_) {
                        final q = _searchController.text.trim();
                        _query = q.isEmpty ? null : q;
                        _fetchInitial();
                      },
                      decoration: InputDecoration(
                        hintText: 'Buscar productos (ej. phone, chair)',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: value.text.isNotEmpty
                            ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            _query = null;
                            _fetchInitial();
                          },
                        )
                            : null,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        isDense: true,
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(width: 12),

              // FIX: Constrained button para que no reciba 'infinite' width
              SizedBox(
                width: 96,
                child: ElevatedButton(
                  onPressed: _fetchInitial,
                  child: const Text('Refrescar'),
                ),
              ),
            ]),
          ),

          // Body: RefreshIndicator siempre envuelve un Scrollable
          Expanded(
            child: RefreshIndicator(
              onRefresh: _fetchInitial,
              child: _scrollableContent(),
            ),
          ),
        ],
      ),
    );
  }
}
