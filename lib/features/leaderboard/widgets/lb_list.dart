import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../../../core/widgets/framed_avatar.dart';
import '../../profile/widgets/redesign/profile_theme.dart' show CrownIcon;
import 'lb_podium.dart' show LbAvatar;
import 'lb_theme.dart';

/// Row height and gap (dp at 360 width). Fixed (not stretched): on an
/// 800 dp phone ranks 4–9 are fully visible and rank 10 peeks in; the list
/// scrolls in its own area for the rest.
const double kLbRowHeight = 42;
const double kLbRowGap    = 4;
/// My Rank bar height (× scale). The screen reserves exactly this when the
/// user is not ranked, so the layout is the same on every tab.
const double kMyRankBarHeight = 52;

/// One ranked row (4+). Fixed-width columns keep the avatar, name start,
/// level pills and diamond values aligned across all rows.
class RankListTile extends StatelessWidget {
  const RankListTile({
    super.key,
    required this.rank,
    required this.entry,
    required this.height,
    this.gap = kLbRowGap,
    this.onTap,
    this.isMe = false,
    this.rankText,
  });

  final int               rank;
  /// Shown instead of [rank] when set (e.g. "--" = not ranked).
  final String?           rankText;
  /// Pinned "My Rank" style: gold/purple border + glow, slightly brighter
  /// glass and a small "You" tag. Sizes and columns are identical.
  final bool              isMe;
  final LeaderboardEntry  entry;
  /// Row height (already scaled) — identical for every row.
  final double            height;
  /// Gap below the row (already scaled).
  final double            gap;
  final VoidCallback?     onTap;

