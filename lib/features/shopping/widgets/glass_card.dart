import 'package:flutter/material.dart';

import '../shopping_theme.dart';

/// Dark glass card with a thin purple border and soft glow (no blur).
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.radius  = 20,
    this.glow    = false,
    this.borderColor,
  });

  final Widget     child;
  final EdgeInsets padding;
  final double     radius;
  final bool       glow;
  final Color?     borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end:   Alignment.bottomRight,
          colors: [Color(0xB3261452), Color(0xB3150A2E)],
        ),
        border: Border.all(color: borderColor ?? ShopColors.borderLo, width: 1.1),
        boxShadow: glow
            ? [BoxShadow(color: ShopColors.purple.withValues(alpha: 0.3), blurRadius: 16)]
            : null,
      ),
      child: child,
    );
  }
}

/// Screen background: dark purple gradient with soft glows (static).
class ShoppingBackground extends StatelessWidget {
  const ShoppingBackground({super.key});

  @override
  Widget build(BuildContext context) =>
      const RepaintBoundary(child: CustomPaint(painter: _BgPainter(), size: Size.infinite));
}

class _BgPainter extends CustomPainter {
  const _BgPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end:   Alignment.bottomCenter,
          colors: [ShopColors.bgTop, ShopColors.bgBottom],
        ).createShader(rect),
    );
    void glow(Offset c, double r, Color color) => canvas.drawCircle(
          c, r,
          Paint()
            ..shader = RadialGradient(colors: [color, color.withValues(alpha: 0)])
                .createShader(Rect.fromCircle(center: c, radius: r)),
        );
    final w = size.width, h = size.height;
    glow(Offset(w, 0), w * 0.7, const Color(0x447B2FF7));
    glow(Offset(0, h * 0.55), w * 0.6, const Color(0x22C026D3));
    glow(Offset(w * 0.6, h), w * 0.8, const Color(0x337B2FF7));
  }

  @override
  bool shouldRepaint(_BgPainter oldDelegate) => false;
}
