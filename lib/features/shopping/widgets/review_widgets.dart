import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/shopping_models.dart';
import '../screens/review_image_viewer.dart';
import '../shopping_theme.dart';
import 'product_image.dart';
import 'small_widgets.dart';

final _reviewDate = DateFormat('d MMM yyyy');

/// Read-only stars (supports halves for averages).
class StarRow extends StatelessWidget {
  const StarRow({super.key, required this.rating, this.size = 16});
  final double rating;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      for (var i = 1; i <= 5; i++)
        Icon(
          rating >= i
              ? Icons.star_rounded
              : rating >= i - 0.5
                  ? Icons.star_half_rounded
                  : Icons.star_outline_rounded,
          color: ShopColors.star,
          size: size,
        ),
    ]);
  }
}

/// Big average + count on the left, 5→1 bars on the right.
class RatingSummaryView extends StatelessWidget {
  const RatingSummaryView({super.key, required this.summary});
  final RatingSummary summary;

  @override
  Widget build(BuildContext context) {
    final s = summary;
    return Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
      SizedBox(
        width: 96,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(s.average.toStringAsFixed(1),
              style: const TextStyle(color: ShopColors.ink, fontSize: 34, fontWeight: FontWeight.w900, height: 1.1)),
          const SizedBox(height: 4),
          StarRow(rating: s.average, size: 15),
          const SizedBox(height: 4),
          Text('${s.count} review${s.count == 1 ? '' : 's'}',
              maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: ShopColors.muted, fontSize: 12)),
        ]),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(children: [
          for (var star = 5; star >= 1; star--)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2.5),
              child: Row(children: [
                SizedBox(width: 12,
                    child: Text('$star', style: const TextStyle(color: ShopColors.text, fontSize: 12, fontWeight: FontWeight.w700))),
                const Icon(Icons.star_rounded, color: ShopColors.star, size: 13),
                const SizedBox(width: 6),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: s.count == 0 ? 0 : (s.stars[star] ?? 0) / s.count,
                      minHeight: 7,
                      backgroundColor: ShopColors.lilac,
                      valueColor: const AlwaysStoppedAnimation(ShopColors.star),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                SizedBox(
                  width: 34,
                  child: Text(compactK(s.stars[star] ?? 0),
                      textAlign: TextAlign.right,
                      style: const TextStyle(color: ShopColors.muted, fontSize: 11.5)),
                ),
              ]),
            ),
        ]),
      ),
    ]);
  }
}

/// One review: avatar, name, stars, date, comment, photo thumbnails.
class ReviewTile extends StatelessWidget {
  const ReviewTile({super.key, required this.review});
  final ShopReview review;

  @override
  Widget build(BuildContext context) {
    final r = review;
    final name = r.userName.trim().isEmpty ? 'Customer' : r.userName.trim();
    final initial = name.characters.first.toUpperCase();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        CircleAvatar(
          radius: 17,
          backgroundColor: ShopColors.lilac,
          backgroundImage: r.userAvatar != null ? CachedNetworkImageProvider(r.userAvatar!) : null,
          child: r.userAvatar == null
              ? Text(initial, style: const TextStyle(color: ShopColors.violet, fontWeight: FontWeight.w800))
              : null,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name,
                maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: ShopColors.ink, fontSize: 14, fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            Row(children: [
              StarRow(rating: r.rating.toDouble(), size: 14),
              const SizedBox(width: 8),
              Flexible(
                child: Text(_reviewDate.format(r.createdAt),
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: ShopColors.muted, fontSize: 12)),
              ),
            ]),
          ]),
        ),
      ]),
      if (r.comment != null) ...[
        const SizedBox(height: 8),
        Text(r.comment!, style: const TextStyle(color: ShopColors.text, fontSize: 14, height: 1.45)),
      ],
      if (r.images.isNotEmpty) ...[
        const SizedBox(height: 8),
        SizedBox(
          height: 64,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: r.images.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, i) => GestureDetector(
              onTap: () => openReviewImages(context, r.images.map((e) => e.url).toList(), i),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 64, height: 64,
                  child: ProductImage(url: r.images[i].url, fit: BoxFit.cover, cacheWidth: 64, iconSize: 18),
                ),
              ),
            ),
          ),
        ),
      ],
    ]);
  }
}

class ReviewTileSkeleton extends StatelessWidget {
  const ReviewTileSkeleton({super.key});

  @override
  Widget build(BuildContext context) => const ShopShimmer(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 8),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              SkeletonBox(width: 34, height: 34, radius: 17),
              SizedBox(width: 10),
              SkeletonBox(width: 120, height: 12, radius: 4),
            ]),
            SizedBox(height: 10),
            SkeletonBox(height: 12, radius: 4),
            SizedBox(height: 6),
            SkeletonBox(width: 200, height: 12, radius: 4),
          ]),
        ),
      );
}
