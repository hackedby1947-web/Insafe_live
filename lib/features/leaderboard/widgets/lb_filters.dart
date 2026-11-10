import 'package:flutter/material.dart';

import '../../profile/widgets/redesign/profile_theme.dart' show CrownIcon;
import 'lb_theme.dart';

/// Today | This Week | This Month — one glass pill (~35 dp) with 3 equal
/// segments and thin dividers; the selected segment is an inset gradient pill.
class PeriodTabs extends StatelessWidget {
  const PeriodTabs({
    super.key,
    required this.labels,
    required this.selected,
    required this.onChanged,
  });

  final List<String>      labels;
  final int               selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final s = LbScale.of(context);
    final icons = <Widget Function()>[
      () => Icon(Icons.calendar_month_rounded, color: Colors.white, size: 17 * s),
      () => Icon(Icons.bar_chart_rounded, color: Colors.white, size: 17 * s),
      () => SizedBox(width: 18 * s, height: 15 * s, child: CrownIcon(size: 18 * s)),
    ];

    final children = <Widget>[];
    for (var i = 0; i < labels.length; i++) {
      final active = i == selected;
      if (i > 0) {
        children.add(Container(width: 1, height: 16 * s, color: Colors.white30));
      }
      children.add(Expanded(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap:    () => onChanged(i),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve:    Curves.easeOut,
            margin:   EdgeInsets.all(3 * s),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: active ? LbColors.activeGradient : null,
              boxShadow: active
                  ? [
                      BoxShadow(
                        color:      LbColors.pink.withValues(alpha: 0.45),
                        blurRadius: 10,
                      ),
                    ]
                  : null,
            ),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      icons[i % icons.length](),
                      SizedBox(width: 5 * s),
                      Text(
                        labels[i],
                        style: TextStyle(
                          color:      Colors.white,
                          fontSize:   14 * s,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ));
    }

    return SizedBox(
      height: 36 * s,
      child: GlassBox(
        radius: 20,
        borderColors: const [Color(0xFF7C4DDB), Color(0xFF4C2A8A)],
        fill: const [Color(0xB31E0F40), Color(0xB3150A30)],
        child: Row(children: children),
      ),
    );
  }
}

/// Gifting | Agency | Income — three equal pills (~33 dp).
class CategoryChips extends StatelessWidget {
  const CategoryChips({
    super.key,
    required this.labels,
    required this.selected,
    required this.onChanged,
  });

  final List<String>      labels;
  final int               selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final s = LbScale.of(context);
    Widget icon(int i) => switch (i) {
          0 => LbAsset(
              name:     LbAssets.gift,
              width:    17 * s,
              fallback: Icon(Icons.card_giftcard_rounded,
                  color: Colors.white, size: 17 * s),
            ),
          1 => Icon(Icons.groups_rounded, color: Colors.white, size: 18 * s),
          _ => LbDiamond(size: 17 * s),
        };

    final children = <Widget>[];
    for (var i = 0; i < labels.length; i++) {
      final active = i == selected;
      if (i > 0) children.add(SizedBox(width: 8 * s));
      children.add(Expanded(
        child: GestureDetector(
          onTap: () => onChanged(i),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            height:   34 * s,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: active
                  ? const LinearGradient(
                      colors: [Color(0xFF7C3AED), Color(0xFFA855F7), Color(0xFFC026D3)],
                    )
                  : const LinearGradient(
                      colors: [Color(0xB3221248), Color(0xB3180C36)],
                    ),
              border: Border.all(
                color: active ? const Color(0xFFD8B4FE) : LbColors.border,
              ),
              boxShadow: active
                  ? [
                      BoxShadow(
                        color:      LbColors.purple.withValues(alpha: 0.5),
                        blurRadius: 10,
                      ),
                    ]
                  : null,
            ),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      icon(i),
                      SizedBox(width: 6 * s),
                      Text(
                        labels[i],
                        style: TextStyle(
                          color:      Colors.white,
                          fontSize:   14 * s,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ));
    }
    return Row(children: children);
  }
}

/// "🏆 Ranking updates in 12h 36m | 🎁 Rewards >" bar (~36 dp).
/// [timeLeft] comes from the screen's existing live countdown.
class RankingTimerBar extends StatelessWidget {
  const RankingTimerBar({
    super.key,
    required this.timeLeft,
    required this.onRewards,
    this.showRewardsDot = false,
  });

  final Duration      timeLeft;
  final VoidCallback? onRewards;
  /// Red dot on Rewards — only when there is an unclaimed reward. No such
  /// data exists yet, so callers leave it false (hidden).
  final bool          showRewardsDot;

  static String format(Duration d) {
    if (d.isNegative) d = Duration.zero;
    final days = d.inDays;
    final h    = d.inHours % 24;
    final m    = d.inMinutes % 60;
    if (days > 0) return '${days}d ${h}h';
    if (d.inHours > 0) return '${h}h ${m}m';
    return '${m}m ${d.inSeconds % 60}s';
  }

  @override
  Widget build(BuildContext context) {
    final s = LbScale.of(context);
    return SizedBox(
      height: 38 * s,
      child: GlassBox(
        radius:  20,
        padding: EdgeInsets.fromLTRB(10 * s, 3 * s, 4 * s, 3 * s),
        child: Row(
          children: [
            LbAsset(
              name:  LbAssets.trophy,
              width: 20 * s,
              fallback: Icon(Icons.emoji_events_rounded,
                  color: LbColors.goldLight,
                  size: 19 * s,
                  shadows: const [Shadow(color: LbColors.goldDeep, blurRadius: 6)]),
            ),
            SizedBox(width: 6 * s),
            Expanded(
              child: FittedBox(
                fit:       BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: 'Ranking updates in ',
                        style: TextStyle(
                          color:      Colors.white,
                          fontSize:   13.5 * s,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      TextSpan(
                        text: format(timeLeft),
                        style: TextStyle(
                          color:      LbColors.goldLight,
                          fontSize:   14.5 * s,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Container(
              width: 1,
              height: 18 * s,
              margin: EdgeInsets.symmetric(horizontal: 7 * s),
              color: Colors.white30,
            ),
            GestureDetector(
              onTap: onRewards,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    height:  31 * s,
                    padding: EdgeInsets.fromLTRB(10 * s, 0, 4 * s, 0),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      gradient: const LinearGradient(
                        colors: [Color(0xFF7C3AED), Color(0xFFA855F7)],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color:      LbColors.purple.withValues(alpha: 0.5),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.card_giftcard_rounded,
                            color: Colors.white, size: 15 * s),
                        SizedBox(width: 4 * s),
                        Text(
                          'Rewards',
                          style: TextStyle(
                            color:      Colors.white,
                            fontSize:   13.5 * s,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded,
                            color: Colors.white, size: 17 * s),
                      ],
                    ),
                  ),
                  if (showRewardsDot)
                    Positioned(
                      top: -3, right: 0,
                      child: Container(
                        width: 9 * s, height: 9 * s,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFFFF2D55),
                          border: Border.all(color: Colors.white, width: 1.2),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
