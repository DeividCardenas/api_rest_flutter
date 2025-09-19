// lib/screens/product_detail_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../config/constants.dart';
import '../models/product.dart';
import '../services/product_service.dart';
import '../widgets/rating_stars.dart';
import '../widgets/price_chip.dart';

class ProductDetailScreen extends StatefulWidget {
  final int productId;
  const ProductDetailScreen({Key? key, required this.productId}) : super(key: key);

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  final ProductService _service = ProductService();
  Product? _product;
  bool _loading = false;
  String? _error;

  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _fetch() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final p = await _service.fetchProductById(widget.productId);
      if (!mounted) return;
      setState(() => _product = p);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Widget _imageWidget(String? url, {BoxFit fit = BoxFit.cover}) {
    if (url == null || url.trim().isEmpty) {
      return Container(
        color: Colors.grey.shade200,
        alignment: Alignment.center,
        child: const Icon(Icons.image_not_supported, size: 56, color: Colors.grey),
      );
    }

    return Image.network(
      url,
      fit: fit,
      width: double.infinity,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return const Center(child: CircularProgressIndicator());
      },
      errorBuilder: (context, _, __) {
        return Container(
          color: Colors.grey.shade200,
          alignment: Alignment.center,
          child: const Icon(Icons.broken_image, size: 56, color: Colors.grey),
        );
      },
    );
  }

  void _copyLinkToClipboard() {
    if (_product == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Producto no disponible para compartir')));
      return;
    }
    final link = '${AppConstants.baseUrl}${AppConstants.productById(_product!.id)}';
    Clipboard.setData(ClipboardData(text: link)).then((_) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enlace copiado al portapapeles')));
    }).catchError((_) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No se pudo copiar el enlace')));
    });
  }

  void _addToCart() {
    // Simulación sencilla: mostrar snackbar. En producción usar provider/riverpod/etc.
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Añadido al carrito (simulado)')));
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(_product?.title ?? 'Detalle producto'),
        actions: [
          IconButton(
            tooltip: 'Copiar enlace',
            icon: const Icon(Icons.copy),
            onPressed: _product == null ? null : _copyLinkToClipboard,
          ),
        ],
      ),
      bottomNavigationBar: _product == null
          ? null
          : SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _addToCart,
                  icon: const Icon(Icons.shopping_cart_checkout),
                  label: const Text('Agregar al carrito'),
                  style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                ),
              ),
              const SizedBox(width: 12),
              OutlinedButton(
                onPressed: () {
                  // ejemplo: filtrar por categoría (simulado)
                  if (_product != null) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Filtrar por: ${_product!.category} (simulado)')));
                  }
                },
                child: const Icon(Icons.category),
                style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
              )
            ],
          ),
        ),
      ),
      body: SafeArea(
        child: _buildBody(textTheme),
      ),
    );
  }

  Widget _buildBody(TextTheme textTheme) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline, size: 56, color: Colors.red.shade400),
              const SizedBox(height: 12),
              Text('Error al cargar el producto', style: TextStyle(color: Colors.red.shade700, fontSize: 16)),
              const SizedBox(height: 8),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              ElevatedButton.icon(onPressed: _fetch, icon: const Icon(Icons.refresh), label: const Text('Reintentar')),
            ],
          ),
        ),
      );
    }

    if (_product == null) {
      return const Center(child: Text('Producto no encontrado'));
    }

    final images = (_product!.images.isNotEmpty) ? _product!.images : (_product!.thumbnail.isNotEmpty ? [_product!.thumbnail] : []);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Carousel principal
          SizedBox(
            height: 340,
            child: Stack(
              children: [
                PageView.builder(
                  controller: _pageController,
                  itemCount: images.length,
                  onPageChanged: (index) {
                    if (!mounted) return;
                    setState(() => _currentPage = index);
                  },
                  itemBuilder: (context, index) {
                    final img = images[index];
                    // Hero: usa tag consistente con la ProductCard si la agregas allí
                    return Hero(
                      tag: 'product-image-${_product!.id}',
                      child: _imageWidget(img, fit: BoxFit.cover),
                    );
                  },
                ),

                // Page indicator (bottom-left)
                Positioned(
                  left: 12,
                  bottom: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    decoration: BoxDecoration(color: Colors.black45, borderRadius: BorderRadius.circular(20)),
                    child: Text('${_currentPage + 1}/${images.length}', style: const TextStyle(color: Colors.white)),
                  ),
                ),
              ],
            ),
          ),

          // Thumbnails
          if (images.isNotEmpty) ...[
            const SizedBox(height: 8),
            SizedBox(
              height: 72,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                scrollDirection: Axis.horizontal,
                itemCount: images.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final url = images[index];
                  final selected = index == _currentPage;
                  return GestureDetector(
                    onTap: () {
                      _pageController.animateToPage(index, duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
                      setState(() => _currentPage = index);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: selected ? 86 : 72,
                      height: selected ? 86 : 72,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: selected ? Theme.of(context).colorScheme.primary : Colors.transparent, width: 2),
                        color: Colors.grey.shade100,
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: _imageWidget(url, fit: BoxFit.cover),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],

          // Details
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      _product!.title,
                      style: textTheme.titleLarge ?? const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                  ),
                  PriceChip(price: _product!.price, discountPct: _product!.discountPercentage),
                ],
              ),

              const SizedBox(height: 8),
              Row(children: [
                RatingStars(rating: _product!.rating),
                const SizedBox(width: 8),
                Text('${_product!.rating} • ${_product!.stock} en stock', style: const TextStyle(fontSize: 14)),
              ]),

              const SizedBox(height: 12),
              Text(_product!.description, style: const TextStyle(fontSize: 16)),
              const SizedBox(height: 16),

              Wrap(spacing: 8, runSpacing: 8, children: [
                Chip(label: Text('Marca: ${_product!.brand}')),
                Chip(label: Text('Categoría: ${_product!.category}')),
                Chip(label: Text('SKU: ${_product!.id}')),
              ]),

              const SizedBox(height: 20),

              // Actions dentro del scroll (botón principal está en bottomNavigationBar)
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: () {
                      // ejemplo: ver más productos de la misma marca (simulado)
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Filtrar por marca: ${_product!.brand} (simulado)')));
                    },
                    icon: const Icon(Icons.branding_watermark),
                    label: const Text('Ver más de la marca'),
                  ),
                  const SizedBox(width: 12),
                  FilledButton.icon(
                    onPressed: () {
                      // ejemplo secundario
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Guardado en favoritos (simulado)')));
                    },
                    icon: const Icon(Icons.favorite_border),
                    label: const Text('Favorito'),
                  )
                ],
              ),

              const SizedBox(height: 36),
            ]),
          ),
        ],
      ),
    );
  }
}
