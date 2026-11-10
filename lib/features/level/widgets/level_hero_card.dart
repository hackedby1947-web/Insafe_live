import 'package:flutter/material.dart';

import '../../profile/widgets/redesign/profile_theme.dart' show CrownIcon;
import '../models/level_models.dart';
import 'exp_progress_bar.dart';
import 'level_styles.dart';
import 'profile_frame_avatar.dart';

/// Hero block (reference at 360 × 800, × LvScale):
///  * card 158 dp, radius 26, dark glass + gold→pink border + glow;
///  * TOP zone (≈ 62 %): badge area (backend frame + crown disc + "Lv.N"
///    ribbon, 125 × 113, rising [overflow] above the card) | Current |
///    Next;
///  * BOTTOM zone (≈ 38 %, own padding): EXP texts + progress bar. The
///    badge always ends above it.
class LevelHeroCard extends StatelessWidget {
  const LevelHeroCard({super.key, required this.info});

  final LevelInfo info;

  static const double cardHeight   = 158;
  static const double overflow     = 15;
  static const double blockHeight  = cardHeight + overflow;
  static const double frameSize    = 122;
  /// Ribbon top, from the block top (ribbon ≈ 24 → ends at 113).
  static const double ribbonTop    = 89;
  /// Width kept free for the badge (text starts after it).
  static const double badgeReserve = 142;

  @override
  Widget build(BuildContext context) {
    final s     = LvScale.of(context);
    final tier  = info.currentTier;
    final next  = info.nextTier;
    final frame = frameSize * s;

    final card = LvGlass(
      radius:      26,
      borderWidth: 1.5,
      glow:        const Color(0xFFB45CF6),
      glowAlpha:   0.40,
      glowBlur:    16,
      borderColors: const [
        Color(0xFFFFC93C), Color(0xFFFF5DA2), Color(0xFF8B5CF6), Color(0xFFFFC93C),
      ],
      fill: const [Color(0xE0200E4A), Color(0xE01A0B3D), Color(0xE0140830)],
      child: Column(
        children: [
          // TOP zone.
          Padding(
            padding: EdgeInsets.fromLTRB(12 * s, 12 * s, 12 * s, 0),
            child: SizedBox(
              height: 86 * s,
              child: Row(
                children: [
                  SizedBox(width: badgeReserve * s),
                  Expanded(
                    child: _LevelColumn(
                      top: LvPill(
                        label:    'Current Level',
                        color:    LvColors.violet,
                        fontSize: 11.5,
                        padding:  EdgeInsets.symmetric(horizontal: 10 * s, vertical: 4 * s),
                      ),
                      level: info.level,
                      big:   true,
                      tier:  tier,
                    ),
                  ),
                  Container(
                    width:  1,
                    margin: EdgeInsets.symmetric(horizontal: 6 * s, vertical: 4 * s),
                    color:  Colors.white.withValues(alpha: 0.18),
                  ),
                  Expanded(
                    child: _LevelColumn(
                      top: Text(
                        info.isMax ? 'Top Level' : 'Next Level',
                        style: TextStyle(color: LvColors.muted, fontSize: 12 * s),
                      ),
                      level: info.isMax ? info.level : info.nextLevel,
                      big:   false,
                      tier:  info.isMax ? tier : next,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Spacer(),
          // BOTTOM zone (own padding).
          Padding(
            padding: EdgeInsets.fromLTRB(14 * s, 0, 14 * s, 12 * s),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          info.isMax
                              ? '${formatExp(info.expInto)} EXP'
                              : '${formatExp(info.expInto)} / ${formatExp(info.expFor)} EXP',
                          style: TextStyle(
                            color: Colors.white, fontSize: 12 * s, fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 8 * s),
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          info.isMax
                              ? 'MAX LEVEL'
                              : '${formatExp(info.expLeft)} EXP to next level',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.72), fontSize: 11 * s,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 7 * s),
                ExpProgressBar(value: info.isMax ? 1 : info.progress, barHeight: 13),
              ],
            ),
          ),
        ],
      ),
    );

    return SizedBox(
      height: blockHeight * s,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(top: overflow * s, child: card),
          // Badge: backend frame + crown disc on top of its hole.
          Positioned(
            left:   10 * s,
            top:    0,
            width:  frame,
            height: frame,
            child: ProfileFrameAvatar(
              frameUrl:   tier?.frameUrl,
              size:       frame,
              ringColor:  LvColors.gold,
              hole:       const _CrownDisc(),
              holeOnTop:  true,
              holeScale:  0.44,
              holeOffset: const Offset(0, -0.02),
            ),
          ),
          // "Lv.N" ribbon (ends above the EXP row).
          Positioned(
            left:  10 * s,
            width: frame,
            top:   ribbonTop * s,
            child: Center(
              child: LvLevelBadge(text: 'Lv.${info.level}', fontSize: 16 * s),
            ),
          ),
        ],
      ),
    );
  }
}

/// Dark purple disc (#4B1FA8 → #1A0B3D) with a small golden crown.
class _CrownDisc extends StatelessWidget {
  const _CrownDisc();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final d = c.maxWidth;
        return Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              begin:  Alignment.topCenter,
              end:    Alignment.bottomCenter,
              colors: [Color(0xFF4B1FA8), Color(0xFF1A0B3D)],
            ),
            border: Border.all(color: const Color(0x66B98BFF), width: 1),
            boxShadow: [
              BoxShadow(color: LvColors.purple.withValues(alpha: 0.5), blurRadius: d * 0.12),
            ],
          ),
          child: CrownIcon(size: d * 0.5),
        );
      },
    );
  }
}

class _LevelColumn extends StatelessWidget {
  const _LevelColumn({
    required this.top,
    required this.level,
    required this.big,
    required this.tier,
  });

  final Widget     top;
  final int        level;
  final bool       big;
  final LevelTier? tier;

  @override
  Widget build(BuildContext context) {
    final s = LvScale.of(context);
    final t = tier;
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        SizedBox(height: 24 * s, child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: top))),
        SizedBox(
          height: 30 * s,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              'Level $level',
              style: TextStyle(
                color:      Colors.white,
                fontSize:   (big ? 23 : 21) * s,
                fontWeight: FontWeight.w900,
                height:     1.15,
              ),
            ),
          ),
        ),
        SizedBox(
          height: 26 * s,
          child: t == null
              ? null
              : FittedBox(
                  fit: BoxFit.scaleDown,
                  child: LvPill(
                    label:    t.name,
                    color:    t.color,
                    fontSize: 12,
                    leading:  LvTierIcon(tier: t, size: 15 * s),
                    padding:  EdgeInsets.symmetric(horizontal: 12 * s, vertical: 4 * s),
                  ),
                ),
        ),
      ],
    );
  }
}
