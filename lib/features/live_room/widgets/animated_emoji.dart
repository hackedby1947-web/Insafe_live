import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

/// Animated seat emojis — Google "Noto Animated Emoji" (free, CC BY 4.0),
/// played with the `lottie` package. Each emoji is a small Lottie JSON
/// (≈10–40 KB) loaded from Google's CDN and cached in memory after the
/// first use. If it can't load (offline), the normal emoji is shown instead,
/// so nothing ever breaks.
///
/// The ORDER matters: the WebSocket sends only the index. The first 16 are
/// the same as before, so older app versions still show the right emoji
/// (they ignore indexes they don't know).
class SeatEmoji {
  final String char;  // fallback / older apps
  final String code;  // Noto code point(s), e.g. 1f602
  const SeatEmoji(this.char, this.code);

  String get lottieUrl =>
      'https://fonts.gstatic.com/s/e/notoemoji/latest/$code/lottie.json';
}

const List<SeatEmoji> kSeatEmojiSet = [
  // ── original 16 (same order — do not change) ──
  SeatEmoji('❤️', '2764_fe0f'),
  SeatEmoji('😂', '1f602'),
  SeatEmoji('😍', '1f60d'),
  SeatEmoji('🔥', '1f525'),
  SeatEmoji('👏', '1f44f'),
  SeatEmoji('🎉', '1f389'),
  SeatEmoji('😮', '1f62e'),
  SeatEmoji('🤩', '1f929'),
  SeatEmoji('💯', '1f4af'),
  SeatEmoji('🥰', '1f970'),
  SeatEmoji('😎', '1f60e'),
  SeatEmoji('👋', '1f44b'),
  SeatEmoji('🙌', '1f64c'),
  SeatEmoji('💪', '1f4aa'),
  SeatEmoji('✨', '2728'),
  SeatEmoji('😭', '1f62d'),
  // ── new (add more only at the END) ──
  SeatEmoji('🥳', '1f973'),
  SeatEmoji('😘', '1f618'),
  SeatEmoji('🤣', '1f923'),
  SeatEmoji('🙏', '1f64f'),
  SeatEmoji('👍', '1f44d'),
  SeatEmoji('💖', '1f496'),
  SeatEmoji('🌹', '1f339'),
  SeatEmoji('😢', '1f622'),
];

final Map<String, SeatEmoji> _byChar = {for (final e in kSeatEmojiSet) e.char: e};

/// Shows [emoji] (a character from [kSeatEmojiSet]) animated.
class AnimatedEmoji extends StatelessWidget {
  final String emoji;
  final double size;
  final bool   repeat;

  const AnimatedEmoji(this.emoji, {super.key, this.size = 40, this.repeat = true});

  @override
  Widget build(BuildContext context) {
    final e = _byChar[emoji];
    final fallback = SizedBox(
      width: size, height: size,
      child: Center(child: Text(emoji, style: TextStyle(fontSize: size * 0.78))),
    );
    if (e == null) return fallback;

    return SizedBox(
      width: size, height: size,
      child: Lottie.network(
        e.lottieUrl,
        repeat:  repeat,
        fit:     BoxFit.contain,
        frameBuilder: (context, child, composition) =>
            composition == null ? fallback : child, // static emoji until loaded
        errorBuilder: (_, __, ___) => fallback,
      ),
    );
  }

  /// Download all animations in the background (call once when a room opens)
  /// so the first tap already plays smoothly.
  static bool _precached = false;
  static void precacheAll() {
    if (_precached) return;
    _precached = true;
    for (final e in kSeatEmojiSet) {
      NetworkLottie(e.lottieUrl).load().then((_) {}, onError: (_) {});
    }
  }
}
