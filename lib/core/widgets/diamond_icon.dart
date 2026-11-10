import 'package:flutter/material.dart';

/// The app's diamond (currency) image — assets/images/diamond.png,
/// 276 × 214 (≈1.29 : 1), cropped tight to the gem, transparent background.
///
/// [size] is the HEIGHT in logical pixels; the width follows the image
/// ratio. The image always sits in a fixed-size box, so swapping an old
/// icon / emoji for this never changes a row's height or shifts layout.
/// No tint or color filter is applied.
class DiamondIcon extends StatelessWidget {
  const DiamondIcon({super.key, required this.size});

  /// Height of the diamond (use the old icon / emoji size).
  final double size;

  static const asset  = 'assets/images/diamond.png';
  static const aspect = 276 / 214;

  /// Width of the box for a given height.
  static double widthFor(double height) => height * aspect;

  /// The gem body's visual center sits ~4 % above the image center
  /// (wide top + sparkle top-right): nudge down so the GEM — not the
  /// sparkle — centers on the text line.
  static const _centerNudge = 0.04;

  @override
  Widget build(BuildContext context) {
    final w   = widthFor(size);
    final dpr = MediaQuery.maybeDevicePixelRatioOf(context) ?? 2.0;
    final cacheW = (size * 3 * dpr).round().clamp(1, 256);
    return SizedBox(
      width:  w,
      height: size,
      child: Transform.translate(
        offset: Offset(0, size * _centerNudge),
        child: Image.asset(
          asset,
          width:           w,
          height:          size,
          fit:             BoxFit.contain,
          filterQuality:   FilterQuality.medium,
          cacheWidth:      cacheW,
          gaplessPlayback: true,
          errorBuilder: (_, __, ___) => FittedBox(
            fit: BoxFit.contain,
            child: Text('💎', style: TextStyle(fontSize: size)),
          ),
        ),
      ),
    );
  }
}

/// Diamond + amount on one line, vertically centered.
///
/// Without [width] it shrink-wraps. With [width] it becomes a fixed-width
/// column: diamond at a fixed x, the amount right-aligned (and scaled down
/// only if it would not fit).
class DiamondAmount extends StatelessWidget {
  const DiamondAmount({
    super.key,
    required this.value,
    required this.size,
    required this.textStyle,
    this.gap = 5,
    this.width,
  });

  /// Already formatted, e.g. "1.6M" or "+50".
  final String    value;
  /// Diamond height.
  final double    size;
  /// Amount text style (unchanged from the screen's previous style).
  final TextStyle textStyle;
  /// Space between diamond and amount.
  final double    gap;
  /// Fixed column width; null = shrink-wrap.
  final double?   width;

  @override
  Widget build(BuildContext context) {
    final text = Text(value, maxLines: 1, style: textStyle);
    if (width == null) {
      return Row(
        mainAxisSize:       MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [DiamondIcon(size: size), SizedBox(width: gap), text],
      );
    }
    return SizedBox(
      width: width,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          DiamondIcon(size: size),
          SizedBox(width: gap),
          Expanded(
            child: FittedBox(
              fit:       BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child:     text,
            ),
          ),
        ],
      ),
    );
  }
}
