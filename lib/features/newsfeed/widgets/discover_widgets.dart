import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

/// Shared look for the Discover screen (header, segmented tabs, composer,
/// post cards). UI only — no logic lives here.
class DvColors {
  static const bgTop      = Color(0xFF0E0628);
  static const bgMid      = Color(0xFF160A3A);
  static const bgBottom   = Color(0xFF0A0520);
  static const card       = Color(0xFF1A0B3D);
  static const purple     = Color(0xFF8B3DFF);
  static const violet     = Color(0xFFB24BFF);
  static const deep       = Color(0xFF6A1BFF);
  static const soft       = Color(0xFFB8A6E6); // soft purple text
  static const hint       = Color(0xFFB4A9D6);
  static const online     = Color(0xFF22D35B);

  static const pill = LinearGradient(
    begin: Alignment.topLeft,
    end:   Alignment.bottomRight,
    colors: [violet, deep],
  );

  static const border = LinearGradient(
    begin: Alignment.topLeft,
    end:   Alignment.bottomRight,
    colors: [Color(0xCCA764FF), Color(0x40573099), Color(0xB37B3DFF)],
  );

  static const ring = SweepGradient(colors: [
    Color(0xFFB24BFF), Color(0xFFFF4FD8), Color(0xFF6A1BFF), Color(0xFFB24BFF),
  ]);
}

/// Dark navy → deep purple page background with a soft glow top-right.
class DiscoverBackground extends StatelessWidget {
  const DiscoverBackground({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin:  Alignment.topCenter,
          end:    Alignment.bottomCenter,
          colors: [DvColors.bgTop, DvColors.bgMid, DvColors.bgBottom],
          stops:  [0.0, 0.45, 1.0],
        ),
      ),
      child: Stack(children: [
        Positioned(
          top: -120, right: -100,
          child: IgnorePointer(
            child: Container(
              width: 320, height: 320,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [
                  DvColors.purple.withValues(alpha: 0.28),
                  DvColors.purple.withValues(alpha: 0.0),
                ]),
              ),
            ),
          ),
        ),
        Positioned.fill(child: child),
      ]),
    );
  }
}

/// A rounded box with a translucent fill and a thin gradient border that
/// does not bleed through the (semi-transparent) fill.
class GradientBorderBox extends StatelessWidget {
  const GradientBorderBox({
    super.key,
    required this.child,
    this.radius      = 20,
    this.fill        = const Color(0xD91A0B3D), // #1A0B3D @ 85 %
    this.strokeWidth = 1.1,
    this.gradient    = DvColors.border,
    this.glow        = true,
  });

  final Widget   child;
  final double   radius;
  final Color    fill;
  final double   strokeWidth;
  final Gradient gradient;
  final bool     glow;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    return CustomPaint(
      foregroundPainter: _GradientBorderPainter(radius, strokeWidth, gradient),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color:        fill,
          borderRadius: r,
          boxShadow: glow
              ? [
                  BoxShadow(
                    color:      DvColors.purple.withValues(alpha: 0.16),
                    blurRadius: 18,
                    offset:     const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: ClipRRect(borderRadius: r, child: child),
      ),
    );
  }
}

class _GradientBorderPainter extends CustomPainter {
  _GradientBorderPainter(this.radius, this.width, this.gradient);
  final double   radius;
  final double   width;
  final Gradient gradient;

  @override
  void paint(Canvas canvas, Size size) {
    final rect  = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
        rect.deflate(width / 2), Radius.circular(radius - width / 2));
    canvas.drawRRect(
      rrect,
      Paint()
        ..style       = PaintingStyle.stroke
        ..strokeWidth = width
        ..shader      = gradient.createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_GradientBorderPainter old) =>
      old.radius != radius || old.width != width || old.gradient != gradient;
}

