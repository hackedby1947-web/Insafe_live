import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Purely decorative floating hearts (purple / pink / blue) rising and fading
/// on the right side of the live video. No logic, no taps (IgnorePointer).
class FloatingHearts extends StatefulWidget {
  const FloatingHearts({super.key});

  @override
  State<FloatingHearts> createState() => _FloatingHeartsState();
}

class _Heart {
  final double x;        // 0..1 horizontal start
  final double drift;    // sideways sway
  final double size;
  final Color  color;
  final double start;    // ms timestamp
  final double life;     // ms
  _Heart(this.x, this.drift, this.size, this.color, this.start, this.life);
}

class _FloatingHeartsState extends State<FloatingHearts> with SingleTickerProviderStateMixin {
  static const _colors = [Color(0xFF9B3DFF), Color(0xFFFF3D8F), Color(0xFF3D7BFF), Color(0xFFFF5FB5)];

  late final AnimationController _ticker =
      AnimationController(vsync: this, duration: const Duration(days: 1))..forward();
  final _rnd    = math.Random();
  final _hearts = <_Heart>[];
  double _lastSpawn = 0;

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  double get _now => _ticker.lastElapsedDuration?.inMilliseconds.toDouble() ?? 0;

  void _tick() {
    final now = _now;
    if (now - _lastSpawn > 650 && _hearts.length < 9) {
      _lastSpawn = now;
      _hearts.add(_Heart(
        0.25 + _rnd.nextDouble() * 0.5,
        (_rnd.nextDouble() - 0.5) * 0.5,
        22 + _rnd.nextDouble() * 18,
        _colors[_rnd.nextInt(_colors.length)],
        now,
        2600 + _rnd.nextDouble() * 1400,
      ));
    }
    _hearts.removeWhere((h) => now - h.start > h.life);
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: LayoutBuilder(builder: (context, c) {
        return AnimatedBuilder(
          animation: _ticker,
          builder: (_, __) {
            _tick();
            final now = _now;
            return Stack(clipBehavior: Clip.none, children: [
              for (final h in _hearts)
                () {
                  final t = ((now - h.start) / h.life).clamp(0.0, 1.0);
                  final y = c.maxHeight * (1 - t) - h.size;
                  final x = c.maxWidth * (h.x + h.drift * math.sin(t * math.pi * 2)) - h.size / 2;
                  final opacity = t < 0.15 ? t / 0.15 : (t > 0.7 ? (1 - t) / 0.3 : 1.0);
                  final scale = 0.6 + 0.4 * math.min(1.0, t * 4);
                  return Positioned(
                    left: x, top: y,
                    child: Opacity(
                      opacity: opacity.clamp(0.0, 1.0),
                      child: Transform.scale(
                        scale: scale,
                        child: Icon(Icons.favorite_rounded, size: h.size, color: h.color,
                            shadows: [Shadow(color: h.color.withOpacity(0.7), blurRadius: 10)]),
                      ),
                    ),
                  );
                }(),
            ]);
          },
        );
      }),
    );
  }
}