  @override
  Widget build(BuildContext context) {
    final s     = LbScale.of(context);
    final inner = height - 2;                       // minus the border
    final badge = (35 * s).clamp(0.0, inner - 6).toDouble();
    final slot  = (41 * s).clamp(0.0, inner - 2).toDouble();
    final name  = lbCleanName(entry.name);

    return Padding(
      padding: EdgeInsets.only(bottom: gap),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap:    onTap,
        child: SizedBox(
          height: height,
          child: GlassBox(
            radius:    14,
            glowAlpha: isMe ? 0.38 : 0.10,
            glow:      isMe ? LbColors.goldDeep : LbColors.purple,
            borderWidth: isMe ? 1.4 : 1.1,
            borderColors: isMe
                ? const [LbColors.goldLight, LbColors.purple, LbColors.goldDeep]
                : const [Color(0xFF6D4BC4), Color(0xFF3B2470)],
            fill: isMe
                ? const [Color(0xC0341A6B), Color(0xC4200F4A)]
                : const [Color(0xA6241347), Color(0xAD140A2E)],
            padding:   EdgeInsets.symmetric(horizontal: 5 * s),
            child: Row(
              children: [
                _RankBadge(rank: rank, text: rankText, size: badge),
                SizedBox(width: 7 * s),
                // Fixed slot, same x in every row; a frame never resizes it.
                LbSlotAvatar(
                  avatarUrl: entry.avatarUrl,
                  frameUrl:  entry.frameUrl,
                  slot:      slot,
                ),
                SizedBox(width: 7 * s),
                // Name always starts at the same x, left-aligned.
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          name.isEmpty ? '—' : name,
                          maxLines:      1,
                          softWrap:      false,
                          overflow:      TextOverflow.ellipsis,
                          textAlign:     TextAlign.left,
                          textDirection: TextDirection.ltr,
                          style: TextStyle(
                            color:      Colors.white,
                            fontSize:   14.5 * s,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (entry.isVerified) ...[
                        SizedBox(width: 3 * s),
                        Icon(Icons.verified_rounded,
                            color: LbColors.verified, size: 15 * s),
                      ],
                      if (isMe) ...[
                        SizedBox(width: 4 * s),
                        const _YouTag(),
                      ],
                    ],
                  ),
                ),
                SizedBox(width: 4 * s),
                SizedBox(
                  width: 50 * s,
                  child: Center(child: LevelPill(text: entry.sub)),
                ),
                SizedBox(width: 5 * s),
                // Fixed-width value column (same in every row): diamond at a
                // fixed x, amount right-aligned. 74 → 80 dp for the wider
                // diamond image; the 6 dp come from the name (ellipsis).
                DiamondAmount(
                  value:  lbCompact(entry.score),
                  size:   23 * s,
                  gap:    5.5 * s,
                  width:  80 * s,
                  textStyle: TextStyle(
                    color:      Colors.white,
                    fontSize:   15.5 * s,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Icon(Icons.chevron_right_rounded,
                    color: Colors.white70, size: 18 * s),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Avatar in a FIXED [slot] (same size and x-position in every row).
/// With a profile frame, the same FramedAvatar as the old screen is scaled
/// so the whole frame fits the slot — the row height never changes.
/// Without a frame: default gradient ring.
class LbSlotAvatar extends StatelessWidget {
  const LbSlotAvatar({
    super.key,
    required this.avatarUrl,
    required this.frameUrl,
    required this.slot,
  });

  final String? avatarUrl;
  final String? frameUrl;
  final double  slot;

  @override
  Widget build(BuildContext context) {
    final hasFrame = frameUrl != null && frameUrl!.trim().isNotEmpty;
    if (hasFrame) {
      // FramedAvatar draws the frame at 1.5 × size → size = slot / 1.5 so
      // the frame exactly fills the slot (nudged up a little; most frames
      // have transparent margins).
      final size = slot / 1.5 * 1.08;
      return SizedBox(
        width:  slot,
        height: slot,
        child: OverflowBox(
          maxWidth:  size * 1.5,
          maxHeight: size * 1.5,
          child: FramedAvatar(avatarUrl: avatarUrl, frameUrl: frameUrl, size: size),
        ),
      );
    }
    return Container(
      width:   slot,
      height:  slot,
      padding: const EdgeInsets.all(1.6),
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: SweepGradient(colors: [
          LbColors.goldLight, LbColors.purple, LbColors.pink, LbColors.goldLight,
        ]),
      ),
      child: LbAvatar(url: avatarUrl, size: slot - 3.2),
    );
  }
}

/// Small gold "You" pill next to the name on the pinned My Rank row.
class _YouTag extends StatelessWidget {
  const _YouTag();

  @override
  Widget build(BuildContext context) {
    final s = LbScale.of(context);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 5 * s, vertical: 1 * s),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8 * s),
        gradient: LbColors.goldGradient,
      ),
      child: Text(
        'You',
        style: TextStyle(
          color:      const Color(0xFF2A1458),
          fontSize:   10 * s,
          fontWeight: FontWeight.w900,
          height:     1.2,
        ),
      ),
    );
  }
}

/// Same-height placeholder for the pinned My Rank row while my data is
/// not available yet (the bar never disappears or changes height).
class MyRankRowSkeleton extends StatelessWidget {
  const MyRankRowSkeleton({super.key, required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    final s = LbScale.of(context);
    Widget block(double w, double h, {bool circle = false}) => Container(
          width: w, height: h,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: circle ? BoxShape.circle : BoxShape.rectangle,
            borderRadius: circle ? null : BorderRadius.circular(6 * s),
          ),
        );
    return SizedBox(
      height: height,
      child: GlassBox(
        radius:       14,
        glowAlpha:    0.38,
        glow:         LbColors.goldDeep,
        borderWidth:  1.4,
        borderColors: const [LbColors.goldLight, LbColors.purple, LbColors.goldDeep],
        fill:         const [Color(0xC0341A6B), Color(0xC4200F4A)],
        padding:      EdgeInsets.symmetric(horizontal: 8 * s),
        child: Shimmer.fromColors(
          baseColor:      const Color(0xFF3B2470),
          highlightColor: const Color(0xFF5B3A9E),
          child: Row(
            children: [
              block(30 * s, 30 * s),
              SizedBox(width: 9 * s),
              block(32 * s, 32 * s, circle: true),
              SizedBox(width: 9 * s),
              Expanded(child: Align(
                alignment: Alignment.centerLeft,
                child: block(90 * s, 12 * s),
              )),
              block(70 * s, 14 * s),
            ],
          ),
        ),
      ),
    );
  }
}

class _RankBadge extends StatelessWidget {
  const _RankBadge({required this.rank, required this.size, this.text});

  final int     rank;
  final String? text;
  final double  size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width:  size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.26),
        gradient: const LinearGradient(
          begin:  Alignment.topLeft,
          end:    Alignment.bottomRight,
          colors: [Color(0xFF6D3FE0), Color(0xFF3B1F9A)],
        ),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Text(
            text ?? '$rank',
            style: TextStyle(
              color:      Colors.white,
              fontSize:   size * 0.56,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ),
    );
  }
}

