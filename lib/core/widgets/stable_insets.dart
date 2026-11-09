import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Keeps the safe-area insets (status / navigation bar space) steady.
///
/// Live rooms hide the system bars (immersive mode) when they open and bring
/// them back when you leave. Every switch changes MediaQuery padding, and
/// Android applies it a few frames late — in the middle of the open / close
/// animation, while Home is still on screen — so Home jumped by the bar
/// height.
///
/// Wrap a page (currently only Home, in app_router.dart) to make it remember
/// the largest bar insets seen in this app session and keep using them, so it
/// doesn't move when the bars hide or show. Live rooms are NOT wrapped: their
/// layout stays exactly as designed.
/// While the keyboard is open the real bottom padding is passed through, so
/// keyboard handling behaves exactly as before.
class StableInsets extends StatelessWidget {
  const StableInsets({super.key, required this.child});

  final Widget child;

  // App-wide memory: every page (and every live feed page) agrees on the
  // same insets, whichever moment it was first built in.
  static double _top    = 0;
  static double _bottom = 0;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);

    _top    = math.max(_top,    mq.viewPadding.top);
    _bottom = math.max(_bottom, mq.viewPadding.bottom);

    final keyboardOpen = mq.viewInsets.bottom > 0;

    return MediaQuery(
      data: mq.copyWith(
        viewPadding: mq.viewPadding.copyWith(top: _top, bottom: _bottom),
        padding: mq.padding.copyWith(
          top:    math.max(mq.padding.top, _top),
          bottom: keyboardOpen
              ? mq.padding.bottom
              : math.max(mq.padding.bottom, _bottom),
        ),
      ),
      child: child,
    );
  }
}
