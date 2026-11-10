import 'package:flutter/material.dart';

/// Colors / small helpers for the redesigned chat screens only (kept out
/// of the global theme on purpose).
class ChatColors {
  ChatColors._();

  static const bgTop      = Color(0xFF0D0618);
  static const bgBottom   = Color(0xFF1A0B2E);
  static const glassFill  = Color(0x6B2A1260); // translucent dark purple
  static const glassDeep  = Color(0x99180A38);
  static const border     = Color(0x807C4DDB);
  static const borderSoft = Color(0x4D8B6CF0);
  static const purple     = Color(0xFF8B5CF6);
  static const violet     = Color(0xFF7B2FF7);
  static const violetHi   = Color(0xFFA64DFF);
  static const pink       = Color(0xFFEC4899);
  static const lavender   = Color(0xFFC9B8F5);
  static const lavenderLo = Color(0xFFA996D8);
  static const online     = Color(0xFF22C55E);
  static const gold       = Color(0xFFFFC93C);
  static const goldDeep   = Color(0xFFFF9F1C);
  static const tickRead   = Color(0xFF5BE3FF);

  static const sentGradient = LinearGradient(
    begin: Alignment.topLeft,
    end:   Alignment.bottomRight,
    colors: [Color(0xFF7C3AED), Color(0xFFA855F7)],
  );
}

/// Width-based scale: `(width / 360).clamp(0.9, 1.15)`.
double chatScale(BuildContext context) =>
    (MediaQuery.sizeOf(context).width / 360).clamp(0.9, 1.15);

/// Local TextField decoration for the chat screens: switches OFF every
/// border / fill coming from the global InputDecorationTheme (which adds a
/// filled box and a gold focused border), so the surrounding pill is the
/// only visible shape. The global theme is not changed.
InputDecoration chatFieldDecoration({
  required String hint,
  required double fontSize,
  EdgeInsets contentPadding = EdgeInsets.zero,
}) {
  return InputDecoration(
    hintText:        hint,
    hintMaxLines:    1,
    hintStyle:       TextStyle(
      color:    ChatColors.lavender.withValues(alpha: 0.6),
      fontSize: fontSize,
      overflow: TextOverflow.ellipsis,
    ),
    filled:          false,
    isDense:         true,
    contentPadding:  contentPadding,
    border:          InputBorder.none,
    enabledBorder:   InputBorder.none,
    focusedBorder:   InputBorder.none,
    disabledBorder:  InputBorder.none,
    errorBorder:     InputBorder.none,
    focusedErrorBorder: InputBorder.none,
  );
}
