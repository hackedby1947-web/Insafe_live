import 'package:flutter/material.dart';

import '../models/level_models.dart';
import 'level_styles.dart';
import 'profile_frame_avatar.dart';

/// One tier row with that tier's own backend frame (reference sizes at
/// 360 × 800, × LvScale):
///  * current: 77 dp, green gradient + glowing green border, "Current" tag
///    on the top edge over the frame/text boundary, purple orb in the
///    frame hole, gold circled arrow;
///  * others: 69 dp, dark purple glass (≈ 85 %) + thin purple border, range
///    text top-right, round dark chevron; locked frames dimmed + lock.
/// Left: a fixed 120 dp zone with the frame centered → the text column
/// starts at the same x (≈ 38 % of the card) in every card. Everything is
/// inside the card (clipped to its radius).
class LevelTierCard extends StatelessWidget {
  const LevelTierCard({
    super.key,
    required this.tier,
    required this.status,
    required this.title,
    required this.badge,
    this.onTap,
  });

  final LevelTier     tier;
  final TierStatus    status;
  /// "Level 7" (current: the user's level) or "Level 2" (tier number).
  final String        title;
  /// "Lv.7" / "Lv.20" under the frame.
  final String        badge;
  final VoidCallback? onTap;

  static const double currentCardHeight = 77;
  static const double cardHeight        = 69;
  /// The "Current" tag sits on the card's top edge and rises this much.
  static const double tagRise           = 7;
  static const double leftZone          = 120;

  /// Total block height (current includes the tag rise).
  static double blockHeight(bool current) =>
      current ? currentCardHeight + tagRise : cardHeight;

  /// Soft lavender used for every tier name (the current one is green).
  static const _tierText = Color(0xFFD8CCF5);