/// Round dark-glass button with a thin purple border and optional red badge.
class GlassCircleButton extends StatelessWidget {
  const GlassCircleButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.size      = 40,
    this.iconSize  = 22,
    this.badge     = 0,
    this.tooltip,
  });

  final IconData     icon;
  final VoidCallback onTap;
  final double       size;
  final double       iconSize;
  final int          badge;
  final String?      tooltip;

  @override
  Widget build(BuildContext context) {
    final btn = GestureDetector(
      onTap:    onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: size, height: size,
        child: Stack(clipBehavior: Clip.none, children: [
          Container(
            width: size, height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF1A0B3D).withValues(alpha: 0.75),
              border: Border.all(
                  color: DvColors.purple.withValues(alpha: 0.55), width: 1),
              boxShadow: [
                BoxShadow(
                    color:      DvColors.purple.withValues(alpha: 0.22),
                    blurRadius: 12),
              ],
            ),
            alignment: Alignment.center,
            child: Icon(icon, color: Colors.white, size: iconSize),
          ),
          if (badge > 0)
            Positioned(
              top: -4, right: -4,
              child: Container(
                constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                padding: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  color:        const Color(0xFFFF2D55),
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: DvColors.bgTop, width: 1.5),
                ),
                alignment: Alignment.center,
                child: Text(
                  badge > 99 ? '99+' : '$badge',
                  style: const TextStyle(
                      color: Colors.white, fontSize: 10,
                      fontWeight: FontWeight.w700, height: 1.1),
                ),
              ),
            ),
        ]),
      ),
    );
    return tooltip == null ? btn : Tooltip(message: tooltip!, child: btn);
  }
}

/// Circular photo inside a purple gradient ring (used when no backend frame).
class RingAvatar extends StatelessWidget {
  const RingAvatar({
    super.key,
    required this.url,
    required this.name,
    this.size = 44,
  });

  final String? url;
  final String  name;
  final double  size;

  @override
  Widget build(BuildContext context) {
    final hasUrl  = url != null && url!.isNotEmpty;
    final trimmed = name.trim();
    final initial = trimmed.isEmpty
        ? '?'
        : trimmed.characters.first.toUpperCase();
    final px = (size * MediaQuery.devicePixelRatioOf(context)).round();

    return Container(
      width: size, height: size,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        shape:    BoxShape.circle,
        gradient: DvColors.ring,
        boxShadow: [
          BoxShadow(
              color: DvColors.purple.withValues(alpha: 0.35), blurRadius: 10),
        ],
      ),
      child: Container(
        decoration: const BoxDecoration(
            shape: BoxShape.circle, color: Color(0xFF2D1B4E)),
        padding: const EdgeInsets.all(1.5),
        child: ClipOval(
          child: hasUrl
              ? CachedNetworkImage(
                  imageUrl:       url!,
                  fit:            BoxFit.cover,
                  memCacheWidth:  px,
                  placeholder:    (_, __) =>
                      const ColoredBox(color: Color(0xFF2D1B4E)),
                  errorWidget:    (_, __, ___) => _Initial(initial, size),
                )
              : _Initial(initial, size),
        ),
      ),
    );
  }
}

class _Initial extends StatelessWidget {
  const _Initial(this.text, this.size);
  final String text;
  final double size;

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: const Color(0xFF2D1B4E),
        child: Center(
          child: Text(text,
              style: TextStyle(
                  color: Colors.white,
                  fontSize: size * 0.36,
                  fontWeight: FontWeight.w600)),
        ),
      );
}

/// 1234 → 1.2K, 1500000 → 1.5M.
String compactCount(int n) {
  String f(double v) => (v >= 10 ? v.toStringAsFixed(0) : v.toStringAsFixed(1))
      .replaceAll(RegExp(r'\.0$'), '');
  if (n < 1000)       return '$n';
  if (n < 1000000)    return '${f(n / 1000)}K';
  if (n < 1000000000) return '${f(n / 1000000)}M';
  return '${f(n / 1000000000)}B';
}
