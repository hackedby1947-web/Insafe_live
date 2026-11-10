import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'lb_theme.dart';

/// Full-screen background: the neon stage image (assets/images/
/// leaderboard_bg.png) placed so that the image's glowing stage sits right
/// under the podium, plus a light dark overlay for readability.
/// No blur, no tint. If the image is missing it falls back to the navy →
/// purple gradient.
class LeaderboardBackground extends StatelessWidget {
  const LeaderboardBackground({super.key, this.stageY});

  /// Y position (from the top of the screen) where the pedestals stand.
  /// The image is scaled/shifted so its stage floor lands here.
  final double? stageY;

  static const _asset = 'assets/images/leaderboard_bg.png';

  /// Source image is 1122 × 1402 (portrait).
  static const _aspect = 1122 / 1402;

  /// The stage floor in the image is at ~70 % of its height.
  static const _stageFraction = 0.70;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final dpr  = MediaQuery.devicePixelRatioOf(context);
    final y    = stageY ?? size.height * _stageFraction;

    // Height so that: image stage == y, image covers top (top <= 0) and
    // bottom (top + h >= screen height).
    var h = math.max(
      size.height,
      math.max(y / _stageFraction, (size.height - y) / (1 - _stageFraction)),
    );
    var w = h * _aspect;
    if (w < size.width) {           // very wide screens: cover the width
      w = size.width;
      h = w / _aspect;
    }
    final top  = y - _stageFraction * h;
    final left = (size.width - w) / 2;

    return RepaintBoundary(
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Fallback / base: the previous navy → purple gradient.
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin:  Alignment.topCenter,
                end:    Alignment.bottomCenter,
                colors: [LbColors.bgTop, LbColors.bgBottom, LbColors.bgTop],
                stops:  [0.0, 0.45, 1.0],
              ),
            ),
          ),
          Positioned(
            left:   left,
            top:    top,
            width:  w,
            height: h,
            child: Image.asset(
              _asset,
              fit:             BoxFit.fill, // box already has the image aspect
              gaplessPlayback: true,
              filterQuality:   FilterQuality.medium,
              cacheWidth:      math.min((w * dpr).round(), 1600),
              errorBuilder: (_, error, __) {
                // Falls back to the gradient below. Most common cause: the
                // file was added but the app wasn't fully rebuilt.
                debugPrint('[Leaderboard] background image failed: $error');
                return const SizedBox.shrink();
              },
            ),
          ),
          // Readability overlay: top ~35 %, middle ~10 %, bottom ~45 % black.
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin:  Alignment.topCenter,
                end:    Alignment.bottomCenter,
                colors: [Color(0x59000000), Color(0x1A000000), Color(0x73000000)],
                stops:  [0.0, 0.5, 1.0],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
