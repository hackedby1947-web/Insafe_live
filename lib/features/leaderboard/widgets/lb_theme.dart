import 'package:flutter/material.dart';

import '../../../core/widgets/diamond_icon.dart';
export '../../../core/widgets/diamond_icon.dart' show DiamondAmount, DiamondIcon;

/// Shared look for the Leaderboard screen: palette, width-based scale,
/// asset names (with safe fallbacks), glass card, number format, and the
/// normalized entry model. Pure UI — no API calls, no navigation.

class LbColors {
  LbColors._();

  static const bgTop      = Color(0xFF0B0620);
  static const bgBottom   = Color(0xFF1A0B3D);
  static const glass      = Color(0xFF1C0F3D);
  static const glassDeep  = Color(0xFF120A2A);
  static const border     = Color(0xFF5B3A9E);
  static const purple     = Color(0xFF8B5CF6);
  static const violet     = Color(0xFF7C3AED);
  static const magenta    = Color(0xFFC026D3);
  static const pink       = Color(0xFFEC4899);
  static const goldLight  = Color(0xFFFFD54A);
  static const goldDeep   = Color(0xFFFF9F1C);
  static const diamond    = Color(0xFF35E0FF);
  static const ink        = Color(0xFFFFFFFF);
  static const sub        = Color(0xFFCFC4EA);
  static const verified   = Color(0xFF3B9CFF);
  static const levelPill  = Color(0xFF3B1F78);

  static const goldGradient = LinearGradient(
    begin:  Alignment.topCenter,
    end:    Alignment.bottomCenter,
    colors: [goldLight, goldDeep],
  );
  static const activeGradient = LinearGradient(
    colors: [violet, magenta, pink],
  );
}

/// Width-based size factor: `final s = LbScale.of(context)`.
class LbScale extends InheritedWidget {
  const LbScale({super.key, required this.scale, required super.child});

  final double scale;

  static double of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LbScale>()?.scale ?? 1.0;

  /// Design basis is a 360 × 800 dp phone: (width / 360) clamped 0.9 … 1.15.
  static double forWidth(double width) => (width / 360).clamp(0.9, 1.15);

  @override
  bool updateShouldNotify(LbScale oldWidget) => oldWidget.scale != scale;
}

/// 3D decorations (transparent PNG) in `assets/images/` — already listed in
/// pubspec.yaml. Any missing file falls back to a drawn shape / icon.
class LbAssets {
  LbAssets._();

  static const crownGold    = 'lb_crown_gold.png';
  static const crownSilver  = 'lb_crown_silver.png';
  static const crownBronze  = 'lb_crown_bronze.png';
  static const frameGold    = 'lb_frame_gold.png';
  static const frameSilver  = 'lb_frame_silver.png';
  static const frameBronze  = 'lb_frame_bronze.png';
  static const podiumGold   = 'lb_podium_gold.png';
  static const podiumBlue   = 'lb_podium_blue.png';
  static const podiumCopper = 'lb_podium_copper.png';
  static const stageRing    = 'lb_stage_ring.png';
  static const laurel       = 'lb_laurel_left.png'; // mirrored for the right
  static const trophy       = 'lb_trophy.png';
  static const gift         = 'lb_gift.png';
  static const diamond      = 'lb_diamond.png';
  static const bannerCrown  = 'lb_banner_crown.png';
  static const spotlightBg  = 'lb_spotlight_bg.png';
}

/// `Image.asset` from assets/images/ with a fallback when the file is missing.
class LbAsset extends StatelessWidget {
  const LbAsset({
    super.key,
    required this.name,
    required this.width,
    required this.fallback,
    this.height,
    this.fit = BoxFit.contain,
  });

  final String  name;
  final double  width;
  final double? height;
  final BoxFit  fit;
  final Widget  fallback;

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return SizedBox(
      width:  width,
      height: height ?? width,
      child: Image.asset(
        'assets/images/$name',
        width:      width,
        height:     height ?? width,
        fit:        fit,
        cacheWidth: (width * dpr).round(),
        errorBuilder: (_, __, ___) => fallback,
      ),
    );
  }
}

/// Leaderboard alias of the app-wide [DiamondIcon] (same image/size rules).
class LbDiamond extends StatelessWidget {
  const LbDiamond({super.key, required this.size});

  /// Height of the diamond in logical pixels (already scaled).
  final double size;

  static const aspect = DiamondIcon.aspect;

  @override
  Widget build(BuildContext context) => DiamondIcon(size: size);
}