/// Small purple "Lv. 15" pill (or "12 members" for agencies).
class LevelPill extends StatelessWidget {
  const LevelPill({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final s = LbScale.of(context);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8 * s, vertical: 3 * s),
      decoration: BoxDecoration(
        color:        LbColors.levelPill,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: LbColors.purple.withValues(alpha: 0.55), width: 0.8),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          text,
          maxLines: 1,
          style: TextStyle(
            color:      Colors.white,
            fontSize:   11.5 * s,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

/// Centered purple "View More ⌄" pill (~30 dp).
class ViewMoreButton extends StatelessWidget {
  const ViewMoreButton({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = LbScale.of(context);
    return Center(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 32 * s,
          constraints: BoxConstraints(minWidth: 168 * s),
          padding: EdgeInsets.symmetric(horizontal: 24 * s),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: const LinearGradient(
              colors: [Color(0xFF6D28D9), Color(0xFF9333EA), Color(0xFF7C3AED)],
            ),
            border: Border.all(color: const Color(0xFFC4B5FD).withValues(alpha: 0.6)),
            boxShadow: [
              BoxShadow(
                color:      LbColors.purple.withValues(alpha: 0.5),
                blurRadius: 12,
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'View More',
                style: TextStyle(
                  color:      Colors.white,
                  fontSize:   14 * s,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Icon(Icons.keyboard_arrow_down_rounded,
                  color: Colors.white, size: 18 * s),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Be the Top Creator!" banner (~60 dp) with a gold border and Go Live.
class TopCreatorBanner extends StatelessWidget {
  const TopCreatorBanner({super.key, required this.onGoLive});

  final VoidCallback onGoLive;

  @override
  Widget build(BuildContext context) {
    final s = LbScale.of(context);
    return SizedBox(
      height: 60 * s,
      child: GlassBox(
        radius:       16,
        borderWidth:  1.3,
        borderColors: const [LbColors.goldLight, LbColors.purple, LbColors.goldDeep],
        fill:         const [Color(0xFF2A1252), Color(0xFF170A33)],
        glow:         LbColors.goldDeep,
        glowAlpha:    0.22,
        padding:      EdgeInsets.symmetric(horizontal: 8 * s),
        child: Row(
          children: [
            LbAsset(
              name:     LbAssets.bannerCrown,
              width:    56 * s,
              height:   46 * s,
              fallback: CrownIcon(size: 52 * s),
            ),
            SizedBox(width: 8 * s),
            Expanded(
              child: Column(
                mainAxisAlignment:  MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FittedBox(
                    fit:       BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: GoldText(
                      'Be the Top Creator!',
                      style: TextStyle(
                        fontSize:   17 * s,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  FittedBox(
                    fit:       BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Start gifting & climb the leaderboard',
                      style: TextStyle(color: Colors.white, fontSize: 12 * s),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: 6 * s),
            GestureDetector(
              onTap: onGoLive,
              child: Container(
                height:  36 * s,
                padding: EdgeInsets.fromLTRB(12 * s, 0, 8 * s, 0),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  gradient: const LinearGradient(
                    begin:  Alignment.topCenter,
                    end:    Alignment.bottomCenter,
                    colors: [Color(0xFFFFEA6B), Color(0xFFFFB800)],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color:      LbColors.goldDeep.withValues(alpha: 0.45),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Go Live',
                      style: TextStyle(
                        color:      const Color(0xFF2B1300),
                        fontSize:   15 * s,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Icon(Icons.play_arrow_rounded,
                        color: const Color(0xFF2B1300), size: 20 * s),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pinned "My Rank" bar (existing feature: shown only when the list
/// contains the current user). Compact.
class MyRankBar extends StatelessWidget {
  const MyRankBar({
    super.key,
    required this.rank,
    required this.entry,
    required this.onGoLive,
  });

  static const _topThreshold = 10;

  final int              rank;
  final LeaderboardEntry entry;
  final VoidCallback     onGoLive;

  @override
  Widget build(BuildContext context) {
    final s     = LbScale.of(context);
    final inTop = rank <= _topThreshold;
    return SizedBox(
      height: kMyRankBarHeight * s,
      child: GlassBox(
        radius:       16,
        borderColors: const [LbColors.goldLight, LbColors.purple],
        fill:         const [Color(0xFF2A1252), Color(0xFF140A2E)],
        glow:         LbColors.purple,
        glowAlpha:    0.35,
        padding:      EdgeInsets.symmetric(horizontal: 8 * s),
        child: Row(
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '$rank',
                  style: TextStyle(
                    color:      LbColors.goldLight,
                    fontSize:   16 * s,
                    fontWeight: FontWeight.w900,
                    height:     1.1,
                  ),
                ),
                Text(
                  'My Rank',
                  style: TextStyle(color: LbColors.sub, fontSize: 8.5 * s),
                ),
              ],
            ),
            SizedBox(width: 8 * s),
            LbSlotAvatar(
              avatarUrl: entry.avatarUrl,
              frameUrl:  entry.frameUrl,
              slot:      34 * s,
            ),
            SizedBox(width: 8 * s),
            Expanded(
              child: Column(
                mainAxisAlignment:  MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'You',
                        style: TextStyle(
                          color:      Colors.white,
                          fontSize:   13 * s,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(width: 5 * s),
                      Flexible(child: LevelPill(text: entry.sub)),
                    ],
                  ),
                  DiamondAmount(
                    value:  lbCompact(entry.score),
                    size:   14 * s,
                    gap:    4 * s,
                    textStyle: TextStyle(
                      color:      Colors.white,
                      fontSize:   12 * s,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            Flexible(
              child: Text(
                inTop ? "You're in the\nTop $_topThreshold!"
                      : 'Top $_topThreshold to get\nExclusive Rewards',
                textAlign: TextAlign.right,
                style: TextStyle(color: LbColors.sub, fontSize: 9.5 * s, height: 1.2),
              ),
            ),
            SizedBox(width: 6 * s),
            GestureDetector(
              onTap: onGoLive,
              child: Container(
                height:  28 * s,
                padding: EdgeInsets.symmetric(horizontal: 10 * s),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFFEA6B), Color(0xFFFFB800)],
                  ),
                ),
                child: Text(
                  'Go Live',
                  style: TextStyle(
                    color:      const Color(0xFF2B1300),
                    fontSize:   12 * s,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Loading skeleton in the same layout (podium + rows), with shimmer.
class LeaderboardSkeleton extends StatelessWidget {
  const LeaderboardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final s = LbScale.of(context);
    Widget circle(double d) => Container(
          width: d, height: d,
          decoration: const BoxDecoration(
              shape: BoxShape.circle, color: Colors.white),
        );
    Widget block(double w, double h, [double r = 12]) => Container(
          width: w, height: h,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(r),
          ),
        );

    return Shimmer.fromColors(
      baseColor:      const Color(0xFF241347),
      highlightColor: const Color(0xFF3B2470),
      child: Column(
        children: [
          SizedBox(height: 8 * s),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment:  MainAxisAlignment.spaceEvenly,
            children: [
              Column(children: [circle(60 * s), SizedBox(height: 6 * s), block(96 * s, 54 * s)]),
              Column(children: [circle(80 * s), SizedBox(height: 6 * s), block(116 * s, 76 * s)]),
              Column(children: [circle(60 * s), SizedBox(height: 6 * s), block(96 * s, 54 * s)]),
            ],
          ),
          SizedBox(height: 14 * s),
          for (var i = 0; i < 7; i++) ...[
            block(double.infinity, kLbRowHeight * s, 12),
            SizedBox(height: kLbRowGap * s),
          ],
        ],
      ),
    );
  }
}

/// Empty / error panel (error variant has a Retry button).
class LeaderboardMessage extends StatelessWidget {
  const LeaderboardMessage({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.onRetry,
  });

  final IconData      icon;
  final String        title;
  final String        message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final s = LbScale.of(context);
    return GlassBox(
      radius:  18,
      padding: EdgeInsets.all(18 * s),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: LbColors.goldLight, size: 34 * s),
          SizedBox(height: 8 * s),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color:      Colors.white,
              fontSize:   14 * s,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: 4 * s),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: LbColors.sub, fontSize: 12 * s),
          ),
          if (onRetry != null) ...[
            SizedBox(height: 12 * s),
            GestureDetector(
              onTap: onRetry,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 24 * s, vertical: 8 * s),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  gradient: LbColors.activeGradient,
                ),
                child: Text(
                  'Retry',
                  style: TextStyle(
                    color:      Colors.white,
                    fontSize:   13 * s,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
