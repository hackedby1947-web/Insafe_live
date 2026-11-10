import 'package:flutter/material.dart';

import 'profile_theme.dart';

/// "Upgrade Your Level" card: winged shield, title, subtitle, gold XP bar,
/// "View Level" pill. The whole card is tappable, as the old banner was.
///
/// [xpCurrent] / [xpTarget] draw the XP bar and "X / Y XP". The profile data
/// has only the level number today, so ProfileScreen passes null and the bar
/// is hidden — no made-up numbers.
class ProfileLevelCard extends StatelessWidget {
  const ProfileLevelCard({
    super.key,
    required this.level,
    required this.onViewLevel,
    this.xpCurrent,
    this.xpTarget,
  });

  final int          level;
  final VoidCallback onViewLevel;
  final int?         xpCurrent;
  final int?         xpTarget;

  @override
  Widget build(BuildContext context) {
    final s      = ProfileScale.of(context);
    final hasXp  = xpCurrent != null && xpTarget != null && xpTarget! > 0;
    final pct    = hasXp ? (xpCurrent! / xpTarget!).clamp(0.0, 1.0) : 0.0;
    final shield = 58 * s;

    return GlowCard(
      onTap:        onViewLevel,
      borderColors: const [Color(0xFFF0ABFC), ProfileColors.pink, ProfileColors.purple],
      fillColors:   const [Color(0xFF6D28D9), Color(0xFF9333EA), Color(0xFFBE185D)],
      glow:         ProfileColors.pink,
      padding:      EdgeInsets.fromLTRB(6, 7 * s, 9, 7 * s),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Faint upward arrows behind the button.
          Positioned(
            right:  90 * s,
            top:    0,
            bottom: 0,
            child: IgnorePointer(
              child: Icon(
                Icons.keyboard_double_arrow_up_rounded,
                size:  shield * 0.8,
                color: Colors.white.withValues(alpha: 0.10),
              ),
            ),
          ),
          Row(
            children: [
              WingedShield(level: level, size: shield),
              const SizedBox(width: 6),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize:       MainAxisSize.min,
                  children: [
                    FittedBox(
                      fit:       BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Upgrade Your Level',
                        maxLines: 1,
                        style: TextStyle(
                          color:      Colors.white,
                          fontSize:   14.5 * s,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    SizedBox(height: 2 * s),
                    // Wraps to a 2nd line instead of being cut with "…".
                    Text(
                      'Complete missions and get more rewards!',
                      style: TextStyle(
                        color:    const Color(0xFFF3E8FF),
                        fontSize: 11 * s,
                        height:   1.2,
                      ),
                    ),
                    if (hasXp) ...[
                      SizedBox(height: 5 * s),
                      _XpBar(pct: pct),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Column(
                mainAxisSize:       MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const _ViewLevelPill(),
                  if (hasXp) ...[
                    SizedBox(height: 5 * s),
                    Text(
                      '$xpCurrent / $xpTarget XP',
                      style: TextStyle(
                        color:      Colors.white,
                        fontSize:   10.5 * s,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _XpBar extends StatelessWidget {
  const _XpBar({required this.pct});

  final double pct;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 6,
      decoration: BoxDecoration(
        color:        const Color(0xFF1A0A30).withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(4),
      ),
      alignment: Alignment.centerLeft,
      child: FractionallySizedBox(
        widthFactor: pct,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            gradient: const LinearGradient(
              colors: [Color(0xFFFFE58A), ProfileColors.goldDeep],
            ),
          ),
        ),
      ),
    );
  }
}

class _ViewLevelPill extends StatelessWidget {
  const _ViewLevelPill();

  @override
  Widget build(BuildContext context) {
    final s = ProfileScale.of(context);
    return Container(
      padding: EdgeInsets.fromLTRB(10 * s, 5 * s, 4 * s, 5 * s),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          colors: [Color(0xFFC026D3), ProfileColors.pink],
        ),
        border: Border.all(color: Colors.white.withValues(alpha: 0.7)),
        boxShadow: [
          BoxShadow(
            color:      ProfileColors.pink.withValues(alpha: 0.45),
            blurRadius: 8,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'View Level',
            style: TextStyle(
              color:      Colors.white,
              fontSize:   12 * s,
              fontWeight: FontWeight.w800,
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: Colors.white, size: 16 * s),
        ],
      ),
    );
  }
}

/// Winged shield badge with the level number and a gold "Lv.X" ribbon.
/// Uses profile_level_shield.png (shield + wings, no text) when present.
class WingedShield extends StatelessWidget {
  const WingedShield({super.key, required this.level, required this.size});

  final int    level;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width:  size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          ProfileAsset(
            name:     ProfileAssets.levelShield,
            size:     size,
            fallback: SizedBox(
              width:  size,
              height: size,
              child: const RepaintBoundary(
                child: CustomPaint(painter: _WingedShieldPainter()),
              ),
            ),
          ),
          Positioned(
            top: size * 0.20,
            child: Text(
              '$level',
              style: TextStyle(
                color:      Colors.white,
                fontSize:   size * 0.36,
                fontWeight: FontWeight.w900,
                height:     1,
                shadows: const [
                  Shadow(color: Color(0xCC2E1065), blurRadius: 6),
                ],
              ),
            ),
          ),
          Positioned(
            bottom: size * 0.08,
            child: Container(
              padding: EdgeInsets.symmetric(
                  horizontal: size * 0.10, vertical: 1),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(5),
                gradient: const LinearGradient(
                  begin:  Alignment.topCenter,
                  end:    Alignment.bottomCenter,
                  colors: [Color(0xFFFFE58A), Color(0xFFE38B00)],
                ),
                border: Border.all(color: const Color(0xFF8A4B00)),
              ),
              child: Text(
                'Lv.$level',
                style: TextStyle(
                  color:      const Color(0xFF4A1A00),
                  fontSize:   size * 0.16,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WingedShieldPainter extends CustomPainter {
  const _WingedShieldPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final gold = Paint()
      ..shader = const LinearGradient(
        begin:  Alignment.topCenter,
        end:    Alignment.bottomCenter,
        colors: [Color(0xFFFFF0A8), Color(0xFFF2A615), Color(0xFFB86E00)],
      ).createShader(Offset.zero & size);

    // Wings: three feathers each side.
    for (final side in [-1.0, 1.0]) {
      for (var i = 0; i < 3; i++) {
        final y  = h * (0.22 + i * 0.13);
        final cx = w * 0.5;
        final inner = cx + side * w * 0.20;
        final outer = cx + side * w * (0.50 - i * 0.05);
        final p = Path()
          ..moveTo(inner, y + h * 0.10)
          ..lineTo(outer, y - h * 0.04)
          ..lineTo(outer - side * w * 0.06, y + h * 0.10)
          ..close();
        canvas.drawPath(p, gold);
      }
    }

    Path shield(double inset) {
      final l = w * 0.22 + inset;
      final r = w * 0.78 - inset;
      final t = h * 0.08 + inset;
      final b = h * 0.92 - inset;
      return Path()
        ..moveTo(w * 0.5, t)
        ..lineTo(r, t + h * 0.10)
        ..lineTo(r, h * 0.55)
        ..quadraticBezierTo(r, h * 0.80, w * 0.5, b)
        ..quadraticBezierTo(l, h * 0.80, l, h * 0.55)
        ..lineTo(l, t + h * 0.10)
        ..close();
    }

    canvas.drawPath(shield(0), gold);
    canvas.drawPath(
      shield(w * 0.05),
      Paint()
        ..shader = const LinearGradient(
          begin:  Alignment.topCenter,
          end:    Alignment.bottomCenter,
          colors: [Color(0xFF9F5BFF), Color(0xFF4C1D95)],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
