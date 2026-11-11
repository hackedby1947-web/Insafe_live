import 'package:flutter/material.dart';

import '../models/shopping_models.dart';
import '../shopping_theme.dart';
import 'price_text.dart';
import 'product_image.dart';

/// Grid card: image (+ discount badge / out-of-stock tag), 2-line name,
/// price + old price, rating and a small "+" add-to-cart button.
class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    required this.product,
    required this.onTap,
    required this.onAdd,
    this.seed = 0,
  });

  final Product      product;
  final VoidCallback onTap;
  /// Null when out of stock.
  final VoidCallback? onAdd;
  final int          seed;

  /// Grid childAspectRatio that fits this layout.
  static const double aspectRatio = 0.62;

  @override
  Widget build(BuildContext context) {
    final s = shopScale(context);
    final p = product;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end:   Alignment.bottomCenter,
            colors: [Color(0xB3261452), Color(0xCC150A2E)],
          ),
          border: Border.all(color: ShopColors.borderLo, width: 1.1),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image.
            AspectRatio(
              aspectRatio: 1,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ProductImage(
                    url: p.images.isEmpty ? '' : p.images.first,
                    seed: seed,
                    iconSize: 44 * s,
                  ),
                  if (p.hasDiscount)
                    Positioned(
                      left: 8 * s, top: 8 * s,
                      child: DiscountBadge(percent: p.discountPercent),
                    ),
                  if (!p.inStock)
                    Positioned.fill(
                      child: ColoredBox(
                        color: const Color(0x99000000),
                        child: Center(
                          child: Text('Out of stock',
                              style: TextStyle(
                                  color: Colors.white, fontSize: 13 * s, fontWeight: FontWeight.w700)),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: EdgeInsets.fromLTRB(10 * s, 8 * s, 8 * s, 8 * s),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white, fontSize: 13 * s, fontWeight: FontWeight.w600, height: 1.25,
                      ),
                    ),
                    const Spacer(),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              PriceText(product: p, fontSize: 15),
                              SizedBox(height: 3 * s),
                              RatingText(rating: p.rating, reviews: p.reviewCount, fontSize: 11),
                            ],
                          ),
                        ),
                        _AddButton(onTap: onAdd),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton({required this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final s = shopScale(context);
    final enabled = onTap != null;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 30 * s, height: 30 * s,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: enabled ? ShopColors.primaryGradient : null,
          color: enabled ? null : const Color(0x332A1260),
          boxShadow: enabled
              ? [BoxShadow(color: ShopColors.pink.withValues(alpha: 0.45), blurRadius: 10)]
              : null,
        ),
        child: Icon(Icons.add_rounded, size: 20 * s,
            color: enabled ? Colors.white : Colors.white.withValues(alpha: 0.3)),
      ),
    );
  }
}

/// Loading placeholder with the same shape as [ProductCard].
class ProductCardSkeleton extends StatelessWidget {
  const ProductCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final s = shopScale(context);
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: const Color(0x80150A2E),
        border: Border.all(color: ShopColors.borderLo),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AspectRatio(aspectRatio: 1, child: ShimmerBox()),
          Padding(
            padding: EdgeInsets.all(10 * s),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ShimmerBox(height: 12 * s, radius: 6),
                SizedBox(height: 6 * s),
                ShimmerBox(width: 80 * s, height: 12 * s, radius: 6),
                SizedBox(height: 14 * s),
                ShimmerBox(width: 60 * s, height: 16 * s, radius: 6),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
