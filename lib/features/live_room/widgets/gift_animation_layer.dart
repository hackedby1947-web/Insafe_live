import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svga/flutter_svga.dart';

import '../../../core/models/gift_animation.dart';

/// Plays an SVGA gift animation full-screen.
/// Uses flutter_svga which has built-in caching automatically.
class GiftAnimationLayer extends StatefulWidget {
  final GiftAnimation gift;
  final VoidCallback  onComplete;

  const GiftAnimationLayer({
    super.key,
    required this.gift,
    required this.onComplete,
  });

  @override
  State<GiftAnimationLayer> createState() => _GiftAnimationLayerState();
}

class _GiftAnimationLayerState extends State<GiftAnimationLayer>
    with SingleTickerProviderStateMixin {
  SVGAAnimationController? _ctrl;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _ctrl = SVGAAnimationController(vsync: this);
    _loadSvga();
  }

  Future<void> _loadSvga() async {
    if (widget.gift.svgaUrl.isEmpty) {
      widget.onComplete();
      return;
    }

    try {
      // decodeFromURL is a simple await — no callbacks, no SVGAVideoEntity
      // flutter_svga caches automatically (no manual caching needed)
      final videoItem =
          await SVGAParser.shared.decodeFromURL(widget.gift.svgaUrl);

      if (!mounted) return;

      _ctrl!.videoItem = videoItem;

      // Play once then call onComplete
      _ctrl!.forward().whenComplete(() {
        if (mounted) widget.onComplete();
      });

      setState(() => _loaded = true);
    } catch (_) {
      // If SVGA fails, show the banner for 3 seconds then complete
      if (mounted) {
        setState(() => _loaded = true);
        Future.delayed(const Duration(seconds: 3), () {
          if (mounted) widget.onComplete();
        });
      }
    }
  }

  @override
  void dispose() {
    _ctrl?.videoItem = null;
    _ctrl?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: [
          // SVGA animation — fullscreen
          if (_loaded && _ctrl?.videoItem != null)
            Positioned.fill(
              child: SVGAImage(_ctrl!),
            ),

          // Sender banner — bottom left
          if (_loaded)
            Positioned(
              bottom: 315, // just above the chat list (chat: bottom 100, height 200)
              left:   12,
              right:  90,
              child:  Align(alignment: Alignment.centerLeft, child: _GiftBanner(gift: widget.gift)),
            ),
        ],
      ),
    );
  }
}

// ── Sender banner ──────────────────────────────────────────────────────────────

class _GiftBanner extends StatefulWidget {
  final GiftAnimation gift;
  const _GiftBanner({required this.gift});

  @override
  State<_GiftBanner> createState() => _GiftBannerState();
}

class _GiftBannerState extends State<_GiftBanner>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<Offset>   _slide;
  late Animation<double>   _fade;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 400));
    _slide = Tween<Offset>(
      begin: const Offset(-1.0, 0),
      end:   Offset.zero,
    ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeIn);
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final g = widget.gift;
    return SlideTransition(
      position: _slide,
      child: FadeTransition(
        opacity: _fade,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Dark glass pill: avatar · name · "Send <gift>" · big gift image
            Container(
              padding: const EdgeInsets.fromLTRB(4, 4, 10, 4),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(40),
                gradient: LinearGradient(colors: [
                  Colors.black.withOpacity(0.55),
                  Colors.black.withOpacity(0.25),
                ]),
                border: Border.all(color: Colors.white.withOpacity(0.18)),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Container(
                  padding: const EdgeInsets.all(1.5),
                  decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white),
                  child: CircleAvatar(
                    radius: 21,
                    backgroundImage: g.senderAvatar.isNotEmpty ? NetworkImage(g.senderAvatar) : null,
                    backgroundColor: const Color(0xFF2D1B4E),
                    child: g.senderAvatar.isEmpty
                        ? Text(g.senderName.isNotEmpty ? g.senderName[0].toUpperCase() : '?',
                            style: const TextStyle(color: Colors.white))
                        : null,
                  ),
                ),
                const SizedBox(width: 9),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 130),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(g.senderName,
                          maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white, fontSize: 14.5, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 1),
                      Text.rich(
                        TextSpan(children: [
                          const TextSpan(text: 'Send ', style: TextStyle(color: Colors.white)),
                          TextSpan(text: g.giftName, style: const TextStyle(color: Color(0xFFFFC83D))),
                        ]),
                        maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                // Big gift image
                SizedBox(
                  width: 54, height: 54,
                  child: g.giftThumbnail.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: g.giftThumbnail,
                          fit: BoxFit.contain,
                          errorWidget: (_, __, ___) =>
                              const Icon(Icons.card_giftcard, color: Color(0xFFFFD700), size: 36),
                        )
                      : const Icon(Icons.card_giftcard, color: Color(0xFFFFD700), size: 36),
                ),
              ]),
            ),
            const SizedBox(width: 8),
            // Big italic combo "x 1"
            Text.rich(
              TextSpan(children: [
                const TextSpan(text: 'x ', style: TextStyle(fontSize: 20)),
                TextSpan(text: '${g.quantity}', style: const TextStyle(fontSize: 32)),
              ]),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontStyle: FontStyle.italic,
                shadows: [Shadow(color: Colors.black54, blurRadius: 6, offset: Offset(0, 2))],
              ),
            ),
          ],
        ),
      ),
    );
  }
}