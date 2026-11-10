import 'package:flutter/material.dart';

import 'level_styles.dart';

/// Dark rounded track + gold→orange gradient fill with glow, "80%" on the
/// right. The fill animates 0 → [value] on load (800 ms, easeOut).
class ExpProgressBar extends StatelessWidget {
  const ExpProgressBar({
    super.key,
    required this.value,
    this.barHeight   = 12,
    this.percentSize = 18,
  });

  /// 0 … 1.
  final double value;
  /// Design sizes (× LvScale).
  final double barHeight;
  final double percentSize;

  @override
  Widget build(BuildContext context) {
    final s = LvScale.of(context);
    final v = value.clamp(0.0, 1.0);
    final h = barHeight * s;
    return TweenAnimationBuilder<double>(
      tween:    Tween(begin: 0, end: v),
      duration: const Duration(milliseconds: 800),
      curve:    Curves.easeOut,
      builder: (context, t, _) => Row(
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, c) => Container(
                height: h,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(h),
                  color: const Color(0xFF2B1A5C),
                  border: Border.all(color: const Color(0x334C2A9A)),
                ),
                alignment: Alignment.centerLeft,
                child: Container(
                  width: (c.maxWidth * t).clamp(t > 0 ? h : 0.0, c.maxWidth),
                  height: h,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(h),
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFFE066), LvColors.gold, LvColors.goldDeep],
                    ),
                    boxShadow: [
                      BoxShadow(color: LvColors.gold.withValues(alpha: 0.55), blurRadius: 10),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SizedBox(width: 10 * s),
          Text(
            '${(t * 100).round()}%',
            style: TextStyle(
              color:      Colors.white,
              fontSize:   percentSize * s,
              fontWeight: FontWeight.w900,
              height:     1.1,
            ),
          ),
        ],
      ),
    );
  }
}
