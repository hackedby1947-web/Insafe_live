import 'package:flutter/material.dart';

import 'chat_colors.dart';

/// A glossy speech bubble built from widgets: gradient body, top
/// highlight, soft shadow, small tail (bottom-left or bottom-right) and
/// three white dots.
class GlossyChatBubble extends StatelessWidget {
  const GlossyChatBubble({
    super.key,
    required this.width,
    required this.height,
    this.colors   = const [Color(0xFF8B5CF6), Color(0xFF6D28D9)],
    this.tailLeft = true,
    this.radius,
    this.glow     = true,
  });

  final double      width;
  final double      height;
  final List<Color> colors;
  final bool        tailLeft;
  final double?     radius;
  final bool        glow;

  @override
  Widget build(BuildContext context) {
    final r    = radius ?? height * 0.36;
    final tail = height * 0.28;
    final dot  = height * 0.16;
    return SizedBox(
      width:  width,
      height: height + tail * 0.75,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Tail.
          Positioned(
            left:   tailLeft ? width * 0.16 : null,
            right:  tailLeft ? null : width * 0.16,
            top:    height - tail * 0.35,
            child: CustomPaint(
              size: Size(tail, tail),
              painter: _TailPainter(color: colors.last, flip: !tailLeft),
            ),
          ),
          // Body.
          Container(
            width:  width,
            height: height,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(r),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end:   Alignment.bottomRight,
                colors: colors,
              ),
              border: Border.all(color: Colors.white.withValues(alpha: 0.25), width: 1),
              boxShadow: [
                if (glow)
                  BoxShadow(color: colors.first.withValues(alpha: 0.55), blurRadius: height * 0.35),
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.35),
                  blurRadius: height * 0.15,
                  offset: Offset(0, height * 0.08),
                ),
              ],
            ),
            child: Stack(
              children: [
                // Glossy highlight on the top part.
                Positioned(
                  left: 1, right: 1, top: 1,
                  height: height * 0.42,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.vertical(top: Radius.circular(r - 1)),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end:   Alignment.bottomCenter,
                        colors: [
                          Colors.white.withValues(alpha: 0.30),
                          Colors.white.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ),
                // Three dots.
                Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < 3; i++) ...[
                        if (i > 0) SizedBox(width: dot * 0.55),
                        Container(
                          width:  dot,
                          height: dot,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: 0.92),
                            boxShadow: [
                              BoxShadow(color: Colors.white.withValues(alpha: 0.4), blurRadius: dot * 0.5),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TailPainter extends CustomPainter {
  _TailPainter({required this.color, required this.flip});

  final Color color;
  final bool  flip;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final path = Path();
    if (!flip) {
      path
        ..moveTo(0, 0)
        ..lineTo(w, 0)
        ..quadraticBezierTo(w * 0.35, h * 0.35, w * 0.05, h)
        ..quadraticBezierTo(w * 0.25, h * 0.45, 0, 0)
        ..close();
    } else {
      path
        ..moveTo(w, 0)
        ..lineTo(0, 0)
        ..quadraticBezierTo(w * 0.65, h * 0.35, w * 0.95, h)
        ..quadraticBezierTo(w * 0.75, h * 0.45, w, 0)
        ..close();
    }
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_TailPainter old) => old.color != color || old.flip != flip;
}

/// Header icon (~56 dp): glossy purple speech bubble with three dots, a
/// small purple badge on the top-right and a soft purple glow.
class ChatHeaderIcon extends StatelessWidget {
  const ChatHeaderIcon({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    final badge = size * 0.2;
    return SizedBox(
      width:  size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            top:  size * 0.08,
            child: GlossyChatBubble(
              width:  size * 0.95,
              height: size * 0.68,
              radius: size * 0.36 * 0.68 * 1.6,
              colors: const [Color(0xFF8B5CF6), Color(0xFF6D28D9)],
            ),
          ),
          Positioned(
            right: size * 0.0,
            top:   size * 0.02,
            child: Container(
              width:  badge,
              height: badge,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: [Color(0xFFC084FC), Color(0xFF9333EA)],
                ),
                border: Border.all(color: const Color(0xFF1A0B2E), width: 1.5),
                boxShadow: [
                  BoxShadow(color: ChatColors.violetHi.withValues(alpha: 0.7), blurRadius: 6),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Widget-only illustration: two overlapping 3D-looking chat bubbles inside
/// a thin glowing ring, on a flat gradient podium, with a few small purple
/// orbs. Floats gently (3 s up/down).
class ChatBubblesIllustration extends StatefulWidget {
  const ChatBubblesIllustration({super.key, required this.width});

  final double width;

  /// Height for a given width.
  static double heightFor(double width) => width * 0.78;

  @override
  State<ChatBubblesIllustration> createState() => _ChatBubblesIllustrationState();
}

class _ChatBubblesIllustrationState extends State<ChatBubblesIllustration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync:    this,
    duration: const Duration(seconds: 3),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.width;
    final h = ChatBubblesIllustration.heightFor(w);

    Widget orb(double d) => Container(
          width: d, height: d,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const RadialGradient(
              center: Alignment(-0.3, -0.3),
              colors: [Color(0xFFB794FF), Color(0xFF5B21B6)],
            ),
            boxShadow: [
              BoxShadow(color: ChatColors.violetHi.withValues(alpha: 0.6), blurRadius: d * 0.8),
            ],
          ),
        );

    return RepaintBoundary(
      child: SizedBox(
        width:  w,
        height: h,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            // Podium (static).
            Positioned(
              bottom: 0,
              child: CustomPaint(
                size: Size(w * 0.68, h * 0.2),
                painter: _PodiumPainter(),
              ),
            ),
            // Floating part.
            AnimatedBuilder(
              animation: _c,
              builder: (_, child) => Transform.translate(
                offset: Offset(0, -h * 0.025 + h * 0.05 * Curves.easeInOut.transform(_c.value)),
                child: child,
              ),
              child: SizedBox(
                width:  w,
                height: h,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // Thin glowing ring (ellipse) around the bubbles.
                    Positioned(
                      left: w * 0.06, right: w * 0.06,
                      top:  h * 0.30, height: h * 0.34,
                      child: const CustomPaint(painter: _RingPainter()),
                    ),
                    Positioned(
                      left: w * 0.20, top: h * 0.10,
                      child: GlossyChatBubble(
                        width: w * 0.42, height: w * 0.27,
                        colors: const [Color(0xFF9D6BFF), Color(0xFF5B21B6)],
                      ),
                    ),
                    Positioned(
                      left: w * 0.48, top: h * 0.32,
                      child: GlossyChatBubble(
                        width: w * 0.30, height: w * 0.19,
                        tailLeft: false,
                        colors: const [Color(0xFF8B5CF6), Color(0xFF6D28D9)],
                      ),
                    ),
                    Positioned(left: w * 0.12, top: h * 0.26, child: orb(w * 0.04)),
                    Positioned(right: w * 0.12, top: h * 0.06, child: orb(w * 0.035)),
                    Positioned(left: w * 0.18, top: h * 0.56, child: orb(w * 0.055)),
                    Positioned(right: w * 0.1, top: h * 0.58, child: orb(w * 0.022)),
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

class _RingPainter extends CustomPainter {
  const _RingPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawOval(
      rect,
      Paint()
        ..color = const Color(0x66B794FF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawOval(
      rect,
      Paint()
        ..shader = const SweepGradient(colors: [
          Color(0x00B794FF), Color(0xCCE9D5FF), Color(0x33B794FF), Color(0xCCE9D5FF), Color(0x00B794FF),
        ]).createShader(rect)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
    );
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) => false;
}

class _PodiumPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final top    = Rect.fromLTWH(0, 0, w, h * 0.62);
    final bottom = Rect.fromLTWH(0, h * 0.30, w, h * 0.62);
    // Glow under the podium.
    canvas.drawOval(
      bottom.inflate(w * 0.06),
      Paint()
        ..color = const Color(0x557B2FF7)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
    );
    // Side.
    canvas.drawRect(
      Rect.fromLTWH(0, top.center.dy, w, bottom.center.dy - top.center.dy),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end:   Alignment.bottomCenter,
          colors: [Color(0xFF5B2AB8), Color(0xFF2A1260)],
        ).createShader(Rect.fromLTWH(0, top.center.dy, w, h)),
    );
    canvas.drawOval(
      bottom,
      Paint()..color = const Color(0xFF2A1260),
    );
    // Top face.
    canvas.drawOval(
      top,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xFF8B5CF6), Color(0xFF4C1D95)],
        ).createShader(top),
    );
    canvas.drawOval(
      top.deflate(w * 0.06),
      Paint()
        ..color = const Color(0x55E9D5FF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
  }

  @override
  bool shouldRepaint(_PodiumPainter oldDelegate) => false;
}
