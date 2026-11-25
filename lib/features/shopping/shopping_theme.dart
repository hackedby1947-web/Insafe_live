import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

/// Shopping-only LIGHT palette (the app's global dark theme is not touched).
class ShopColors {
  ShopColors._();

  // Page
  static const bgTop     = Color(0xFFF7F4FF);
  static const bgBottom  = Color(0xFFFFFFFF);
  static const card      = Colors.white;
  static const line      = Color(0xFFECE6FA);

  // Brand
  static const headerA   = Color(0xFF2A0B6B);
  static const headerB   = Color(0xFF5B21B6);
  static const purple    = Color(0xFF4C1DB8); // price
  static const violet    = Color(0xFF5B21B6);
  static const violetBtn = Color(0xFF4C1DCC);
  static const accent    = Color(0xFF6D28D9);
  static const magenta   = Color(0xFFC026D3);
  static const lilac     = Color(0xFFEDE7FE);

  // Text
  static const ink       = Color(0xFF1E1537);
  static const text      = Color(0xFF3A3150);
  static const muted     = Color(0xFF8A82A3);

  // Status
  static const yellow    = Color(0xFFFFD21F);
  static const star      = Color(0xFFF5B301);
  static const red       = Color(0xFFE11D2E);
  static const green     = Color(0xFF22C55E);
  static const teal      = Color(0xFF0D9488);

  static const header = LinearGradient(
    begin: Alignment.topLeft, end: Alignment.bottomRight,
    colors: [headerA, headerB],
  );
  static const banner = LinearGradient(
    begin: Alignment.topLeft, end: Alignment.bottomRight,
    colors: [accent, magenta],
  );
  static const button = LinearGradient(
    begin: Alignment.centerLeft, end: Alignment.centerRight,
    colors: [violetBtn, violet],
  );
  static const deliveryCard = LinearGradient(
    begin: Alignment.topLeft, end: Alignment.bottomRight,
    colors: [Color(0xFF6D28D9), Color(0xFF8B5CF6)],
  );
  static const secureCard = LinearGradient(
    begin: Alignment.topLeft, end: Alignment.bottomRight,
    colors: [green, teal],
  );

  static List<BoxShadow> softShadow([double a = 0.10]) => [
        BoxShadow(
          color: const Color(0xFF5B21B6).withValues(alpha: a),
          blurRadius: 16, offset: const Offset(0, 6),
        ),
      ];
}

/// Width-based scale (360 dp design), clamped 0.9–1.15.
double shopScale(BuildContext context) =>
    (MediaQuery.sizeOf(context).width / 360).clamp(0.9, 1.15);

final _taka = NumberFormat('#,##0', 'en_US');

/// 1399 → "৳1,399".
String formatTaka(num amount) => '৳${_taka.format(amount)}';

/// 2500 → "2.5k" (review counts).
String compactK(int n) {
  if (n < 1000) return '$n';
  final v = n / 1000;
  return '${(v >= 10 ? v.toStringAsFixed(0) : v.toStringAsFixed(1)).replaceAll(RegExp(r'\.0$'), '')}k';
}

/// Every shopping page: light background, dark status-bar icons (unless
/// [lightStatusBar]) and the text scale clamped to 1.0–1.1.
class ShopPage extends StatelessWidget {
  const ShopPage({
    super.key,
    required this.child,
    this.lightStatusBar = false,
    this.appBar,
    this.bottomBar,
  });

  final Widget child;
  final bool lightStatusBar;
  final PreferredSizeWidget? appBar;
  final Widget? bottomBar;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: lightStatusBar ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: MediaQuery(
        data: mq.copyWith(
            textScaler: mq.textScaler.clamp(minScaleFactor: 1.0, maxScaleFactor: 1.1)),
        child: Theme(
          data: Theme.of(context).copyWith(
            brightness: Brightness.light,
            scaffoldBackgroundColor: ShopColors.bgTop,
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: ShopColors.violet, brightness: Brightness.light),
            textSelectionTheme: const TextSelectionThemeData(
                cursorColor: ShopColors.violet),
          ),
          child: Scaffold(
            backgroundColor: ShopColors.bgTop,
            appBar: appBar,
            bottomNavigationBar: bottomBar,
            body: DecoratedBox(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter, end: Alignment.bottomCenter,
                  colors: [ShopColors.bgTop, ShopColors.bgBottom],
                ),
              ),
              child: Stack(children: [
                // soft purple glow near the bottom
                Positioned(
                  left: -80, right: -80, bottom: -160,
                  child: IgnorePointer(
                    child: Container(
                      height: 320,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(colors: [
                          ShopColors.accent.withValues(alpha: 0.10),
                          ShopColors.accent.withValues(alpha: 0.0),
                        ]),
                      ),
                    ),
                  ),
                ),
                Positioned.fill(child: child),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// Light app bar used by the inner shopping pages.
PreferredSizeWidget shopAppBar(BuildContext context, String title,
    {List<Widget>? actions}) {
  return AppBar(
    backgroundColor: Colors.white,
    surfaceTintColor: Colors.white,
    foregroundColor: ShopColors.ink,
    elevation: 0,
    scrolledUnderElevation: 0.5,
    systemOverlayStyle: SystemUiOverlayStyle.dark,
    centerTitle: false,
    titleSpacing: 4,
    title: Text(title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
            color: ShopColors.ink, fontSize: 18, fontWeight: FontWeight.w800)),
    actions: actions,
  );
}

/// Light TextField decoration (switches off the global dark input theme).
InputDecoration shopFieldDecoration({
  required String hint,
  String? label,
  IconData? icon,
  String? errorText,
}) {
  OutlineInputBorder b(Color c, [double w = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: c, width: w),
      );
  return InputDecoration(
    hintText:   hint,
    labelText:  label,
    errorText:  errorText,
    errorMaxLines: 2,
    labelStyle: const TextStyle(color: ShopColors.muted, fontSize: 14),
    floatingLabelStyle: const TextStyle(color: ShopColors.violet, fontSize: 14),
    hintStyle:  const TextStyle(color: ShopColors.muted, fontSize: 14),
    prefixIcon: icon == null ? null : Icon(icon, color: ShopColors.violet, size: 20),
    filled:     true,
    fillColor:  Colors.white,
    isDense:    true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    border:             b(ShopColors.line),
    enabledBorder:      b(ShopColors.line),
    focusedBorder:      b(ShopColors.violet, 1.4),
    errorBorder:        b(ShopColors.red),
    focusedErrorBorder: b(ShopColors.red, 1.4),
    disabledBorder:     b(ShopColors.line),
    errorStyle: const TextStyle(color: ShopColors.red, fontSize: 12),
  );
}

const shopInputStyle = TextStyle(color: ShopColors.ink, fontSize: 14.5);
