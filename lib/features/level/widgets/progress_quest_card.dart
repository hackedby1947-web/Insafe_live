import 'package:flutter/material.dart';

import 'level_styles.dart';

/// Rocket · "My Progress Quest" / subtitle · gold "View Tasks →" pill.
class ProgressQuestCard extends StatelessWidget {
  const ProgressQuestCard({super.key, required this.onViewTasks});

  final VoidCallback onViewTasks;

  /// Design height at 360 × 800 (× LvScale).
  static const double height = 48;

  /// Optional rocket illustration (hidden when missing).
  /// (assets/images/rocket.png is the "Rocket" payment logo, not used.)
  static const rocketAsset = 'assets/images/level_rocket.png';

  @override
  Widget build(BuildContext context) {
    final s = LvScale.of(context);
    final rocketFallback = ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback: (r) => const LinearGradient(
        begin: Alignment.topRight,
        end:   Alignment.bottomLeft,
        colors: [Colors.white, Color(0xFFFF6B9A), Color(0xFFFFB13D)],
      ).createShader(r),
      child: Icon(Icons.rocket_launch_rounded, size: 28 * s),
    );

    return SizedBox(
      height: height * s,
      child: LvGlass(
        radius:      18,
        borderWidth: 1.4,
        glowAlpha:   0.4,
        glowBlur:    14,
        borderColors: const [Color(0xFFC084FC), LvColors.violet, Color(0xFFE879F9)],
        fill: const [Color(0xE05B21B6), Color(0xE0361379), Color(0xE04A1A96)],
        padding: EdgeInsets.symmetric(horizontal: 10 * s),
        child: Row(
          children: [
            SizedBox(
              width:  36 * s,
              height: 36 * s,
              child: Image.asset(
                rocketAsset,
                fit: BoxFit.contain,
                gaplessPlayback: true,
                errorBuilder: (_, __, ___) => Center(child: rocketFallback),
              ),
            ),
            SizedBox(width: 8 * s),
            Expanded(
              child: Column(
                mainAxisAlignment:  MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'My Progress Quest',
                      style: TextStyle(
                        color:      Colors.white,
                        fontSize:   14.5 * s,
                        fontWeight: FontWeight.w800,
                        height:     1.2,
                      ),
                    ),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Complete tasks to gain more EXP',
                      style: TextStyle(color: LvColors.lilac, fontSize: 11 * s, height: 1.2),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: 6 * s),
            GestureDetector(
              onTap: onViewTasks,
              child: Container(
                height:  30 * s,
                padding: EdgeInsets.symmetric(horizontal: 12 * s),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16 * s),
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFFE27A), Color(0xFFFFB627), Color(0xFFFF9F1C)],
                  ),
                  border: Border.all(color: const Color(0xFFFFF1B8)),
                  boxShadow: [
                    BoxShadow(color: LvColors.goldDeep.withValues(alpha: 0.5), blurRadius: 10),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'View Tasks',
                      style: TextStyle(
                        color:      const Color(0xFF3B1D00),
                        fontSize:   12.5 * s,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    SizedBox(width: 3 * s),
                    Icon(Icons.arrow_forward_rounded,
                        color: const Color(0xFF3B1D00), size: 14 * s),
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
