import 'package:flutter/material.dart';
import 'package:flutter_svga/flutter_svga.dart';

import '../../../core/widgets/framed_avatar.dart';
import 'level_styles.dart';

/// A level frame from the backend (animated SVGA, `frame_svga`), drawn in a
/// fixed [size] × [size] box with BoxFit.contain (never stretched).
///
/// Rendering is the same as the rest of the app:
///  * no [imageUrl] → the frame alone, loaded exactly like the old Level
///    screen's badge (`SVGAParser.shared.decodeFromURL` → `SVGAImage`;
///    flutter_svga caches the file on disk). The frame's own artwork fills
///    the middle, as before.
///  * with [imageUrl] → the shared [FramedAvatar] (user photo + frame).
/// While loading, without a URL, or on error: a glowing ring of the same
/// size (no layout jump). [dim] = locked: desaturated + dimmed, like the
/// old screen.
class ProfileFrameAvatar extends StatefulWidget {
  const ProfileFrameAvatar({
    super.key,
    required this.frameUrl,
    required this.size,
    this.imageUrl,
    this.dim       = false,
    this.ringColor = LvColors.gold,
    this.hole,
    this.holeScale  = 0.5,
    this.holeOffset = Offset.zero,
    this.holeOnTop  = false,
  });

  /// Optional content centered in the frame's hole ([holeScale] × size,
  /// moved by [holeOffset] × size), e.g. the crown disc in the hero badge.
  final Widget? hole;
  final double  holeScale;
  final Offset  holeOffset;
  /// Draw [hole] above the frame (so the frame's inner glow can't wash it
  /// out). Keep [holeScale] smaller than the ring's opening.
  final bool    holeOnTop;

  final String? frameUrl;
  final double  size;
  final String? imageUrl;
  final bool    dim;
  final Color   ringColor;

  @override
  State<ProfileFrameAvatar> createState() => _ProfileFrameAvatarState();
}

class _ProfileFrameAvatarState extends State<ProfileFrameAvatar>
    with SingleTickerProviderStateMixin {
  SVGAAnimationController? _ctrl;

  // Same locked-frame filter as the old Level screen.
  static const _lockedFilter = ColorFilter.matrix(<double>[
    0.62, 0.30, 0.08, 0, 0,
    0.22, 0.70, 0.08, 0, 0,
    0.22, 0.30, 0.48, 0, 0,
    0,    0,    0,    0.88, 0,
  ]);

  String? get _url {
    final u = widget.frameUrl?.trim();
    return (u == null || u.isEmpty) ? null : u;
  }

  bool get _withPhoto => widget.imageUrl != null;

  @override
  void initState() {
    super.initState();
    if (!_withPhoto && _url != null) _load(_url!);
  }

  @override
  void didUpdateWidget(covariant ProfileFrameAvatar old) {
    super.didUpdateWidget(old);
    if (old.frameUrl != widget.frameUrl || old.imageUrl != widget.imageUrl) {
      _ctrl?.dispose();
      _ctrl = null;
      if (!_withPhoto && _url != null) _load(_url!);
      setState(() {});
    }
  }

  // Same loading as the old screen's _LevelBadge.
  Future<void> _load(String url) async {
    final ctrl = SVGAAnimationController(vsync: this);
    try {
      final item = await SVGAParser.shared.decodeFromURL(url);
      if (!mounted || url != _url) {
        ctrl.dispose();
        return;
      }
      ctrl.videoItem = item;
      ctrl.repeat();
      setState(() => _ctrl = ctrl);
    } catch (_) {
      ctrl.dispose(); // error → the ring stays
    }
  }

  @override
  void dispose() {
    _ctrl?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;

    final Widget child;
    if (_withPhoto) {
      // Shared widget: photo at size / 1.5, frame at 1.5 × photo = size.
      child = FramedAvatar(
        avatarUrl: widget.imageUrl,
        frameUrl:  _url,
        size:      size / 1.5,
      );
    } else if (_ctrl != null) {
      final frame = SVGAImage(_ctrl!, fit: BoxFit.contain);
      child = RepaintBoundary(
        child: widget.dim
            ? ColorFiltered(colorFilter: _lockedFilter, child: frame)
            : frame,
      );
    } else {
      child = CustomPaint(
        painter: _RingPainter(
          color: widget.dim ? Colors.white38 : widget.ringColor,
          inner: size * widget.holeScale * 0.53,
        ),
      );
    }

    // Frame / ring fill the whole box; FramedAvatar sizes itself → center it.
    final framed = _withPhoto ? Center(child: child) : child;
    final hole = widget.hole == null
        ? null
        : Center(
            child: Transform.translate(
              offset: widget.holeOffset * size,
              child: SizedBox.square(
                dimension: size * widget.holeScale,
                child: widget.hole,
              ),
            ),
          );
    return SizedBox(
      width:  size,
      height: size,
      child: hole == null
          ? framed
          : Stack(
              fit: StackFit.expand,
              children: widget.holeOnTop ? [framed, hole] : [hole, framed],
            ),
    );
  }
}

/// Placeholder / fallback: glowing double ring.
class _RingPainter extends CustomPainter {
  _RingPainter({required this.color, required this.inner});

  final Color  color;
  final double inner;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final w = inner * 0.16;
    final r = inner + w / 2;
    canvas.drawCircle(
      c, r,
      Paint()
        ..color = color.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 1.8
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawCircle(
      c, r,
      Paint()
        ..shader = SweepGradient(colors: [
          color, Colors.white, color, color.withValues(alpha: 0.6), color,
        ]).createShader(Rect.fromCircle(center: c, radius: r))
        ..style = PaintingStyle.stroke
        ..strokeWidth = w,
    );
    canvas.drawCircle(
      c, r + w * 1.1,
      Paint()
        ..color = color.withValues(alpha: 0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.3,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.color != color || old.inner != inner;
}
