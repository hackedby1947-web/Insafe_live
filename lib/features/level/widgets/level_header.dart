import 'package:flutter/material.dart';

import 'level_styles.dart';

/// Back button (left) · crown + "My Level" / "Grow More • Unlock More"
/// truly centered · "Level Guide" pill (right). The title block gets the
/// same reserved width on both sides, so it is centered and never runs
/// under the buttons.
class LevelHeader extends StatelessWidget {
  const LevelHeader({
    super.key,
    required this.height,
    required this.onBack,
    required this.onGuide,
  });

  final double       height;
  final VoidCallback onBack;
  final VoidCallback onGuide;

  @override
  Widget build(BuildContext context) {
    final s       = LvScale.of(context);
    final side    = 12 * s;
    final reserve = 112 * s; // ≥ widest side item (Level Guide pill ≈ 107)

    return SizedBox(
      height: height,
      child: Stack(
        children: [
          // Title block, centered on the screen.
          Positioned.fill(
            left:  reserve,
            right: reserve,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('👑', style: TextStyle(fontSize: 18 * s, height: 1.1)),
                      SizedBox(width: 6 * s),
                      Text(
                        'My Level',
                        style: TextStyle(
                          color:      Colors.white,
                          fontSize:   20 * s,
                          fontWeight: FontWeight.w900,
                          height:     1.15,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 2 * s),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'Grow More • Unlock More',
                    style: TextStyle(
                      color:      LvColors.lilac,
                      fontSize:   12 * s,
                      fontWeight: FontWeight.w500,
                      height:     1.2,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Back (round dark glass).
          Positioned(
            left: side,
            top:  0,
            bottom: 0,
            child: Center(
              child: GestureDetector(
                onTap: onBack,
                child: Container(
                  width:  36 * s,
                  height: 36 * s,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0x80241050),
                    border: Border.all(color: const Color(0x668B6CF0)),
                  ),
                  child: Icon(Icons.arrow_back_rounded, color: Colors.white, size: 20 * s),
                ),
              ),
            ),
          ),
          // Level Guide pill.
          Positioned(
            right:  side,
            top:    0,
            bottom: 0,
            child: Center(
              child: GestureDetector(
                onTap: onGuide,
                child: Container(
                  height:  32 * s,
                  padding: EdgeInsets.symmetric(horizontal: 9 * s),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20 * s),
                    color: const Color(0x80241050),
                    border: Border.all(color: LvColors.border, width: 1.2),
                    boxShadow: [
                      BoxShadow(color: LvColors.purple.withValues(alpha: 0.25), blurRadius: 10),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.help_outline_rounded, color: Colors.white, size: 16 * s),
                      SizedBox(width: 5 * s),
                      Text(
                        'Level Guide',
                        style: TextStyle(
                          color:      Colors.white,
                          fontSize:   11.5 * s,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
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
