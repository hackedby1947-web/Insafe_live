import 'package:flutter/material.dart';

/// Shared look for the redesigned profile screen: colors, asset names,
/// the glowing gradient-border card, glass buttons, section header and the
/// code-drawn fallbacks. Pure UI — no state, no navigation.
class ProfileColors {
  ProfileColors._();

  static const bg         = Color(0xFF06040F);
  static const bgPurple   = Color(0xFF1C0A3C);
  static const purple     = Color(0xFFA855F7);
  static const violet     = Color(0xFF7C3AED);
  static const pink       = Color(0xFFEC4899);
  static const magenta    = Color(0xFFD946EF);
  static const gold       = Color(0xFFFFC93C);
  static const goldDeep   = Color(0xFFF59E0B);
  static const cyan       = Color(0xFF22D3EE);
  static const green      = Color(0xFF22C55E);
  static const orange     = Color(0xFFF97316);
  static const textDim    = Color(0xFFD6CCEA);
}

/// Size factor for the whole profile page. ProfileScreen measures the free
/// screen height and picks a factor so every section fits on one screen;
/// widgets multiply their sizes by it (`final s = ProfileScale.of(context)`).
class ProfileScale extends InheritedWidget {
  const ProfileScale({super.key, required this.scale, required super.child});

  final double scale;

  static double of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ProfileScale>()?.scale ?? 1.0;

  @override
  bool updateShouldNotify(ProfileScale oldWidget) => oldWidget.scale != scale;
}

/// 3D image icons. Put these PNGs (transparent background) in
/// `assets/images/` — that folder is already listed in pubspec.yaml, so no
/// pubspec change is needed. Any missing file falls back to a drawn icon.
class ProfileAssets {
  ProfileAssets._();

  static const crown3d        = 'profile_crown_3d.png';
  static const crownSmall     = 'profile_crown_small.png';
  static const levelShield    = 'profile_level_shield.png';
  static const followers      = 'profile_ic_followers.png';
  static const following      = 'profile_ic_following.png';
  static const coins          = 'profile_ic_coins.png';
  static const diamond        = 'profile_ic_diamond.png';
  static const hubRecharge    = 'profile_ic_gift.png';
  static const hubSelfEarning = 'profile_ic_trophy.png';
  static const hubShop        = 'profile_ic_shop.png';
  static const hubAnalytics   = 'profile_ic_analytics.png';
  static const wallet         = 'profile_ic_wallet.png';
  static const qRecharge      = 'profile_ic_recharge.png';
  static const qDailyBonus    = 'profile_ic_daily_bonus.png';
  static const qSupport       = 'profile_ic_support.png';
  static const qAgency        = 'profile_ic_agency.png';
  static const lightning      = 'profile_ic_lightning.png';
  static const treasure       = 'profile_treasure_chest.png';
}

/// `Image.asset` from assets/images/ with a safe fallback when the file is
/// missing, decoded at display size (keeps memory and jank low).
class ProfileAsset extends StatelessWidget {
  const ProfileAsset({
    super.key,
    required this.name,
    required this.size,
    required this.fallback,
  });

  final String name;
  final double size;
  final Widget fallback;

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return SizedBox(
      width:  size,
      height: size,
      child: Image.asset(
        'assets/images/$name',
        width:      size,
        height:     size,
        fit:        BoxFit.contain,
        cacheWidth: (size * dpr).round(),
        errorBuilder: (_, __, ___) => Center(child: fallback),
      ),
    );
  }
}

/// Material icon with a soft colored glow — used only as an asset fallback.
class GlowIcon extends StatelessWidget {
  const GlowIcon(this.icon, {super.key, required this.color, required this.size});

  final IconData icon;
  final Color    color;
  final double   size;

  @override
  Widget build(BuildContext context) => Icon(
        icon,
        color: color,
        size:  size,
        shadows: [Shadow(color: color, blurRadius: size * 0.4)],
      );
}

/// Rounded card with a glowing gradient border and glass fill.
class GlowCard extends StatelessWidget {
  const GlowCard({
    super.key,
    required this.child,
    this.borderColors = const [ProfileColors.purple, ProfileColors.pink],
    this.fillColors   = const [Color(0xFF2A1152), Color(0xFF150A2E)],
    this.glow         = ProfileColors.purple,
    this.padding      = const EdgeInsets.all(9),
    this.radius       = 16,
    this.borderWidth  = 1.2,
    this.onTap,
  });

  final Widget        child;
  final List<Color>   borderColors;
  final List<Color>   fillColors;
  final Color         glow;
  final EdgeInsets    padding;
  final double        radius;
  final double        borderWidth;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final card = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin:  Alignment.topLeft,
          end:    Alignment.bottomRight,
          colors: borderColors,
        ),
        boxShadow: [
          BoxShadow(
            color:      glow.withValues(alpha: 0.30),
            blurRadius: 10,
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(borderWidth),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius - borderWidth),
            gradient: LinearGradient(
              begin:  Alignment.topLeft,
              end:    Alignment.bottomRight,
              colors: fillColors,
            ),
          ),
          // Glass sheen on the top half.
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius - borderWidth),
              gradient: LinearGradient(
                begin:  Alignment.topCenter,
                end:    Alignment.center,
                colors: [
                  Colors.white.withValues(alpha: 0.08),
                  Colors.white.withValues(alpha: 0.0),
                ],
              ),
            ),
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
    if (onTap == null) return card;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap:    onTap,
      child:    card,
    );
  }
}

