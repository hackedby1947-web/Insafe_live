import 'package:flutter/material.dart';

import '../../../core/widgets/diamond_icon.dart';
import 'level_styles.dart';

/// One level benefit (data for [BenefitCard]).
class LevelBenefit {
  const LevelBenefit({
    required this.label,
    required this.colors,
    required this.border,
    required this.iconColor,
    this.icon,
    this.asset,
    this.useDiamond = false,
  });

  final String       label;
  /// Fallback icon (used until / unless [asset] exists).
  final IconData?    icon;
  /// Optional glossy 3D icon in assets/images/ (hidden → [icon]).
  final String?      asset;
  /// Uses assets/images/diamond.png (shared DiamondIcon).
  final bool         useDiamond;
  final List<Color>  colors;
  final Color        border;
  final Color        iconColor;
}

const kLevelBenefits = <LevelBenefit>[
  LevelBenefit(
    label: 'More\nExposure', icon: Icons.visibility_rounded,
    asset: 'assets/images/benefit_exposure.png',
    colors: [Color(0xE07A1A52), Color(0xE0451038), Color(0xE02A0B2E)],
    border: Color(0xFFE5488A), iconColor: Color(0xFFFF5DA2),
  ),
  LevelBenefit(
    label: 'Special\nBadge', icon: Icons.workspace_premium_rounded,
    asset: 'assets/images/benefit_badge.png',
    colors: [Color(0xE0472094), Color(0xE02C1266), Color(0xE01A0B45)],
    border: Color(0xFF8B5CF6), iconColor: Color(0xFFC4A1FF),
  ),
  LevelBenefit(
    label: 'Higher Gifts', icon: Icons.card_giftcard_rounded,
    asset: 'assets/images/benefit_gift.png',
    colors: [Color(0xE06B4214), Color(0xE0472A0E), Color(0xE02A170A)],
    border: Color(0xFFC08A35), iconColor: Color(0xFFFFC93C),
  ),
  LevelBenefit(
    label: 'Exclusive\nFeatures', useDiamond: true,
    colors: [Color(0xE0173A8C), Color(0xE0102660), Color(0xE00A163D)],
    border: Color(0xFF3B82F6), iconColor: Color(0xFF60A5FA),
  ),
];

/// Glossy tile: icon on top, 2-line label below. Fills the given height.
class BenefitCard extends StatelessWidget {
  const BenefitCard({super.key, required this.benefit});

  final LevelBenefit benefit;

  @override
  Widget build(BuildContext context) {
    final s     = LvScale.of(context);
    final b     = benefit;
    final iconS = 30 * s;

    final Widget fallbackIcon = b.useDiamond
        ? DiamondIcon(size: iconS * 0.85)
        : Icon(b.icon, color: b.iconColor, size: iconS, shadows: [
            Shadow(color: b.iconColor.withValues(alpha: 0.7), blurRadius: 10),
          ]);

    return LvGlass(
      radius:       16,
      borderColors: [b.border, b.border.withValues(alpha: 0.35)],
      fill:         b.colors,
      glow:         b.border,
      glowAlpha:    0.28,
      glowBlur:     8,
      padding:      EdgeInsets.symmetric(horizontal: 3 * s, vertical: 6 * s),
      child: Stack(
        children: [
          // Gloss on the top half.
          Positioned(
            left: 0, right: 0, top: 0,
            height: 18 * s,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end:   Alignment.bottomCenter,
                  colors: [Colors.white.withValues(alpha: 0.10), Colors.transparent],
                ),
              ),
            ),
          ),
          Column(
            children: [
              SizedBox(
                height: iconS,
                child: Center(
                  child: b.asset == null
                      ? fallbackIcon
                      : Image.asset(
                          b.asset!,
                          width:  iconS,
                          height: iconS,
                          fit:    BoxFit.contain,
                          gaplessPlayback: true,
                          errorBuilder: (_, __, ___) => fallbackIcon,
                        ),
                ),
              ),
              SizedBox(height: 3 * s),
              Expanded(
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      b.label,
                      textAlign: TextAlign.center,
                      maxLines:  2,
                      style: TextStyle(
                        color:      Colors.white,
                        fontSize:   11 * s,
                        fontWeight: FontWeight.w600,
                        height:     1.2,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
