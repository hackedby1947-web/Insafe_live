import 'package:flutter/material.dart';

import '../../../core/widgets/diamond_icon.dart';
import '../models/level_models.dart';

/// Colors, scale and small shared pieces for the My Level screen only
/// (kept out of the global theme on purpose).
class LvColors {
  LvColors._();

  static const bg         = Color(0xFF0E0622);
  static const card       = Color(0xFF1B0D3E);
  static const cardDeep   = Color(0xFF120830);
  static const border     = Color(0xFF6D4BC4);
  static const purple     = Color(0xFF8B5CF6);
  static const violet     = Color(0xFF7C3AED);
  static const lilac      = Color(0xFFC4B5FD);
  static const muted      = Color(0xFFB9A8E6);
  static const gold       = Color(0xFFFFC93C);
  static const goldDeep   = Color(0xFFFF9F1C);
  static const green      = Color(0xFF22C55E);
  static const greenLight = Color(0xFF4ADE80);
  static const blue       = Color(0xFF3B82F6);
  static const grey       = Color(0xFF9CA3AF);

  static const goldGradient = LinearGradient(
    begin: Alignment.topCenter,
    end:   Alignment.bottomCenter,
    colors: [Color(0xFFFFE27A), Color(0xFFF7A928)],
  );
}

/// Width-based scale: `(width / 360).clamp(0.9, 1.2)`.
class LvScale extends InheritedWidget {
  const LvScale({super.key, required this.scale, required super.child});

  final double scale;

  static double of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LvScale>()?.scale ?? 1.0;

  static double forWidth(double w) => (w / 360).clamp(0.9, 1.2);

  @override
  bool updateShouldNotify(LvScale old) => old.scale != scale;
}

/// Glass card: translucent gradient fill, gradient border, outer glow.
class LvGlass extends StatelessWidget {
  const LvGlass({
    super.key,
    required this.child,
    this.radius       = 20,
    this.padding      = EdgeInsets.zero,
    this.borderColors = const [Color(0xFF8B6CF0), Color(0xFF3B2470)],
    this.fill         = const [Color(0xCC24124F), Color(0xD9140A30)],
    this.glow         = LvColors.purple,
    this.glowAlpha    = 0.25,
    this.glowBlur     = 14,
    this.borderWidth  = 1.2,
  });

  final Widget      child;
  final double      radius;
  final EdgeInsets  padding;
  final List<Color> borderColors;
  final List<Color> fill;
  final Color       glow;
  final double      glowAlpha;
  final double      glowBlur;
  final double      borderWidth;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin:  Alignment.topLeft,
          end:    Alignment.bottomRight,
          colors: borderColors,
        ),
        boxShadow: glowAlpha <= 0
            ? null
            : [BoxShadow(color: glow.withValues(alpha: glowAlpha), blurRadius: glowBlur)],
      ),
      child: Padding(
        padding: EdgeInsets.all(borderWidth),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius - borderWidth),
            gradient: LinearGradient(
              begin:  Alignment.topLeft,
              end:    Alignment.bottomRight,
              colors: fill,
            ),
          ),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Rounded pill with optional leading widget.
class LvPill extends StatelessWidget {
  const LvPill({
    super.key,
    required this.label,
    required this.color,
    this.leading,
    this.fontSize = 12,
    this.filled   = true,
    this.padding,
  });

  final String  label;
  final Color   color;
  final Widget? leading;
  final double  fontSize;
  final bool    filled;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) {
    final s = LvScale.of(context);
    return Container(
      padding: padding ??
          EdgeInsets.symmetric(horizontal: 10 * s, vertical: 4 * s),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        color: filled ? color.withValues(alpha: 0.22) : Colors.black.withValues(alpha: 0.2),
        border: Border.all(color: color.withValues(alpha: 0.85), width: 1.1),
        boxShadow: filled
            ? [BoxShadow(color: color.withValues(alpha: 0.35), blurRadius: 8)]
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leading != null) ...[leading!, SizedBox(width: 5 * s)],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color:      Colors.white,
                fontSize:   fontSize * s,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tier icon: diamond image for Explorer, otherwise the tier emoji.
class LvTierIcon extends StatelessWidget {
  const LvTierIcon({super.key, required this.tier, required this.size});

  final LevelTier tier;
  final double    size;

  /// Icon by tier name (the API's emoji can be wrong, e.g. a heart for
  /// Rising). Unknown tiers get a medal.
  static const _byName = <String, String>{
    'seedling': '🌱',
    'rising':   '⭐',
    'champion': '👑',
    'elite':    '🏆',
    'master':   '⚡',
    'legend':   '🔥',
    'mythic':   '🌟',
    'king':     '👑',
  };

  @override
  Widget build(BuildContext context) {
    final key = tier.name.trim().toLowerCase();
    if (tier.useDiamondIcon || key == 'explorer') {
      return DiamondIcon(size: size * 0.9);
    }
    return Text(
      _byName[key] ?? '🏅',
      style: TextStyle(fontSize: size * 0.85, height: 1.1),
    );
  }
}

/// Gold "Lv.7" badge.
class LvLevelBadge extends StatelessWidget {
  const LvLevelBadge({super.key, required this.text, required this.fontSize});

  final String text;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: fontSize * 0.75, vertical: fontSize * 0.12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(fontSize),
        gradient: LvColors.goldGradient,
        border: Border.all(color: const Color(0xFFFFF1B8), width: 1.2),
        boxShadow: [
          BoxShadow(color: LvColors.goldDeep.withValues(alpha: 0.55), blurRadius: 8),
        ],
      ),
      child: Text(
        text,
        maxLines: 1,
        style: TextStyle(
          color:      const Color(0xFF3B1D00),
          fontSize:   fontSize,
          fontWeight: FontWeight.w900,
          height:     1.15,
        ),
      ),
    );
  }
}
