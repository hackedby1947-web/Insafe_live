import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../bloc/cart_bloc.dart';
import '../data/shopping_repository.dart';
import '../models/shopping_models.dart';
import '../shopping_routes.dart';
import '../shopping_theme.dart';
import '../widgets/glass_card.dart';
import '../widgets/gradient_button.dart';
import '../widgets/price_text.dart';
import '../widgets/product_image.dart';
import '../widgets/small_widgets.dart';

/// Product details: image carousel + dots, name, price, rating, stock,
/// size / color, quantity, expandable description, fixed bottom bar.
class ProductDetailsScreen extends StatefulWidget {
  const ProductDetailsScreen({super.key, required this.productId});

  final String productId;

  @override
  State<ProductDetailsScreen> createState() => _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends State<ProductDetailsScreen> {
  final _page = PageController();

  Product? _product;
  bool     _loading = true;
  String?  _error;
  int      _imageIndex = 0;
  int      _qty = 1;
  String?  _size;
  String?  _color;
  bool     _expanded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error   = null;
    });
    try {
      // TODO: connect API — getProductById on the API repository.
      final p = await ShoppingRepository.instance.getProductById(widget.productId);
      if (!mounted) return;
      setState(() {
        _product = p;
        _loading = false;
        _error   = p == null ? 'Product not found' : null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error   = e.toString();
        _loading = false;
      });
    }
  }

  /// Size / color must be chosen when the product has them.
  bool _variantOk() {
    final p = _product!;
    String? missing;
    if (p.sizes.isNotEmpty && _size == null) missing = 'a size';
    if (p.colors.isNotEmpty && _color == null) missing = missing == null ? 'a color' : 'a size and a color';
    if (missing == null) return true;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text('Please select $missing'),
        backgroundColor: const Color(0xFF7F1D1D),
      ));
    return false;
  }

  CartItem _item() => CartItem(product: _product!, quantity: _qty, size: _size, color: _color);

  void _addToCart() {
    if (!_variantOk()) return;
    context.read<CartBloc>().add(CartItemAdded(_item()));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: const Text('Added to cart'),
        backgroundColor: const Color(0xFF2A1260),
        action: SnackBarAction(
          label: 'VIEW CART',
          textColor: ShopColors.gold,
          onPressed: () => context.push(ShoppingPaths.cart),
        ),
      ));
  }

  void _orderNow() {
    if (!_variantOk()) return;
    // "Order Now" checks out just this item (the cart is left as it is).
    context.push(ShoppingPaths.checkout, extra: <CartItem>[_item()]);
  }

  @override
  Widget build(BuildContext context) {
    final s = shopScale(context);
    final p = _product;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: ShopColors.bgTop,
        body: Stack(
          children: [
            const Positioned.fill(child: ShoppingBackground()),
            if (_loading)
              _skeleton(s)
            else if (p == null)
              SafeArea(
                child: Column(children: [
                  const ShopTopBar(title: 'Product'),
                  Expanded(
                    child: ShopMessage(
                      icon: Icons.error_outline_rounded,
                      title: _error ?? 'Product not found',
                      action: SizedBox(width: 160 * s, child: GradientButton(label: 'Retry', onTap: _load)),
                    ),
                  ),
                ]),
              )
            else
              _content(p, s),
          ],
        ),
        bottomNavigationBar: p == null || _loading ? null : _bottomBar(p, s),
      ),
    );
  }

  Widget _skeleton(double s) {
    final w = MediaQuery.sizeOf(context).width;
    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ShimmerBox(width: w, height: w),
          Padding(
            padding: EdgeInsets.all(16 * s),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ShimmerBox(height: 20 * s, radius: 8),
                SizedBox(height: 10 * s),
                ShimmerBox(width: 160 * s, height: 20 * s, radius: 8),
                SizedBox(height: 18 * s),
                ShimmerBox(width: 120 * s, height: 26 * s, radius: 8),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _content(Product p, double s) {
    final w      = MediaQuery.sizeOf(context).width;
    final top    = MediaQuery.paddingOf(context).top;
    final images = p.images.isEmpty ? const [''] : p.images;

    return CustomScrollView(
      slivers: [
        // Image carousel with dots + back / cart buttons over it.
        SliverToBoxAdapter(
          child: SizedBox(
            width: w,
            height: w,
            child: Stack(
              children: [
                PageView.builder(
                  controller: _page,
                  itemCount: images.length,
                  onPageChanged: (i) => setState(() => _imageIndex = i),
                  itemBuilder: (_, i) => ProductImage(
                    url: images[i],
                    seed: (int.tryParse(p.id.replaceAll(RegExp(r'\D'), '')) ?? 0) + i,
                    iconSize: 96 * s,
                  ),
                ),
                // Bottom fade into the page.
                const Positioned(
                  left: 0, right: 0, bottom: 0, height: 60,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end:   Alignment.bottomCenter,
                          colors: [Color(0x000D0618), Color(0xCC0D0618)],
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 14 * s, right: 14 * s, top: top + 8 * s,
                  child: Row(
                    children: [
                      ShopIconButton(icon: Icons.arrow_back_rounded, onTap: () => Navigator.maybePop(context)),
                      const Spacer(),
                      CartBadgeIcon(onTap: () => context.push(ShoppingPaths.cart)),
                    ],
                  ),
                ),
                if (images.length > 1)
                  Positioned(
                    left: 0, right: 0, bottom: 14 * s,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < images.length; i++)
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            margin: EdgeInsets.symmetric(horizontal: 3 * s),
                            width: (i == _imageIndex ? 18 : 7) * s,
                            height: 7 * s,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(4),
                              color: i == _imageIndex ? ShopColors.violetHi : Colors.white38,
                            ),
                          ),
                      ],
                    ),
                  ),
                if (p.hasDiscount)
                  Positioned(
                    left: 16 * s, bottom: 14 * s,
                    child: DiscountBadge(percent: p.discountPercent),
                  ),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(16 * s, 8 * s, 16 * s, 24 * s),
          sliver: SliverList.list(
            children: [
              Text(p.name,
                  style: TextStyle(
                      color: Colors.white, fontSize: 20 * s, fontWeight: FontWeight.w800, height: 1.3)),
              SizedBox(height: 10 * s),
              Row(
                children: [
                  Expanded(child: PriceText(product: p, fontSize: 24)),
                  _StockTag(stock: p.stock),
                ],
              ),
              SizedBox(height: 8 * s),
              RatingText(rating: p.rating, reviews: p.reviewCount, fontSize: 13),
              if (p.sizes.isNotEmpty) ...[
                SizedBox(height: 18 * s),
                _sectionTitle('Size', s),
                SizedBox(height: 8 * s),
                Wrap(
                  spacing: 8 * s,
                  runSpacing: 8 * s,
                  children: [
                    for (final v in p.sizes)
                      CategoryChip(label: v, selected: _size == v, onTap: () => setState(() => _size = v)),
                  ],
                ),
              ],
              if (p.colors.isNotEmpty) ...[
                SizedBox(height: 16 * s),
                _sectionTitle('Color', s),
                SizedBox(height: 8 * s),
                Wrap(
                  spacing: 8 * s,
                  runSpacing: 8 * s,
                  children: [
                    for (final v in p.colors)
                      CategoryChip(label: v, selected: _color == v, onTap: () => setState(() => _color = v)),
                  ],
                ),
              ],
              SizedBox(height: 18 * s),
              Row(
                children: [
                  _sectionTitle('Quantity', s),
                  const Spacer(),
                  QuantityStepper(
                    value: _qty,
                    max: p.stock < 1 ? 1 : p.stock,
                    onChanged: (v) => setState(() => _qty = v),
                  ),
                ],
              ),
              SizedBox(height: 18 * s),
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionTitle('Description', s),
                    SizedBox(height: 8 * s),
                    AnimatedSize(
                      duration: const Duration(milliseconds: 250),
                      alignment: Alignment.topCenter,
                      child: Text(
                        p.description,
                        maxLines: _expanded ? null : 3,
                        overflow: _expanded ? TextOverflow.visible : TextOverflow.ellipsis,
                        style: TextStyle(color: ShopColors.lavender, fontSize: 14 * s, height: 1.5),
                      ),
                    ),
                    SizedBox(height: 6 * s),
                    GestureDetector(
                      onTap: () => setState(() => _expanded = !_expanded),
                      child: Text(
                        _expanded ? 'Show less' : 'Read more',
                        style: TextStyle(
                            color: ShopColors.violetHi, fontSize: 13.5 * s, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _sectionTitle(String t, double s) => Text(
        t,
        style: TextStyle(color: Colors.white, fontSize: 15.5 * s, fontWeight: FontWeight.w700),
      );

  Widget _bottomBar(Product p, double s) {
    return Container(
      padding: EdgeInsets.fromLTRB(14 * s, 10 * s, 14 * s, 10 * s),
      decoration: BoxDecoration(
        color: const Color(0xF2120826),
        border: const Border(top: BorderSide(color: ShopColors.borderLo)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.4), blurRadius: 16)],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: GradientButton(
                label: 'Add to Cart',
                icon: Icons.add_shopping_cart_rounded,
                outlined: true,
                onTap: p.inStock ? _addToCart : null,
              ),
            ),
            SizedBox(width: 12 * s),
            Expanded(
              child: GradientButton(
                label: p.inStock ? 'Order Now' : 'Out of stock',
                icon: Icons.flash_on_rounded,
                onTap: p.inStock ? _orderNow : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StockTag extends StatelessWidget {
  const _StockTag({required this.stock});

  final int stock;

  @override
  Widget build(BuildContext context) {
    final s = shopScale(context);
    final (label, color) = stock <= 0
        ? ('Out of stock', ShopColors.red)
        : stock <= 10
            ? ('Only $stock left', const Color(0xFFF59E0B))
            : ('In stock', ShopColors.green);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10 * s, vertical: 4 * s),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: color.withValues(alpha: 0.16),
        border: Border.all(color: color.withValues(alpha: 0.7)),
      ),
      child: Text(label, style: TextStyle(color: color, fontSize: 12 * s, fontWeight: FontWeight.w700)),
    );
  }
}
