import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../bloc/cart_bloc.dart';
import '../data/shopping_repository.dart';
import '../models/shopping_models.dart';
import '../shopping_routes.dart';
import '../shopping_theme.dart';
import '../widgets/product_card.dart';
import '../widgets/product_image.dart';
import '../widgets/review_widgets.dart';
import '../widgets/small_widgets.dart';

class ProductDetailsScreen extends StatefulWidget {
  const ProductDetailsScreen({super.key, required this.productId});
  final int productId;

  @override
  State<ProductDetailsScreen> createState() => _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends State<ProductDetailsScreen> {
  Product? _p;
  String?  _error;
  bool     _loading = true;
  bool     _adding = false;

  String? _size;
  String? _color;
  int     _qty = 1;
  int     _imageIndex = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final p = await ShoppingRepository.instance.product(widget.productId);
      if (!mounted) return;
      setState(() {
        _p = p;
        _loading = false;
        // Pre-select when there is only one choice.
        if (_sizes.length == 1) _size = _sizes.first;
        if (_colors.length == 1) _color = _colors.first;
      });
    } on ShopException catch (e) {
      if (mounted) setState(() { _loading = false; _error = e.message; });
    } catch (_) {
      if (mounted) setState(() { _loading = false; _error = 'Could not load this product.'; });
    }
  }

  List<ProductVariant> get _variants => _p?.variants ?? const [];
  List<String> get _sizes  => _variants.map((v) => v.size).whereType<String>().toSet().toList();
  List<String> get _colors => _variants.map((v) => v.color).whereType<String>().toSet().toList();

  /// Variant matching the chosen size/color (null until fully chosen).
  ProductVariant? get _variant {
    if (_variants.isEmpty) return null;
    if (_sizes.isNotEmpty && _size == null) return null;
    if (_colors.isNotEmpty && _color == null) return null;
    for (final v in _variants) {
      if (v.size == _size && v.color == _color) return v;
    }
    return null;
  }

  bool _sizeAvailable(String s) => _variants.any(
      (v) => v.size == s && v.inStock && (_color == null || v.color == _color));
  bool _colorAvailable(String c) => _variants.any(
      (v) => v.color == c && v.inStock && (_size == null || v.size == _size));

  String? get _choiceHint {
    if (_sizes.isNotEmpty && _size == null) return 'Please choose a size';
    if (_colors.isNotEmpty && _color == null) return 'Please choose a color';
    final v = _variant;
    if (v == null) return 'This option is not available';
    if (!v.inStock) return 'This option is out of stock';
    return null;
  }

  Future<void> _addToCart() async {
    final hint = _choiceHint;
    if (hint != null) { showShopSnack(context, hint, error: true); return; }
    if (_adding) return;
    setState(() => _adding = true);
    final err = await context.read<CartBloc>()
        .add(productId: _p!.id, variantId: _variant!.id, qty: _qty);
    if (!mounted) return;
    setState(() => _adding = false);
    showShopSnack(context, err?.message ?? 'Added to cart', error: err != null);
  }

  void _buyNow() {
    final hint = _choiceHint;
    if (hint != null) { showShopSnack(context, hint, error: true); return; }
    context.push(ShoppingPaths.checkout,
        extra: [BuyNowLine(product: _p!, variant: _variant!, qty: _qty)]);
  }

  @override
  Widget build(BuildContext context) {
    final p = _p;
    return ShopPage(
      appBar: shopAppBar(context, 'Product Details', actions: [
        if (p != null) WishlistHeart(product: p, size: 22),
        BlocBuilder<CartBloc, CartState>(
          buildWhen: (a, b) => a.count != b.count,
          builder: (ctx, st) => IconButton(
            tooltip: 'Cart',
            onPressed: () => ctx.push(ShoppingPaths.cart),
            icon: Stack(clipBehavior: Clip.none, children: [
              const Icon(Icons.shopping_cart_outlined, color: ShopColors.ink),
              if (st.count > 0) Positioned(right: -8, top: -8, child: CountBadge(st.count)),
            ]),
          ),
        ),
      ]),
      bottomBar: p == null ? null : _bottomBar(p),
      child: _loading
          ? const _DetailsSkeleton()
          : _error != null
              ? Center(child: SingleChildScrollView(child: ShopStateView.error(_error!, _load)))
              : _content(p!),
    );
  }

  Widget _content(Product p) {
    final gallery = p.gallery;
    final v = _variant;
    final price = v?.price ?? p.price;
    final maxQty = v == null ? 1 : (v.stock < 1 ? 1 : v.stock.clamp(1, 20));
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        // Gallery
        Container(
          color: Colors.white,
          child: AspectRatio(
            aspectRatio: 1.1,
            child: Stack(children: [
              PageView.builder(
                itemCount: gallery.isEmpty ? 1 : gallery.length,
                onPageChanged: (i) => setState(() => _imageIndex = i),
                itemBuilder: (_, i) => Padding(
                  padding: const EdgeInsets.all(18),
                  child: ProductImage(
                    url: gallery.isEmpty ? null : gallery[i],
                    cacheWidth: MediaQuery.sizeOf(context).width,
                    iconSize: 56,
                  ),
                ),
              ),
              if (p.hasDiscount)
                Positioned(left: 14, top: 14, child: DiscountBadge(p.discountPercent, scale: 1.2)),
              if (gallery.length > 1)
                Positioned(
                  left: 0, right: 0, bottom: 10,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(gallery.length, (i) => AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: i == _imageIndex ? 16 : 6, height: 6,
                      decoration: BoxDecoration(
                        color: i == _imageIndex ? ShopColors.violet : ShopColors.line,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    )),
                  ),
                ),
            ]),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(p.name,
                style: const TextStyle(
                    color: ShopColors.ink, fontSize: 19, fontWeight: FontWeight.w800, height: 1.3)),
            if (p.hasRating) ...[
              const SizedBox(height: 6),
              Row(children: [
                const Icon(Icons.star_rounded, color: ShopColors.star, size: 18),
                const SizedBox(width: 3),
                Text('${p.ratingAvg.toStringAsFixed(1)} (${compactK(p.ratingCount)} reviews)',
                    style: const TextStyle(color: ShopColors.text, fontSize: 13)),
              ]),
            ],
            const SizedBox(height: 10),
            ShopPrice(price: price, oldPrice: p.oldPrice, size: 24),
            if (v != null) ...[
              const SizedBox(height: 6),
              Text(v.inStock ? 'In stock (${v.stock})' : 'Out of stock',
                  style: TextStyle(
                      color: v.inStock ? ShopColors.green : ShopColors.red,
                      fontSize: 13, fontWeight: FontWeight.w700)),
            ],

            if (_sizes.isNotEmpty) ...[
              const SizedBox(height: 18),
              const _Label('Size'),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final s in _sizes)
                  _Chip(
                    label: s,
                    selected: _size == s,
                    enabled: _sizeAvailable(s),
                    onTap: () => setState(() { _size = _size == s ? null : s; _qty = 1; }),
                  ),
              ]),
            ],
            if (_colors.isNotEmpty) ...[
              const SizedBox(height: 16),
              const _Label('Color'),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final c in _colors)
                  _Chip(
                    label: c,
                    swatch: _hex(_variants.firstWhere((v) => v.color == c).colorHex),
                    selected: _color == c,
                    enabled: _colorAvailable(c),
                    onTap: () => setState(() { _color = _color == c ? null : c; _qty = 1; }),
                  ),
              ]),
            ],
            const SizedBox(height: 18),
            Row(children: [
              const _Label('Quantity'),
              const Spacer(),
              QtyStepper(
                qty: _qty,
                max: maxQty,
                onChanged: (q) => setState(() => _qty = q),
              ),
            ]),
            if (p.description.isNotEmpty) ...[
              const SizedBox(height: 18),
              const _Label('Description'),
              Text(p.description,
                  style: const TextStyle(color: ShopColors.text, fontSize: 14, height: 1.55)),
            ],
            const SizedBox(height: 20),
            _ReviewsSection(productId: p.id),
          ]),
        ),
      ],
    );
  }

  Widget _bottomBar(Product p) {
    final inStock = p.inStock;
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 12, offset: const Offset(0, -2))],
        ),
        child: Row(children: [
          Expanded(
            child: ShopOutlineButton(
              label: 'Add to Cart',
              icon: Icons.shopping_cart_outlined,
              loading: _adding,
              onTap: inStock ? _addToCart : null,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: ShopButton(
              label: inStock ? 'Buy Now' : 'Out of Stock',
              icon: Icons.flash_on_rounded,
              onTap: inStock ? _buyNow : null,
            ),
          ),
        ]),
      ),
    );
  }

  static Color? _hex(String? hex) {
    if (hex == null) return null;
    final h = hex.replaceAll('#', '');
    if (h.length != 6) return null;
    final v = int.tryParse(h, radix: 16);
    return v == null ? null : Color(0xFF000000 | v);
  }
}

