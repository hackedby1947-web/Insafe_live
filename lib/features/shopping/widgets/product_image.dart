import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';


/// Product image from a URL (cached). Empty / failing URL → a widget
/// placeholder: purple gradient with a shopping bag icon.
class ProductImage extends StatelessWidget {
  const ProductImage({super.key, required this.url, this.seed = 0, this.iconSize = 40});

  final String url;
  /// Varies the placeholder gradient between products.
  final int    seed;
  final double iconSize;

  static const _gradients = <List<Color>>[
    [Color(0xFF5B21B6), Color(0xFFC026D3)],
    [Color(0xFF312E81), Color(0xFF7C3AED)],
    [Color(0xFF831843), Color(0xFF7C3AED)],
    [Color(0xFF1E3A8A), Color(0xFF9333EA)],
  ];

  @override
  Widget build(BuildContext context) {
    final placeholder = _Placeholder(
      colors: _gradients[seed.abs() % _gradients.length],
      iconSize: iconSize,
    );
    if (url.trim().isEmpty) return placeholder;
    return CachedNetworkImage(
      imageUrl:    url,
      fit:         BoxFit.cover,
      placeholder: (_, __) => const ShimmerBox(),
      errorWidget: (_, __, ___) => placeholder,
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({required this.colors, required this.iconSize});

  final List<Color> colors;
  final double      iconSize;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end:   Alignment.bottomRight,
          colors: colors,
        ),
      ),
      child: Center(
        child: Icon(
          Icons.shopping_bag_rounded,
          size:  iconSize,
          color: Colors.white.withValues(alpha: 0.85),
          shadows: const [Shadow(color: Color(0x88000000), blurRadius: 12)],
        ),
      ),
    );
  }
}

/// Shimmer block for loading placeholders.
class ShimmerBox extends StatelessWidget {
  const ShimmerBox({super.key, this.width, this.height, this.radius = 0});

  final double? width;
  final double? height;
  final double  radius;

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor:      const Color(0xFF241347),
      highlightColor: const Color(0xFF3B2470),
      child: Container(
        width:  width,
        height: height,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
    );
  }
}