/// Round dark-purple glass button face (back / edit / settings).
class GlassCircle extends StatelessWidget {
  const GlassCircle({
    super.key,
    required this.icon,
    this.size = 46,
    this.child,
  });

  final IconData icon;
  final double   size;
  /// Optional content instead of the icon (e.g. an upload spinner).
  final Widget?  child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width:  size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin:  Alignment.topLeft,
          end:    Alignment.bottomRight,
          colors: [Color(0xFF2E1559), Color(0xFF140828)],
        ),
        border: Border.all(color: ProfileColors.purple, width: 1.2),
        boxShadow: [
          BoxShadow(
            color:      ProfileColors.purple.withValues(alpha: 0.40),
            blurRadius: 10,
          ),
        ],
      ),
      child: child ?? Icon(icon, color: Colors.white, size: size * 0.48),
    );
  }
}

/// "⚡ Title ……… More >" row.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  final String        title;
  final String?       actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final s = ProfileScale.of(context);
    return Row(
      children: [
        ProfileAsset(
          name:     ProfileAssets.lightning,
          size:     22 * s,
          fallback: GlowIcon(Icons.bolt_rounded,
              color: ProfileColors.purple, size: 22 * s),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: FittedBox(
            fit:       BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              title,
              maxLines: 1,
              style: TextStyle(
                color:      Colors.white,
                fontSize:   15 * s,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
        if (actionLabel != null)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap:    onAction,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    actionLabel!,
                    style: TextStyle(
                      color:      const Color(0xFFC4A1FF),
                      fontSize:   13.5 * s,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded,
                      color: const Color(0xFFC4A1FF), size: 18 * s),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Round "›" button used on the Withdraw / My Level cards.
class RoundArrow extends StatelessWidget {
  const RoundArrow({super.key, required this.color, this.size = 28});

  final Color  color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width:  size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
        border: Border.all(color: Colors.white.withValues(alpha: 0.6)),
        boxShadow: [
          BoxShadow(color: color.withValues(alpha: 0.6), blurRadius: 8),
        ],
      ),
      child: Icon(Icons.chevron_right_rounded,
          color: Colors.white, size: size * 0.75),
    );
  }
}

/// Gold crown — the asset if present, otherwise drawn in code.
class CrownIcon extends StatelessWidget {
  const CrownIcon({super.key, required this.size, this.big = false});

  final double size;
  /// Header crown (3D asset) vs small crown (hub / my level).
  final bool   big;

  @override
  Widget build(BuildContext context) {
    return ProfileAsset(
      name:     big ? ProfileAssets.crown3d : ProfileAssets.crownSmall,
      size:     size,
      fallback: RepaintBoundary(
        child: SizedBox(
          width:  size,
          height: size * 0.82,
          child:  const CustomPaint(painter: _CrownPainter()),
        ),
      ),
    );
  }
}

class _CrownPainter extends CustomPainter {
  const _CrownPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final rect = Offset.zero & size;

    canvas.drawOval(
      Rect.fromCenter(
          center: Offset(w * 0.5, h * 0.86), width: w * 0.95, height: h * 0.22),
      Paint()
        ..color = const Color(0xFFFFB300).withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );

    final body = Path()
      ..moveTo(w * 0.10, h * 0.80)
      ..lineTo(w * 0.05, h * 0.32)
      ..lineTo(w * 0.29, h * 0.54)
      ..lineTo(w * 0.50, h * 0.14)
      ..lineTo(w * 0.71, h * 0.54)
      ..lineTo(w * 0.95, h * 0.32)
      ..lineTo(w * 0.90, h * 0.80)
      ..close();

    canvas.drawPath(
      body,
      Paint()
        ..shader = const LinearGradient(
          begin:  Alignment.topCenter,
          end:    Alignment.bottomCenter,
          colors: [Color(0xFFFFF4B8), Color(0xFFFFCB3D), Color(0xFFE38B00)],
        ).createShader(rect),
    );
    canvas.drawPath(
      body,
      Paint()
        ..style       = PaintingStyle.stroke
        ..strokeWidth = w * 0.018
        ..color       = const Color(0xFFA35F00),
    );

    final band = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.09, h * 0.76, w * 0.82, h * 0.15),
      Radius.circular(h * 0.04),
    );
    canvas.drawRRect(
      band,
      Paint()
        ..shader = const LinearGradient(
          begin:  Alignment.topCenter,
          end:    Alignment.bottomCenter,
          colors: [Color(0xFFFFD866), Color(0xFFC07600)],
        ).createShader(band.outerRect),
    );

    final tip = Paint()..color = const Color(0xFFFFE58A);
    canvas.drawCircle(Offset(w * 0.05, h * 0.32), w * 0.045, tip);
    canvas.drawCircle(Offset(w * 0.50, h * 0.14), w * 0.055, tip);
    canvas.drawCircle(Offset(w * 0.95, h * 0.32), w * 0.045, tip);

    canvas.drawCircle(Offset(w * 0.50, h * 0.60), w * 0.065,
        Paint()..color = const Color(0xFFE11D48));
    canvas.drawCircle(Offset(w * 0.28, h * 0.68), w * 0.04,
        Paint()..color = const Color(0xFF7C3AED));
    canvas.drawCircle(Offset(w * 0.72, h * 0.68), w * 0.04,
        Paint()..color = const Color(0xFF7C3AED));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