/// Display-only cleanup for names: drops leading/trailing whitespace and
/// invisible bidi / zero-width control characters that some names start
/// with (they made a name look shifted or right-aligned). The data itself is
/// unchanged.
String lbCleanName(String name) {
  final cleaned = name.replaceAll(
    // Escaped on purpose: zero-width chars, bidi marks/embeddings/isolates,
    // BOM.
    RegExp(r'[\u{200B}-\u{200F}\u{202A}-\u{202E}\u{2060}-\u{2069}\u{FEFF}]',
        unicode: true),
    '',
  );
  return cleaned.trim();
}

/// Glass card / pill: dark purple fill, thin gradient border, soft glow.
class GlassBox extends StatelessWidget {
  const GlassBox({
    super.key,
    required this.child,
    this.radius       = 18,
    this.padding      = EdgeInsets.zero,
    this.borderColors = const [Color(0xFF6D4BC4), Color(0xFF3B2470)],
    // ~65 % opaque dark glass: the background shows slightly, text reads.
    this.fill         = const [Color(0xA6241347), Color(0xAD140A2E)],
    this.glow         = LbColors.purple,
    this.glowAlpha    = 0.22,
    this.borderWidth  = 1.1,
  });

  final Widget      child;
  final double      radius;
  final EdgeInsets  padding;
  final List<Color> borderColors;
  final List<Color> fill;
  final Color       glow;
  final double      glowAlpha;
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
            : [
                BoxShadow(
                  color:      glow.withValues(alpha: glowAlpha),
                  blurRadius: 12,
                ),
              ],
      ),
      child: Padding(
        padding: EdgeInsets.all(borderWidth),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius - borderWidth),
            gradient: LinearGradient(
              begin:  Alignment.topCenter,
              end:    Alignment.bottomCenter,
              colors: fill,
            ),
          ),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Text painted with the gold gradient.
class GoldText extends StatelessWidget {
  const GoldText(this.text, {super.key, required this.style});

  final String    text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (r) => LbColors.goldGradient.createShader(r),
        child: Text(text, maxLines: 1, style: style),
      );
}

/// 980000 → "980K", 1600000 → "1.6M", 3700000 → "3.7M".
String lbCompact(int n) {
  String trim(double v) {
    final s = v.toStringAsFixed(1);
    return s.endsWith('.0') ? s.substring(0, s.length - 2) : s;
  }

  if (n >= 1000000000) return '${trim(n / 1000000000)}B';
  if (n >= 1000000)    return '${trim(n / 1000000)}M';
  if (n >= 1000)       return '${trim(n / 1000)}K';
  return '$n';
}

/// Normalized leaderboard row. Field mapping is the same as before (gifting
/// vs agency payload shapes); [isVerified] is read from `is_verified` when
/// the API sends it (no badge otherwise).
class LeaderboardEntry {
  const LeaderboardEntry({
    required this.name,
    required this.avatarUrl,
    required this.frameUrl,
    required this.score,
    required this.sub,
    required this.isMe,
    required this.isVerified,
    required this.raw,
    this.userId,
  });

  /// Internal user id (`users.id`) for opening `/profile/:userId`.
  /// The API sends it as `user_id` on gifting / income rows. Agency rows
  /// only have `agency_id` (not a user), so this stays null for them.
  final String? userId;

  final String  name;
  final String? avatarUrl;
  final String? frameUrl;
  final int     score;
  /// "Lv. 15" for users, "12 members" for agencies.
  final String  sub;
  final bool    isMe;
  final bool    isVerified;
  /// The original API map (passed back to onEntryTap unchanged).
  final Map<String, dynamic> raw;

  factory LeaderboardEntry.from(Map<String, dynamic> item, bool isAgency) {
    final name = isAgency
        ? item['name'] as String? ?? ''
        : item['display_name'] as String? ?? item['username'] as String? ?? '';
    final avatar = isAgency ? item['logo_url'] as String? : item['avatar_url'] as String?;
    final frameUrl = isAgency ? null : item['frame_url'] as String?;
    final score = item['score'] as int? ?? item['total_diamonds'] as int? ?? 0;
    final sub = isAgency ? '${item['member_count'] ?? 0} members' : 'Lv. ${item['level'] ?? 1}';
    final isMe = item['is_me'] == true || item['isMe'] == true || item['is_current_user'] == true;
    final isVerified = item['is_verified'] == true;
    final rawId = isAgency ? null : item['user_id']?.toString().trim();
    return LeaderboardEntry(
      userId:     (rawId == null || rawId.isEmpty || rawId == 'null') ? null : rawId,
      name:       name,
      avatarUrl:  avatar,
      frameUrl:   frameUrl,
      score:      score,
      sub:        sub,
      isMe:       isMe,
      isVerified: isVerified,
      raw:        item,
    );
  }
}
