import 'package:flutter/material.dart';

import '../../profile/widgets/redesign/profile_theme.dart' show CrownIcon;
import 'lb_theme.dart';

/// Back arrow · [laurel] crown + gold "Leaderboard" + subtitle [laurel] · "?"
/// About 70 dp tall at 360 dp width.
class LeaderboardHeader extends StatelessWidget {
  const LeaderboardHeader({
    super.key,
    required this.subtitle,
    required this.onBack,
    required this.onHelp,
  });

  final String       subtitle;
  final VoidCallback onBack;
  final VoidCallback onHelp;

  @override
  Widget build(BuildContext context) {
    final s = LbScale.of(context);
    return SizedBox(
      height: 70 * s,
      child: Row(
        children: [
          SizedBox(
            width: 44 * s,
            child: IconButton(
              padding: EdgeInsets.zero,
              onPressed: onBack,
              icon: Icon(Icons.arrow_back_rounded,
                  color: Colors.white, size: 26 * s),
            ),
          ),
          Expanded(child: _Title(subtitle: subtitle)),
          SizedBox(
            width: 44 * s,
            child: Center(
              child: GestureDetector(
                onTap: onHelp,
                child: Container(
                  width:  30 * s,
                  height: 30 * s,
                  decoration: BoxDecoration(
                    shape:  BoxShape.circle,
                    border: Border.all(color: Colors.white70, width: 1.5),
                  ),
                  child: Icon(Icons.question_mark_rounded,
                      color: Colors.white, size: 17 * s),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title({required this.subtitle});

  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final s = LbScale.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _LaurelBranch(height: 66 * s, mirrored: false),
        SizedBox(width: 2 * s),
        Flexible(
          child: Column(
            mainAxisSize:      MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              LbAsset(
                name:     LbAssets.crownGold,
                width:    28 * s,
                height:   20 * s,
                fallback: CrownIcon(size: 26 * s),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Stack(
                  children: [
                    Text(
                      'Leaderboard',
                      style: TextStyle(
                        fontSize:   30 * s,
                        fontWeight: FontWeight.w900,
                        height:     1.05,
                        foreground: Paint()
                          ..color = LbColors.goldDeep.withValues(alpha: 0.45)
                          ..maskFilter =
                              const MaskFilter.blur(BlurStyle.normal, 7),
                      ),
                    ),
                    GoldText(
                      'Leaderboard',
                      style: TextStyle(
                        fontSize:   30 * s,
                        fontWeight: FontWeight.w900,
                        height:     1.05,
                      ),
                    ),
                  ],
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: Text(
                    subtitle,
                    key: ValueKey(subtitle),
                    style: TextStyle(
                      color:      LbColors.goldLight,
                      fontSize:   14 * s,
                      fontWeight: FontWeight.w700,
                      height:     1.2,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(width: 2 * s),
        _LaurelBranch(height: 66 * s, mirrored: true),
      ],
    );
  }
}

/// Tall gold laurel branch (asset, or a curved branch drawn in code).
class _LaurelBranch extends StatelessWidget {
  const _LaurelBranch({required this.height, required this.mirrored});

  final double height;
  final bool   mirrored;

  @override
  Widget build(BuildContext context) {
    final w = height * 0.55;
    final img = LbAsset(
      name:   LbAssets.laurel,
      width:  w,
      height: height,
      fallback: SizedBox(
        width:  w,
        height: height,
        child: const RepaintBoundary(
          child: CustomPaint(painter: LaurelBranchPainter()),
        ),
      ),
    );
    return mirrored ? Transform.flip(flipX: true, child: img) : img;
  }
}

/// Left-side laurel branch: a stem that rises from the bottom-right and
/// curves up/inward, with leaves alternating on both sides.
class LaurelBranchPainter extends CustomPainter {
  const LaurelBranchPainter({
    this.colors = const [Color(0xFFFFF1A8), Color(0xFFF5B321), Color(0xFFB8740A)],
  });

  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final shader = LinearGradient(
      begin:  Alignment.topCenter,
      end:    Alignment.bottomCenter,
      colors: colors,
    ).createShader(Offset.zero & size);

    // Stem: from bottom-right, bulging left, ending top-right.
    final p0 = Offset(w * 0.80, h * 0.98);
    final c  = Offset(w * -0.05, h * 0.55);
    final p1 = Offset(w * 0.78, h * 0.04);
    Offset at(double t) {
      final u = 1 - t;
      return Offset(
        u * u * p0.dx + 2 * u * t * c.dx + t * t * p1.dx,
        u * u * p0.dy + 2 * u * t * c.dy + t * t * p1.dy,
      );
    }

    canvas.drawPath(
      Path()
        ..moveTo(p0.dx, p0.dy)
        ..quadraticBezierTo(c.dx, c.dy, p1.dx, p1.dy),
      Paint()
        ..shader      = shader
        ..style       = PaintingStyle.stroke
        ..strokeWidth = w * 0.07
        ..strokeCap   = StrokeCap.round,
    );

    final leaf = Paint()..shader = shader;
    final edge = Paint()
      ..style       = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color       = const Color(0x66704000);
    const n = 7;
    for (var i = 0; i < n; i++) {
      final t   = 0.10 + i * (0.82 / (n - 1));
      final pt  = at(t);
      final nxt = at((t + 0.02).clamp(0.0, 1.0));
      final ang = (nxt - pt).direction; // stem direction
      final len = h * (0.17 - i * 0.012);
      for (final side in [-1.0, 1.0]) {
        canvas.save();
        canvas.translate(pt.dx, pt.dy);
        canvas.rotate(ang + side * 0.75);
        final r = Rect.fromLTWH(0, -len * 0.19, len, len * 0.38);
        canvas.drawOval(r, leaf);
        canvas.drawOval(r, edge);
        canvas.restore();
      }
    }
    // Top leaf.
    canvas.save();
    canvas.translate(p1.dx, p1.dy);
    canvas.rotate((p1 - at(0.95)).direction);
    final top = Rect.fromLTWH(-1, -h * 0.03, h * 0.12, h * 0.06);
    canvas.drawOval(top, leaf);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant LaurelBranchPainter oldDelegate) =>
      oldDelegate.colors != colors;
}
