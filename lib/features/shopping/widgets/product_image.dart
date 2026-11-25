import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../shopping_theme.dart';

/// Product photo from the backend: fixed box, contain, placeholder while
/// loading and on error (no layout jump).
class ProductImage extends StatelessWidget {
  const ProductImage({
    super.key,
    required this.url,
    this.fit = BoxFit.contain,
    this.cacheWidth,
    this.iconSize = 34,
  });

  final String? url;
  final BoxFit  fit;
  /// Decode width in logical px (multiplied by the device pixel ratio).
  final double? cacheWidth;
  final double  iconSize;

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      color: const Color(0xFFF4F1FB),
      alignment: Alignment.center,
      child: Icon(Icons.image_outlined,
          color: ShopColors.muted.withValues(alpha: 0.45), size: iconSize),
    );
    final u = url;
    if (u == null || u.isEmpty) return placeholder;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return CachedNetworkImage(
      imageUrl: u,
      fit: fit,
      memCacheWidth: cacheWidth == null ? null : (cacheWidth! * dpr).round(),
      fadeInDuration: const Duration(milliseconds: 150),
      placeholder: (_, __) => placeholder,
      errorWidget: (_, __, ___) => placeholder,
    );
  }
}
