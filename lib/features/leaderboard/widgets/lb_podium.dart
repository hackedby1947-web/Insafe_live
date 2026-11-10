import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../core/widgets/framed_avatar.dart';
import '../../profile/widgets/redesign/profile_theme.dart' show CrownIcon;
import 'lb_theme.dart';

/// Top-3 hero: rank 2 (left) · rank 1 (center, biggest/highest) · rank 3
/// (right), on 3D cylinder pedestals. The glowing stage floor now comes from
/// the background image (placed right under this section). Missing ranks
/// show a placeholder.
class PodiumSection extends StatelessWidget {
  const PodiumSection({
    super.key,
    required this.top3,
    this.onTap,
  });

  /// Height of the section at scale [s] (used by the screen's layout and
  /// to put the background stage under the pedestals).
  /// 216 → 236: +20 dp so rank 1's crown image (60 dp wide) fits above the
  /// frame without reaching the timer bar.
  static double heightFor(double s) => 236 * s;

  /// Up to 3 entries, in rank order.
  final List<LeaderboardEntry> top3;
  final ValueChanged<LeaderboardEntry>? onTap;

  @override
  Widget build(BuildContext context) {
    final s = LbScale.of(context);
    LeaderboardEntry? at(int i) => i < top3.length ? top3[i] : null;

    return SizedBox(
      height: heightFor(s),
      child: LayoutBuilder(
        builder: (context, c) {
          final w    = c.maxWidth;
          final mid  = w * 0.37;
          final side = (w - mid) / 2;
          // Phones: content fits exactly. Very wide screens: scale down a
          // touch instead of overflowing the fixed section height.
          return FittedBox(
            fit:       BoxFit.scaleDown,
            alignment: Alignment.bottomCenter,
            child: SizedBox(
              width: w,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  PodiumItem(rank: 2, entry: at(1), width: side, onTap: onTap),
                  PodiumItem(rank: 1, entry: at(0), width: mid,  onTap: onTap),
                  PodiumItem(rank: 3, entry: at(2), width: side, onTap: onTap),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _RankStyle {
  const _RankStyle({
    required this.crown,
    required this.frame,
    required this.colors,
    required this.plate,
    required this.numeral,
  });

  final String      crown;
  final String      frame;
  /// [light, mid, dark] metal colors.
  final List<Color> colors;
  final Color       plate;
  final List<Color> numeral;

  static const gold = _RankStyle(
    crown:   LbAssets.crownGold,
    frame:   LbAssets.frameGold,
    colors:  [Color(0xFFFFE680), Color(0xFFF2A615), Color(0xFF8F4F00)],
    plate:   Color(0xE63A0B0B),
    numeral: [Color(0xFFFFFFFF), Color(0xFFFFE08A)],
  );
  static const silver = _RankStyle(
    crown:   LbAssets.crownSilver,
    frame:   LbAssets.frameSilver,
    colors:  [Color(0xFFB4C3FF), Color(0xFF5B55E6), Color(0xFF231A6B)],
    plate:   Color(0xE60E0B33),
    numeral: [Color(0xFFFFFFFF), Color(0xFFD5DCFF)],
  );
  static const bronze = _RankStyle(
    crown:   LbAssets.crownBronze,
    frame:   LbAssets.frameBronze,
    colors:  [Color(0xFFFFC08F), Color(0xFFD9682B), Color(0xFF6E260C)],
    plate:   Color(0xE62A0E06),
    numeral: [Color(0xFFFFFFFF), Color(0xFFFFDCC2)],
  );

  static _RankStyle of(int rank) =>
      rank == 1 ? gold : (rank == 2 ? silver : bronze);
}

/// One podium spot: crown, avatar (laurel wreath or the user's own profile
/// frame), and a 3D cylinder pedestal with numeral, name plate and value.
class PodiumItem extends StatelessWidget {
  const PodiumItem({
    super.key,
    required this.rank,
    required this.entry,
    required this.width,
    this.onTap,
  });

  final int                rank;
  final LeaderboardEntry?  entry;
  final double             width;
  final ValueChanged<LeaderboardEntry>? onTap;

  @override
  Widget build(BuildContext context) {
    final s     = LbScale.of(context);
    final style = _RankStyle.of(rank);
    final first = rank == 1;
    final e     = entry;

    // Sizes at 360 dp (× s).
    final frameBox = (first ? 122 : 90) * s;          // wreath / frame box
    final avatar   = (first ? 78 : 58) * s;           // photo diameter
    // Rank 1 crown image: 60 dp wide (≈49 % of the 122 dp frame box),
    // height from the image ratio; its bottom 25 % rests on the frame top
    // (≈13 dp, the face starts ≈22 dp below the frame top → stays clear).
    final crownW   = (first ? _CrownImage.width : 36) * s;
    final crownH   = first ? crownW / _CrownImage.aspect : crownW * 0.8;
    final crownUp  = first ? crownH * (1 - _CrownImage.overlap) : crownH * 0.55;
    final pedW     = width * (first ? 0.84 : 0.92);
    final ellipse  = pedW * 0.18;                     // top face height
    final face     = (first ? 72 : 50) * s;           // front face height
    final pedH     = face + ellipse / 2;
    // How far the frame dips into the pedestal top. Kept small so frames
    // (especially big profile frames on #2/#3) never cover the numeral.
    final overlap  = (first ? 8 : 6) * s;
    final frameBottom = pedH - overlap;
    final totalH   = frameBottom + frameBox + crownUp;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: (e != null && onTap != null) ? () => onTap!(e) : null,
      child: Opacity(
        opacity: e == null ? 0.55 : 1,
        child: SizedBox(
          width:  width,
          height: totalH,
          child: Stack(
            clipBehavior: Clip.none,
            alignment:    Alignment.bottomCenter,
            children: [
              // Pedestal.
              Positioned(
                bottom: 0,
                width:  pedW,
                height: pedH,
                child: _Pedestal(
                  rank: rank, style: style, entry: e,
                  ellipse: ellipse, wings: first,
                ),
              ),
              // Avatar + wreath / profile frame (scale-in on load).
              Positioned(
                bottom: frameBottom,
                child: TweenAnimationBuilder<double>(
                  key: ValueKey('${e?.name}-$rank'),
                  tween: Tween(begin: 0.6, end: 1),
                  duration: Duration(milliseconds: 420 + rank * 90),
                  curve: Curves.easeOutBack,
                  builder: (_, v, child) => Transform.scale(scale: v, child: child),
                  child: _PodiumAvatar(
                    entry:    e,
                    style:    style,
                    frameBox: frameBox,
                    avatar:   avatar,
                    gem:      first,
                  ),
                ),
              ),
              // Crown: rank 1 only, and only when there is a rank-1 user.
              // Drawn last → in front of any profile frame. Ranks 2/3 have
              // no crown; their avatars keep the same position (everything
              // is positioned from the bottom).
              if (first && e != null)
                Positioned(
                  bottom: frameBottom + frameBox - crownH * _CrownImage.overlap,
                  child: _PulsingCrown(style: style, width: crownW),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Crown extends StatelessWidget {
  const _Crown({required this.style, required this.width});

  final _RankStyle style;
  final double     width;

  @override
  Widget build(BuildContext context) => LbAsset(
        name:   style.crown,
        width:  width,
        height: width * 0.8,
        fallback: style == _RankStyle.gold
            ? CrownIcon(size: width)
            : ColorFiltered(
                colorFilter: ColorFilter.mode(style.colors[0], BlendMode.modulate),
                child: CrownIcon(size: width),
              ),
      );
}

/// Rank-1 crown with a soft pulsing glow (one lightweight controller).
class _PulsingCrown extends StatefulWidget {
  const _PulsingCrown({required this.style, required this.width});

  final _RankStyle style;
  final double     width;

  @override
  State<_PulsingCrown> createState() => _PulsingCrownState();
}

class _PulsingCrownState extends State<_PulsingCrown>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync:    this,
    duration: const Duration(milliseconds: 1600),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.width;
    final h = w / _CrownImage.aspect;
    return SizedBox(
      width:  w,
      height: h,
      child: Stack(
        clipBehavior: Clip.none,
        alignment:    Alignment.center,
        children: [
          FadeTransition(
            opacity: Tween(begin: 0.25, end: 0.75).animate(_c),
            child: Container(
              width:  w * 0.9,
              height: w * 0.6,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(color: Color(0x88FFC93C), blurRadius: 14),
                ],
              ),
            ),
          ),
          Image.asset(
            _CrownImage.asset,
            width:           w,
            height:          h,
            fit:             BoxFit.contain,
            filterQuality:   FilterQuality.medium,
            gaplessPlayback: true,
            cacheWidth:      256,
            // Image missing / failed → the previous crown.
            errorBuilder: (_, __, ___) =>
                _Crown(style: widget.style, width: w),
          ),
        ],
      ),
    );
  }
}

/// Rank-1 crown image (assets/images/crown_animated.png, 320 × 281).
class _CrownImage {
  _CrownImage._();

  static const asset   = 'assets/images/crown_animated.png';
  static const aspect  = 320 / 281;
  /// Width at 360 dp (× scale).
  static const width   = 60.0;
  /// Part of the crown height that rests on (overlaps) the frame top.
  static const overlap = 0.25;
}

/// Photo inside either the user's own profile frame (frame only — no
/// wreath, no disc) or the rank's laurel wreath (asset or drawn).
class _PodiumAvatar extends StatelessWidget {
  const _PodiumAvatar({
    required this.entry,
    required this.style,
    required this.frameBox,
    required this.avatar,
    required this.gem,
  });

  final LeaderboardEntry? entry;
  final _RankStyle        style;
  final double            frameBox;
  final double            avatar;
  final bool              gem;

  @override
  Widget build(BuildContext context) {
    final e = entry;
    final hasProfileFrame = e?.frameUrl?.trim().isNotEmpty ?? false;

    if (e != null && hasProfileFrame) {
      // FramedAvatar draws its frame at 1.5 × avatar ≈ the wreath box.
      return SizedBox(
        width:  frameBox,
        height: frameBox,
        child: Center(
          child: OverflowBox(
            maxWidth:  avatar * 1.5,
            maxHeight: avatar * 1.5,
            child: FramedAvatar(
              avatarUrl: e.avatarUrl,
              frameUrl:  e.frameUrl,
              size:      gem ? avatar : avatar * 0.92, // #2/#3 a bit smaller: numeral stays visible
            ),
          ),
        ),
      );
    }

    return SizedBox(
      width:  frameBox,
      height: frameBox,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Photo with a thin metal rim.
          Container(
            width:   avatar + 4,
            height:  avatar + 4,
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin:  Alignment.topCenter,
                end:    Alignment.bottomCenter,
                colors: [style.colors[0], style.colors[2]],
              ),
            ),
            child: LbAvatar(url: e?.avatarUrl, size: avatar, empty: e == null),
          ),
          // Laurel wreath on top (asset has a transparent hole).
          IgnorePointer(
            child: LbAsset(
              name:  style.frame,
              width: frameBox,
              fallback: SizedBox(
                width:  frameBox,
                height: frameBox,
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: _WreathPainter(
                      colors:       style.colors,
                      innerRadius:  avatar / 2 + 2,
                      gem:          gem,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Avatar with the user's profile frame — the same `FramedAvatar` widget
/// and `frame_url` field the old leaderboard used. The frame (1.5 × avatar)
/// overflows a fixed [size] slot without moving the layout. No frame →
/// default gradient ring.
class LbFramedAvatar extends StatelessWidget {
  const LbFramedAvatar({
    super.key,
    required this.avatarUrl,
    required this.frameUrl,
    required this.size,
    this.ringColors = const [
      LbColors.goldLight, LbColors.purple, LbColors.pink, LbColors.goldLight,
    ],
  });

  final String?     avatarUrl;
  final String?     frameUrl;
  final double      size;
  final List<Color> ringColors;

  @override
  Widget build(BuildContext context) {
    final hasFrame = frameUrl != null && frameUrl!.trim().isNotEmpty;
    final Widget child = hasFrame
        ? FramedAvatar(avatarUrl: avatarUrl, frameUrl: frameUrl, size: size)
        : Container(
            width:   size,
            height:  size,
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: SweepGradient(colors: ringColors),
            ),
            child: LbAvatar(url: avatarUrl, size: size - 4),
          );
    return SizedBox(
      width:  size,
      height: size,
      child: OverflowBox(
        minWidth:  0,
        minHeight: 0,
        maxWidth:  size * 1.5,
        maxHeight: size * 1.5,
        child:     child,
      ),
    );
  }
}

/// Circular avatar with placeholder + default fallback.
class LbAvatar extends StatelessWidget {
  const LbAvatar({
    super.key,
    required this.url,
    required this.size,
    this.empty = false,
  });

  final String? url;
  final double  size;
  final bool    empty;

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final fallback = Container(
      width:  size,
      height: size,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin:  Alignment.topLeft,
          end:    Alignment.bottomRight,
          colors: [Color(0xFF3B1F78), Color(0xFF1A0B3D)],
        ),
      ),
      child: Icon(
        empty ? Icons.help_outline_rounded : Icons.person_rounded,
        color: Colors.white54,
        size:  size * 0.55,
      ),
    );
    if (empty || url == null || url!.isEmpty) return fallback;
    return ClipOval(
      child: CachedNetworkImage(
        imageUrl:      url!,
        width:         size,
        height:        size,
        fit:           BoxFit.cover,
        memCacheWidth: (size * dpr).round(),
        placeholder:   (_, __) => fallback,
        errorWidget:   (_, __, ___) => fallback,
      ),
    );
  }
}

/// 3D cylinder pedestal with numeral, name plate and value on its front.
class _Pedestal extends StatelessWidget {
  const _Pedestal({
    required this.rank,
    required this.style,
    required this.entry,
    required this.ellipse,
    required this.wings,
  });

  final int               rank;
  final _RankStyle        style;
  final LeaderboardEntry? entry;
  final double            ellipse;
  final bool              wings;

  @override
  Widget build(BuildContext context) {
    final s     = LbScale.of(context);
    final first = rank == 1;
    final e     = entry;

    return LayoutBuilder(
      builder: (context, c) {
        final plateW = c.maxWidth * 0.92;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _PedestalPainter(
                  colors:  style.colors,
                  ellipse: ellipse,
                  wings:   wings,
                ),
              ),
            ),
            Positioned(
              left:   0,
              right:  0,
              top:    ellipse * 0.55,
              bottom: 3 * s,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ShaderMask(
                      blendMode: BlendMode.srcIn,
                      shaderCallback: (r) => LinearGradient(
                        begin:  Alignment.topCenter,
                        end:    Alignment.bottomCenter,
                        colors: style.numeral,
                      ).createShader(r),
                      child: Text(
                        '$rank',
                        style: TextStyle(
                          fontSize:   (first ? 36 : 27) * s,
                          fontWeight: FontWeight.w900,
                          height:     1,
                          shadows: const [
                            Shadow(color: Color(0xAA000000), blurRadius: 5),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(height: 2 * s),
                    SizedBox(
                      width: plateW,
                      child: Center(
                        child: _NamePlate(rank: rank, style: style, entry: e),
                      ),
                    ),
                    SizedBox(height: 2 * s),
                    // Diamond image + amount (same widget as the rows).
                    // Height: #1 21 dp, #2/#3 19 dp; stays inside the
                    // pedestal (this column is FittedBox-guarded).
                    DiamondAmount(
                      value:  e == null ? '—' : lbCompact(e.score),
                      size:   (first ? 21 : 19) * s,
                      gap:    5 * s,
                      textStyle: TextStyle(
                        color:      Colors.white,
                        fontSize:   (first ? 16 : 14) * s,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Dark name plate. Rank 1: flames both sides. Rank 2: verified badge.
/// Rank 3: purple stars both sides. Decorations are not part of the name.
class _NamePlate extends StatelessWidget {
  const _NamePlate({required this.rank, required this.style, required this.entry});

  final int               rank;
  final _RankStyle        style;
  final LeaderboardEntry? entry;

  @override
  Widget build(BuildContext context) {
    final s     = LbScale.of(context);
    final first = rank == 1;
    final e     = entry;

    Widget deco() => rank == 1
        ? Icon(Icons.local_fire_department_rounded,
            color: const Color(0xFFFF7A1A), size: 12 * s)
        : Icon(Icons.star_rounded, color: const Color(0xFFD08CFF), size: 10 * s);

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 5 * s, vertical: 2 * s),
      decoration: BoxDecoration(
        color:        style.plate,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: style.colors[0].withValues(alpha: 0.5), width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (e != null && rank != 2) deco(),
          if (e != null && rank != 2) SizedBox(width: 2 * s),
          Flexible(
            child: Text(
              (e == null || lbCleanName(e.name).isEmpty) ? '—' : lbCleanName(e.name),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color:      Colors.white,
                fontSize:   (first ? 12.5 : 11) * s,
                fontWeight: FontWeight.w800,
                fontStyle:  first ? FontStyle.italic : FontStyle.normal,
              ),
            ),
          ),
          if (e != null && e.isVerified) ...[
            SizedBox(width: 2 * s),
            Icon(Icons.verified_rounded, color: LbColors.verified, size: 11 * s),
          ],
          if (e != null && rank != 2) SizedBox(width: 2 * s),
          if (e != null && rank != 2) deco(),
        ],
      ),
    );
  }
}

/// Rounded 3D cylinder: shaded front face + lighter elliptical top with a
/// rim highlight; optional golden wings (rank 1).
class _PedestalPainter extends CustomPainter {
  const _PedestalPainter({
    required this.colors,
    required this.ellipse,
    required this.wings,
  });

  final List<Color> colors;
  final double      ellipse;
  final bool        wings;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final e = ellipse;

    if (wings) _paintWings(canvas, w, h, e);

    // Front face (side of the cylinder) with a rounded bottom.
    final front = Path()
      ..moveTo(0, e / 2)
      ..lineTo(0, h - e / 2)
      ..arcTo(Rect.fromLTWH(0, h - e, w, e), math.pi, -math.pi, false)
      ..lineTo(w, e / 2)
      ..close();
    final rect = Offset.zero & size;
    // Horizontal shading → round look.
    canvas.drawPath(
      front,
      Paint()
        ..shader = LinearGradient(
          colors: [colors[2], colors[1], colors[0], colors[1], colors[2]],
          stops:  const [0.0, 0.25, 0.5, 0.78, 1.0],
        ).createShader(rect),
    );
    // Vertical darkening towards the bottom.
    canvas.drawPath(
      front,
      Paint()
        ..shader = const LinearGradient(
          begin:  Alignment.topCenter,
          end:    Alignment.bottomCenter,
          colors: [Color(0x00000000), Color(0x55000000)],
        ).createShader(rect),
    );

    // Top face.
    final top = Rect.fromLTWH(0, 0, w, e);
    canvas.drawOval(
      top,
      Paint()
        ..shader = LinearGradient(
          begin:  Alignment.topCenter,
          end:    Alignment.bottomCenter,
          colors: [Color.lerp(colors[0], Colors.white, 0.35)!, colors[1]],
        ).createShader(top),
    );
    canvas.drawOval(
      top.deflate(0.6),
      Paint()
        ..style       = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color       = Colors.white.withValues(alpha: 0.65),
    );
  }

  void _paintWings(Canvas canvas, double w, double h, double e) {
    final gold = Paint()
      ..shader = LinearGradient(
        begin:  Alignment.topCenter,
        end:    Alignment.bottomCenter,
        colors: [colors[0], colors[1]],
      ).createShader(Rect.fromLTWH(-w * 0.2, 0, w * 1.4, h * 0.6));
    for (final side in [-1.0, 1.0]) {
      final x0 = side < 0 ? w * 0.04 : w * 0.96;
      for (var i = 0; i < 3; i++) {
        final y  = e * 0.9 + i * h * 0.08;
        final len = w * (0.20 - i * 0.04);
        final p = Path()
          ..moveTo(x0, y + h * 0.10)
          ..quadraticBezierTo(
              x0 + side * len * 0.6, y - h * 0.02, x0 + side * len, y - h * 0.06)
          ..quadraticBezierTo(
              x0 + side * len * 0.5, y + h * 0.06, x0, y + h * 0.16)
          ..close();
        canvas.drawPath(p, gold);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PedestalPainter old) =>
      old.colors != colors || old.ellipse != ellipse || old.wings != wings;
}

/// Laurel wreath around the photo: leaves along both sides from the bottom
/// up to near the top, a thin metal ring and (rank 1) a small blue gem.
class _WreathPainter extends CustomPainter {
  const _WreathPainter({
    required this.colors,
    required this.innerRadius,
    required this.gem,
  });

  final List<Color> colors;
  final double      innerRadius;
  final bool        gem;

  @override
  void paint(Canvas canvas, Size size) {
    final c  = size.center(Offset.zero);
    final rr = innerRadius;
    final shader = LinearGradient(
      begin:  Alignment.topCenter,
      end:    Alignment.bottomCenter,
      colors: [colors[0], colors[1], colors[2]],
    ).createShader(Offset.zero & size);

    // Thin ring.
    canvas.drawCircle(
      c,
      rr + 2,
      Paint()
        ..style       = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..shader      = shader,
    );

    // Leaves: from bottom (≈100°) up to top (≈-70°) on each side.
    final leaf = Paint()..shader = shader;
    final edge = Paint()
      ..style       = PaintingStyle.stroke
      ..strokeWidth = 0.7
      ..color       = Colors.black.withValues(alpha: 0.25);
    final leafLen = size.width * 0.13;
    const n = 9;
    for (final side in [-1.0, 1.0]) {
      for (var i = 0; i < n; i++) {
        // Angle measured from the bottom, going up the side.
        final t     = i / (n - 1);
        final ang   = math.pi / 2 + side * (0.25 + t * 2.15);
        final rad   = rr + leafLen * 0.55;
        final pos   = c + Offset(math.cos(ang), math.sin(ang)) * rad;
        final tang  = ang + side * math.pi / 2; // pointing up along the ring
        canvas.save();
        canvas.translate(pos.dx, pos.dy);
        canvas.rotate(tang - side * 0.45);
        final scale = 1.0 - t * 0.35;
        final r = Rect.fromCenter(
          center: Offset.zero,
          width:  leafLen * scale,
          height: leafLen * 0.42 * scale,
        );
        canvas.drawOval(r, leaf);
        canvas.drawOval(r, edge);
        canvas.restore();
      }
    }

    if (gem) {
      final g = c + Offset(0, rr + 3);
      final d = size.width * 0.05;
      final gemPath = Path()
        ..moveTo(g.dx, g.dy - d)
        ..lineTo(g.dx + d * 0.8, g.dy)
        ..lineTo(g.dx, g.dy + d)
        ..lineTo(g.dx - d * 0.8, g.dy)
        ..close();
      canvas.drawPath(gemPath, Paint()..color = const Color(0xFF35E0FF));
      canvas.drawPath(
        gemPath,
        Paint()
          ..style       = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color       = colors[0],
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WreathPainter old) =>
      old.colors != colors || old.innerRadius != innerRadius || old.gem != gem;
}
