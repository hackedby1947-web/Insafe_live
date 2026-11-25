import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../bloc/cart_bloc.dart';
import '../models/shopping_models.dart';
import '../shopping_theme.dart';
import 'product_image.dart';
import 'small_widgets.dart';

/// Vertical product card: tall image on top (4:5, cover) with the "-25%"
/// badge and heart, then name, rating (hidden without ratings), price and a
/// full-width "Add to Cart" button. The grid gives every card the height from
/// [heightFor], so nothing jumps while images load.
class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    required this.product,
    required this.onTap,
    required this.onAddToCart,
    this.adding = false,
  });

  final Product       product;
  final VoidCallback  onTap;
  final VoidCallback  onAddToCart;
  final bool          adding;

  static const double _imageAspect = 1 / 1.1; // width / height (a bit taller than square)

  static double _pad(double s) => 11 * s;
  static double _buttonH(double s) => math.max(44, 44 * s);

  // Fixed slot heights (text slots follow the clamped text scale), so every
  // card in a row has its price and button on the same line.
  static double _titleH(double s, double ts) => 16 * s * ts * 1.25 * 2 + 1; // 2 lines
  static double _ratingH(double s, double ts) => 18 * s * ts;
  static double _priceH(double s, double ts) => 19.5 * s * ts * 1.3;

  /// Exact card height for a card [cardWidth] wide (no empty space).
  static double heightFor(BuildContext context, double cardWidth) {
    final s  = shopScale(context);
    final ts = MediaQuery.textScalerOf(context).scale(1);
    return cardWidth / _imageAspect
        + _pad(s) * 2
        + _titleH(s, ts) + 6 * s
        + _ratingH(s, ts) + 6 * s
        + _priceH(s, ts) + 8 * s
        + _buttonH(s)
        + 2   // 1px border top + bottom
        + 2;  // rounding slack
  }

  @override
  Widget build(BuildContext context) {
    final s  = shopScale(context);
    final ts = MediaQuery.textScalerOf(context).scale(1);
    final p = product;
    final radius = BorderRadius.circular(16 * s);
    return Material(
      color: Colors.white,
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: radius,
            boxShadow: ShopColors.softShadow(0.08),
            border: Border.all(color: ShopColors.line),
            color: Colors.white,
          ),
          child: LayoutBuilder(builder: (context, box) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Image + badge + heart
                Stack(children: [
                  ClipRRect(
                    borderRadius: BorderRadius.vertical(top: Radius.circular(16 * s)),
                    child: AspectRatio(
                      aspectRatio: _imageAspect,
                      child: ProductImage(
                        url: p.imageUrl,
                        fit: BoxFit.cover,
                        cacheWidth: box.maxWidth,
                        iconSize: 34 * s,
                      ),
                    ),
                  ),
                  if (p.hasDiscount)
                    Positioned(
                      left: 8 * s, top: 8 * s,
                      child: DiscountBadge(p.discountPercent, scale: s * 1.3),
                    ),
                  Positioned(
                    right: 4 * s, top: 4 * s,
                    child: WishlistHeart(product: p, size: 22 * s, background: true),
                  ),
                ]),
                // Info: fixed slots, small fixed gaps (no Spacer/Expanded)
                Padding(
                  padding: EdgeInsets.all(_pad(s)),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        height: _titleH(s, ts),
                        child: Text(
                          p.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          strutStyle: StrutStyle(
                              fontSize: 16 * s, height: 1.25, forceStrutHeight: true),
                          style: TextStyle(
                              color: ShopColors.ink, fontSize: 16 * s,
                              fontWeight: FontWeight.w600),
                        ),
                      ),
                      SizedBox(height: 6 * s),
                      // Same fields as before (ratingAvg / ratingCount). The
                      // slot stays even without ratings so rows line up.
                      SizedBox(
                        height: _ratingH(s, ts),
                        child: p.hasRating
                            ? Row(children: [
                                Icon(Icons.star_rounded, color: ShopColors.star, size: 16 * s),
                                SizedBox(width: 3 * s),
                                Flexible(
                                  child: Text.rich(
                                    TextSpan(children: [
                                      TextSpan(
                                        text: p.ratingAvg.toStringAsFixed(1),
                                        style: TextStyle(
                                            color: const Color(0xFFF59E0B),
                                            fontSize: 14 * s,
                                            fontWeight: FontWeight.w600),
                                      ),
                                      TextSpan(text: ' (${compactK(p.ratingCount)})'),
                                    ]),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(color: ShopColors.muted, fontSize: 13 * s),
                                  ),
                                ),
                              ])
                            : null,
                      ),
                      SizedBox(height: 6 * s),
                      SizedBox(
                        height: _priceH(s, ts),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: ShopPrice(price: p.price, oldPrice: p.oldPrice, size: 19.5 * s),
                        ),
                      ),
                      SizedBox(height: 8 * s),
                      ShopButton(
                        label: p.inStock ? 'Add to Cart' : 'Out of Stock',
                        icon: Icons.shopping_cart_outlined,
                        onTap: p.inStock ? onAddToCart : null,
                        loading: adding,
                        height: _buttonH(s),
                        radius: 12 * s,
                        fontSize: 15 * s,
                      ),
                    ],
                  ),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
}

/// Outlined heart, filled red when in the wishlist. Tap area ≥ 40×40.
/// [background] = soft white circle (for use on top of photos).
class WishlistHeart extends StatelessWidget {
  const WishlistHeart({super.key, required this.product, this.size = 20, this.background = false});
  final Product product;
  final double  size;
  final bool    background;

  @override
  Widget build(BuildContext context) {
    final store = WishlistStore.shared;
    final tap   = math.max(40.0, size + 18);
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final fav  = store.isFav(product);
        final icon = Icon(fav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
            color: fav ? ShopColors.red : ShopColors.ink, size: size);
        return IconButton(
          visualDensity: VisualDensity.compact,
          padding: EdgeInsets.zero,
          constraints: BoxConstraints.tightFor(width: tap, height: tap),
          tooltip: fav ? 'Remove from wishlist' : 'Add to wishlist',
          onPressed: () async {
            final err = await store.toggle(product);
            if (err != null && context.mounted) showShopSnack(context, err, error: true);
          },
          icon: background
              ? Container(
                  width: size + 14, height: size + 14,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.85),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: icon,
                )
              : icon,
        );
      },
    );
  }
}

/// Skeleton that fills the grid cell (same shape as the card).
class ProductCardSkeleton extends StatelessWidget {
  const ProductCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final s = shopScale(context);
    return ShopShimmer(
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(16 * s)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          AspectRatio(
            aspectRatio: 1 / 1.1,
            child: SkeletonBox(radius: 16 * s),
          ),
          Expanded(
            child: Padding(
              padding: EdgeInsets.all(10 * s),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SkeletonBox(height: 14 * s, width: double.infinity, radius: 4),
                SizedBox(height: 6 * s),
                SkeletonBox(height: 12 * s, width: 70 * s, radius: 4),
                const Spacer(),
                SkeletonBox(height: 20 * s, width: 90 * s, radius: 4),
                SizedBox(height: 8 * s),
                SkeletonBox(height: 44, width: double.infinity, radius: 12 * s),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}
