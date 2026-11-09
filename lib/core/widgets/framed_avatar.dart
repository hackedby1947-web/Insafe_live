import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svga/flutter_svga.dart';

/// Renders a circular avatar with an optional SVGA frame centered on top.
///
/// The frame is rendered at [size * 1.5] so it surrounds the avatar.
/// The avatar is always perfectly centered — no offset.
///
/// Usage:
///   FramedAvatar(avatarUrl: user.avatarUrl, frameUrl: user.frameUrl, size: 48)
class FramedAvatar extends StatefulWidget {
  final String? avatarUrl;
  final String? frameUrl;
  final double  size;
  final Widget? badge;

  const FramedAvatar({
    super.key,
    required this.avatarUrl,
    required this.frameUrl,
    this.size  = 48,
    this.badge,
  });

  @override
  State<FramedAvatar> createState() => _FramedAvatarState();
}

class _FramedAvatarState extends State<FramedAvatar>
    with SingleTickerProviderStateMixin {
  SVGAAnimationController? _ctrl;
  bool _frameLoaded = false;

  @override
  void initState() {
    super.initState();
    if (_hasFrame) _loadFrame();
  }

  @override
  void didUpdateWidget(FramedAvatar old) {
    super.didUpdateWidget(old);
    if (old.frameUrl != widget.frameUrl) {
      _ctrl?.dispose();
      _ctrl         = null;
      _frameLoaded  = false;
      if (_hasFrame) _loadFrame();
      else setState(() {});
    }
  }

  bool get _hasFrame =>
      widget.frameUrl != null && widget.frameUrl!.isNotEmpty;

  Future<void> _loadFrame() async {
    final ctrl = SVGAAnimationController(vsync: this);
    try {
      final item = await SVGAParser.shared.decodeFromURL(widget.frameUrl!);
      if (!mounted) { ctrl.dispose(); return; }
      ctrl.videoItem = item;
      ctrl.repeat();
      _ctrl = ctrl;
      if (mounted) setState(() => _frameLoaded = true);
    } catch (_) {
      ctrl.dispose();
    }
  }

  @override
  void dispose() {
    _ctrl?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s          = widget.size;
    final frameSize  = s * 1.5; // frame renders 1.5× avatar size

    // Total widget size — frame size when frame active, avatar size otherwise
    final totalSize  = _hasFrame ? frameSize : s;

    return SizedBox(
      width:  totalSize,
      height: totalSize,
      child: Stack(
        alignment: Alignment.center, // everything centered by default
        children: [
          // ── Avatar — always perfectly centered ──────────────────────────
          CircleAvatar(
            radius:          s / 2,
            backgroundColor: const Color(0xFF2D1B4E),
            backgroundImage: widget.avatarUrl != null &&
                    widget.avatarUrl!.isNotEmpty
                ? CachedNetworkImageProvider(widget.avatarUrl!)
                : null,
            child: widget.avatarUrl == null || widget.avatarUrl!.isEmpty
                ? Icon(Icons.person, size: s * 0.5, color: Colors.white38)
                : null,
          ),

          // ── SVGA Frame — fills entire frameSize box, centered by Stack ──
          if (_hasFrame && _frameLoaded && _ctrl != null)
            SizedBox(
              width:  frameSize,
              height: frameSize,
              child:  SVGAImage(_ctrl!),
            ),

          // ── Badge (level pill, etc.) ─────────────────────────────────────
          if (widget.badge != null)
            Positioned(bottom: 0, child: widget.badge!),
        ],
      ),
    );
  }
}
