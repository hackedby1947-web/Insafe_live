import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Fixed-height, full-width slot reserved for a banner ad at the bottom of
/// a screen. The height is ALWAYS reserved (with or without an ad), so the
/// layout never jumps when an ad loads.
///
/// Empty for now. To show an ad later, pass it as [child], e.g.
/// `BannerAdSlot(child: BannerAdWidget())` (lib/core/widgets/
/// banner_ad_widget.dart, AdSize.banner 320×50). For a large banner
/// (320×100) use `height: BannerAdSlot.largeBannerHeight`.
class BannerAdSlot extends StatelessWidget {
  const BannerAdSlot({super.key, this.height = defaultHeight, this.child});

  /// Change this one value to resize every slot that uses the default.
  static const double defaultHeight        = 50; // standard banner
  static const double standardBannerHeight = 50;
  static const double largeBannerHeight    = 100;

  final double  height;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width:  double.infinity,
      child: DecoratedBox(
        // Debug builds only: a faint outline so the slot is visible while
        // designing. Never shown in release.
        decoration: kDebugMode
            ? BoxDecoration(
                border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                borderRadius: BorderRadius.circular(8),
              )
            : const BoxDecoration(),
        child: Center(child: child),
      ),
    );
  }
}
