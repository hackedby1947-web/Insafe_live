import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Shopping-only colors / helpers (the global theme is not touched).
class ShopColors {
  ShopColors._();

  static const bgTop     = Color(0xFF0D0618);
  static const bgBottom  = Color(0xFF1A0B2E);
  static const card      = Color(0xB31E1035);
  static const cardDeep  = Color(0xCC160A2C);
  static const border    = Color(0x807C4DDB);
  static const borderLo  = Color(0x4D8B6CF0);
  static const purple    = Color(0xFF8B5CF6);
  static const violet    = Color(0xFF7C3AED);
  static const violetHi  = Color(0xFFA855F7);
  static const pink      = Color(0xFFEC4899);
  static const lavender  = Color(0xFFC9B8F5);
  static const muted     = Color(0xFF9F8FC9);
  static const gold      = Color(0xFFFFC93C);
  static const green     = Color(0xFF22C55E);
  static const red       = Color(0xFFEF4444);

  static const primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end:   Alignment.bottomRight,
    colors: [Color(0xFF7C3AED), Color(0xFFC026D3), Color(0xFFEC4899)],
  );
}

/// Width-based scale (360 dp design).
double shopScale(BuildContext context) =>
    (MediaQuery.sizeOf(context).width / 360).clamp(0.9, 1.15);

final _taka = NumberFormat('#,##0', 'en_US');

/// 1250 → "৳1,250".
String formatTaka(num amount) => '৳${_taka.format(amount)}';

/// Local TextField decoration: switches off the global theme's filled box
/// and borders so only the shopping field shape shows.
InputDecoration shopFieldDecoration({
  required String hint,
  IconData? icon,
  String? prefixText,
}) {
  OutlineInputBorder b(Color c, [double w = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: c, width: w),
      );
  return InputDecoration(
    hintText:   hint,
    hintStyle:  TextStyle(color: ShopColors.lavender.withValues(alpha: 0.55), fontSize: 14),
    prefixIcon: icon == null ? null : Icon(icon, color: ShopColors.lavender, size: 20),
    prefixText: prefixText,
    prefixStyle: const TextStyle(color: Colors.white, fontSize: 14),
    filled:     true,
    fillColor:  const Color(0x592A1260),
    isDense:    true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    border:             b(ShopColors.borderLo),
    enabledBorder:      b(ShopColors.borderLo),
    focusedBorder:      b(ShopColors.violetHi, 1.4),
    errorBorder:        b(ShopColors.red),
    focusedErrorBorder: b(ShopColors.red, 1.4),
    disabledBorder:     b(ShopColors.borderLo),
    errorStyle: const TextStyle(color: Color(0xFFFF8A8A), fontSize: 12),
  );
}