  @override
  Widget build(BuildContext context) {
    final s       = LvScale.of(context);
    final current = status == TierStatus.current;
    final locked  = status == TierStatus.locked;
    final cardH   = (current ? currentCardHeight : cardHeight) * s;
    final frame   = (current ? 68 : 62) * s;
    const radius  = 20.0;

    final glass = LvGlass(
      radius:      radius,
      borderWidth: current ? 1.6 : 1.1,
      glow:        current ? LvColors.greenLight : LvColors.purple,
      glowAlpha:   current ? 0.55 : 0.16,
      glowBlur:    current ? 16 : 8,
      borderColors: current
          ? const [Color(0xFF86EFAC), LvColors.green, Color(0xFF4ADE80)]
          : const [Color(0xFF8B6CF0), Color(0xFF4C2A9A), Color(0xFF6D4BC4)],
      fill: current
          ? const [Color(0xE0147A45), Color(0xE00E5236), Color(0xE00C3A3F)]
          : const [Color(0xD9261254), Color(0xD9160A36)],
      child: const SizedBox.expand(),
    );

    // Fixed left zone: frame (+ lock) + "Lv.XX" ribbon, vertically centered.
    final frameZone = SizedBox(
      width: leftZone * s,
      child: Center(
        child: SizedBox(
          width:  frame,
          height: frame,
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              ProfileFrameAvatar(
                frameUrl:   tier.frameUrl,
                size:       frame,
                dim:        locked,
                ringColor:  current ? LvColors.gold : tier.color,
                hole:       current ? const _Disc() : null,
                holeOnTop:  true,
                holeScale:  0.42,
                holeOffset: const Offset(0, -0.02),
              ),
              if (locked)
                Positioned(
                  top:   0,
                  right: -2 * s,
                  child: Container(
                    padding: EdgeInsets.all(2.5 * s),
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(0xE00E0622),
                    ),
                    child: Icon(Icons.lock_rounded, color: Colors.white, size: 11 * s),
                  ),
                ),
              Positioned(
                bottom: -1 * s,
                child: LvLevelBadge(text: badge, fontSize: 11 * s),
              ),
            ],
          ),
        ),
      ),
    );

    final texts = Column(
      mainAxisAlignment:  MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color:      Colors.white,
                  fontSize:   18 * s,
                  fontWeight: FontWeight.w800,
                  height:     1.15,
                ),
              ),
            ),
            if (!current)
              Text(
                tier.rangeLabel,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.75), fontSize: 12 * s,
                ),
              ),
          ],
        ),
        SizedBox(height: 2 * s),
        Row(
          children: [
            LvTierIcon(tier: tier, size: 13 * s),
            SizedBox(width: 5 * s),
            Flexible(
              child: Text(
                tier.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color:      current ? LvColors.greenLight : _tierText,
                  fontSize:   12.5 * s,
                  fontWeight: FontWeight.w600,
                  height:     1.2,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: 5 * s),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (locked)
                LvPill(
                  label:    'Locked',
                  color:    LvColors.grey,
                  filled:   false,
                  fontSize: 10.5,
                  padding:  EdgeInsets.symmetric(horizontal: 9 * s, vertical: 2.5 * s),
                  leading:  Icon(Icons.lock_rounded, color: Colors.white70, size: 11 * s),
                )
              else
                LvPill(
                  label:    'Unlocked',
                  color:    LvColors.green,
                  fontSize: 10.5,
                  padding:  EdgeInsets.symmetric(horizontal: 9 * s, vertical: 2.5 * s),
                  leading:  Icon(Icons.check_circle_rounded,
                      color: LvColors.greenLight, size: 12 * s),
                ),
              if (tier.hasAnimatedFrame) ...[
                SizedBox(width: 6 * s),
                LvPill(
                  label:    'Animated Frame',
                  color:    LvColors.purple,
                  fontSize: 10.5,
                  padding:  EdgeInsets.symmetric(horizontal: 9 * s, vertical: 2.5 * s),
                  leading:  Icon(Icons.play_circle_fill_rounded,
                      color: const Color(0xFFC084FC), size: 12 * s),
                ),
              ],
            ],
          ),
        ),
      ],
    );

    final arrowSize = 30 * s;
    final arrow = Container(
      width:  arrowSize,
      height: arrowSize,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: current ? const Color(0x55000000) : const Color(0x66140A30),
        border: Border.all(
          color: current ? LvColors.gold : const Color(0x33FFFFFF),
          width: current ? 1.8 : 1,
        ),
        boxShadow: current
            ? [BoxShadow(color: LvColors.gold.withValues(alpha: 0.5), blurRadius: 8)]
            : null,
      ),
      child: Icon(Icons.chevron_right_rounded,
          color: current ? LvColors.gold : Colors.white, size: 21 * s),
    );

    final content = Padding(
      // Current: extra top padding so the title sits clearly below the tag.
      padding: EdgeInsets.fromLTRB(0, (current ? 8 : 3) * s, 12 * s, 3 * s),
      child: Row(
        children: [
          frameZone,
          SizedBox(width: 6 * s),
          Expanded(child: texts),
          SizedBox(width: 8 * s),
          arrow,
        ],
      ),
    );

    final card = SizedBox(
      height: cardH,
      child: Stack(
        children: [
          // Glass + glow (outside); content clipped to the card.
          Positioned.fill(child: glass),
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(radius),
              child: content,
            ),
          ),
        ],
      ),
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        height: blockHeight(current) * s,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(left: 0, right: 0, bottom: 0, child: card),
            if (current)
              // On the top edge, ending at the frame/text boundary (the
              // title starts right after it, so they never overlap).
              Positioned(
                top:   0,
                left:  0,
                width: (leftZone + 4) * s,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 12 * s, vertical: 2 * s),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10 * s),
                    gradient: const LinearGradient(
                        colors: [Color(0xFF4ADE80), Color(0xFF16A34A)]),
                    boxShadow: [
                      BoxShadow(color: LvColors.green.withValues(alpha: 0.6), blurRadius: 8),
                    ],
                  ),
                  child: Text(
                    'Current',
                    style: TextStyle(
                      color:      const Color(0xFF052E16),
                      fontSize:   12 * s,
                      fontWeight: FontWeight.w900,
                      height:     1.2,
                    ),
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

/// Purple orb in the current tier's frame hole.
class _Disc extends StatelessWidget {
  const _Disc();

  @override
  Widget build(BuildContext context) => const DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            center: Alignment(-0.2, -0.3),
            colors: [Color(0xFF6D3FE0), Color(0xFF2A0F6B), Color(0xFF14072F)],
          ),
        ),
      );
}