/// "Ratings & Reviews": summary, 5→1 bars, latest 3 reviews, See All.
class _ReviewsSection extends StatefulWidget {
  const _ReviewsSection({required this.productId});
  final int productId;

  @override
  State<_ReviewsSection> createState() => _ReviewsSectionState();
}

class _ReviewsSectionState extends State<_ReviewsSection> {
  RatingSummary? _summary;
  List<ShopReview> _latest = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    final repo = ShoppingRepository.instance;
    try {
      final r = await Future.wait([repo.ratingSummary(widget.productId), repo.productReviews(widget.productId)]);
      if (!mounted) return;
      setState(() {
        _summary = r[0] as RatingSummary;
        _latest  = (r[1] as Paged<ShopReview>).items.take(3).toList();
        _loading = false;
      });
    } on ShopException catch (e) {
      if (mounted) setState(() { _loading = false; _error = e.message; });
    } catch (_) {
      if (mounted) setState(() { _loading = false; _error = 'Could not load reviews.'; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _summary;
    return ShopCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Ratings & Reviews',
            style: TextStyle(color: ShopColors.ink, fontSize: 16.5, fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        if (_loading) ...[
          const ReviewTileSkeleton(),
          const ReviewTileSkeleton(),
        ] else if (_error != null)
          Row(children: [
            Expanded(child: Text(_error!, style: const TextStyle(color: ShopColors.muted, fontSize: 13))),
            TextButton(onPressed: _load,
                child: const Text('Retry', style: TextStyle(color: ShopColors.violet, fontWeight: FontWeight.w800))),
          ])
        else if (s == null || s.count == 0)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 6),
            child: Row(children: [
              Icon(Icons.rate_review_outlined, color: ShopColors.muted, size: 20),
              SizedBox(width: 8),
              Expanded(
                child: Text('No reviews yet. Buyers can review after delivery.',
                    style: TextStyle(color: ShopColors.muted, fontSize: 13.5)),
              ),
            ]),
          )
        else ...[
          RatingSummaryView(summary: s),
          const Divider(height: 26, color: ShopColors.line),
          for (var i = 0; i < _latest.length; i++) ...[
            if (i > 0) const Divider(height: 22, color: ShopColors.line),
            ReviewTile(review: _latest[i]),
          ],
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ShopOutlineButton(
              label: 'See All Reviews (${s.count})',
              height: 44,
              onTap: () => context.push(ShoppingPaths.productReviews(widget.productId)),
            ),
          ),
        ],
      ]),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text,
            style: const TextStyle(color: ShopColors.ink, fontSize: 15, fontWeight: FontWeight.w800)),
      );
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.selected,
    required this.enabled,
    required this.onTap,
    this.swatch,
  });

  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;
  final Color? swatch;

  @override
  Widget build(BuildContext context) {
    final fg = !enabled ? ShopColors.muted : selected ? Colors.white : ShopColors.ink;
    return InkWell(
      onTap: enabled || selected ? onTap : null,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? ShopColors.violet : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: selected ? ShopColors.violet : ShopColors.line, width: 1.3),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (swatch != null) ...[
            Container(
              width: 14, height: 14,
              decoration: BoxDecoration(
                color: swatch, shape: BoxShape.circle,
                border: Border.all(color: Colors.black12),
              ),
            ),
            const SizedBox(width: 6),
          ],
          Text(label,
              style: TextStyle(
                color: fg, fontSize: 13.5, fontWeight: FontWeight.w700,
                decoration: enabled ? null : TextDecoration.lineThrough,
              )),
        ]),
      ),
    );
  }
}

class _DetailsSkeleton extends StatelessWidget {
  const _DetailsSkeleton();

  @override
  Widget build(BuildContext context) => ShopShimmer(
        child: ListView(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: const [
            AspectRatio(aspectRatio: 1.1, child: SkeletonBox(radius: 18)),
            SizedBox(height: 16),
            SkeletonBox(height: 20, radius: 6),
            SizedBox(height: 8),
            SkeletonBox(height: 20, width: 180, radius: 6),
            SizedBox(height: 14),
            SkeletonBox(height: 26, width: 140, radius: 6),
            SizedBox(height: 20),
            SkeletonBox(height: 40, radius: 12),
          ],
        ),
      );
}
