import 'package:flutter/material.dart';

import '../models/shopping_models.dart';
import '../shopping_theme.dart';

/// "৳1,890  ৳2,490" — final price (bold) + crossed-out old price.
class PriceText extends StatelessWidget {
  const PriceText({super.key, required this.product, this.fontSize = 16});

  final Product product;
  final double  fontSize;

  @override
  Widget build(BuildContext context) {
    final s = shopScale(context);
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.end,
      spacing: 6 * s,
      children: [
        Text(
          formatTaka(product.finalPrice),
          style: TextStyle(
            color:      ShopColors.gold,
            fontSize:   fontSize * s,
            fontWeight: FontWeight.w800,
          ),
        ),
        if (product.hasDiscount)
          Padding(
            padding: EdgeInsets.only(bottom: 1.5 * s),
            child: Text(
              formatTaka(product.price),
              style: TextStyle(
                color:      ShopColors.muted,
                fontSize:   fontSize * 0.72 * s,
                decoration: TextDecoration.lineThrough,
                decorationColor: ShopColors.muted,
              ),
            ),
          ),
      ],
    );
  }
}

/// Small pink→purple "-24%" badge.
class DiscountBadge extends StatelessWidget {
  const DiscountBadge({super.key, required this.percent});

  final int percent;

  @override
  Widget build(BuildContext context) {
    final s = shopScale(context);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 7 * s, vertical: 3 * s),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        gradient: const LinearGradient(colors: [ShopColors.pink, ShopColors.violet]),
      ),
      child: Text(
        '-$percent%',
        style: TextStyle(color: Colors.white, fontSize: 11 * s, fontWeight: FontWeight.w800),
      ),
    );
  }
}

/// ★ 4.6 (128)
class RatingText extends StatelessWidget {
  const RatingText({super.key, required this.rating, this.reviews, this.fontSize = 12});

  final double rating;
  final int?   reviews;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final s = shopScale(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.star_rounded, color: ShopColors.gold, size: (fontSize + 3) * s),
        SizedBox(width: 2 * s),
        Text(
          rating.toStringAsFixed(1),
          style: TextStyle(color: Colors.white, fontSize: fontSize * s, fontWeight: FontWeight.w700),
        ),
        if (reviews != null) ...[
          SizedBox(width: 4 * s),
          Text('($reviews)', style: TextStyle(color: ShopColors.muted, fontSize: fontSize * s)),
        ],
      ],
    );
  }
}
