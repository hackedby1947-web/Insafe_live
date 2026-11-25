import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../shopping_theme.dart';

/// 3D illustration from assets/images/shopping/ with a safe fallback, so a
/// missing file never crashes or leaves a hole.
class ShopAsset extends StatelessWidget {
  const ShopAsset(this.name, {
    super.key,
    required this.width,
    required this.height,
    required this.fallbackIcon,
    this.fallbackColors = const [Color(0xFF8B5CF6), Color(0xFF5B21B6)],
    this.fit = BoxFit.contain,
  });

  final String       name;
  final double       width;
  final double       height;
  final IconData     fallbackIcon;
  final List<Color>  fallbackColors;
  final BoxFit       fit;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width, height: height,
      child: Image.asset(
        'assets/images/shopping/$name',
        fit: fit,
        errorBuilder: (_, __, ___) => Center(
          child: Container(
            width: width * 0.9, height: height * 0.9,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(width * 0.26),
              gradient: LinearGradient(
                begin: Alignment.topLeft, end: Alignment.bottomRight,
                colors: fallbackColors,
              ),
            ),
            alignment: Alignment.center,
            child: Icon(fallbackIcon, color: Colors.white, size: width * 0.5),
          ),
        ),
      ),
    );
  }
}

/// Violet gradient button (Add to Cart, Checkout, Place Order …).
class ShopButton extends StatelessWidget {
  const ShopButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.height = 48,
    this.radius = 14,
    this.fontSize = 15,
    this.loading = false,
    this.gradient = ShopColors.button,
    this.foreground = Colors.white,
  });

  final String        label;
  final VoidCallback? onTap;
  final IconData?     icon;
  final double        height;
  final double        radius;
  final double        fontSize;
  final bool          loading;
  final Gradient      gradient;
  final Color         foreground;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null && !loading;
    return Opacity(
      opacity: onTap == null ? 0.5 : 1,
      child: Material(
        color: Colors.transparent,
        child: Ink(
          height: height,
          decoration: BoxDecoration(
            gradient: gradient,
            borderRadius: BorderRadius.circular(radius),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(radius),
            onTap: enabled ? onTap : null,
            child: Center(
              child: loading
                  ? SizedBox(
                      width: height * 0.45, height: height * 0.45,
                      child: CircularProgressIndicator(strokeWidth: 2.2, color: foreground),
                    )
                  : FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          if (icon != null) ...[
                            Icon(icon, color: foreground, size: fontSize + 3),
                            const SizedBox(width: 6),
                          ],
                          Text(label,
                              style: TextStyle(
                                  color: foreground, fontSize: fontSize,
                                  fontWeight: FontWeight.w700)),
                        ]),
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Outlined secondary button.
class ShopOutlineButton extends StatelessWidget {
  const ShopOutlineButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.height = 48,
    this.color = ShopColors.violet,
    this.loading = false,
  });

  final String        label;
  final VoidCallback? onTap;
  final IconData?     icon;
  final double        height;
  final Color         color;
  final bool          loading;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: OutlinedButton(
        onPressed: loading ? null : onTap,
        style: OutlinedButton.styleFrom(
          foregroundColor: color,
          side: BorderSide(color: color.withValues(alpha: 0.6), width: 1.4),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          backgroundColor: Colors.white,
        ),
        child: loading
            ? SizedBox(width: 20, height: 20,
                child: CircularProgressIndicator(strokeWidth: 2, color: color))
            : FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  if (icon != null) ...[Icon(icon, size: 18), const SizedBox(width: 6)],
                  Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                ]),
              ),
      ),
    );
  }
}

/// "৳1,399  ৳1,999" — old price struck through only when higher.
class ShopPrice extends StatelessWidget {
  const ShopPrice({super.key, required this.price, this.oldPrice, this.size = 17});

  final int  price;
  final int? oldPrice;
  final double size;

  @override
  Widget build(BuildContext context) {
    final showOld = oldPrice != null && oldPrice! > price;
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(formatTaka(price),
              style: TextStyle(
                  color: ShopColors.purple, fontSize: size, fontWeight: FontWeight.w800)),
          if (showOld) ...[
            SizedBox(width: size * 0.35),
            Text(formatTaka(oldPrice!),
                style: TextStyle(
                  color: ShopColors.muted, fontSize: size * 0.68,
                  decoration: TextDecoration.lineThrough,
                  decorationColor: ShopColors.muted,
                )),
          ],
        ],
      ),
    );
  }
}

/// Red "-30%" badge.
class DiscountBadge extends StatelessWidget {
  const DiscountBadge(this.percent, {super.key, this.scale = 1});
  final int    percent;
  final double scale;

  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.symmetric(horizontal: 6 * scale, vertical: 2.5 * scale),
        decoration: BoxDecoration(
          color: ShopColors.red,
          borderRadius: BorderRadius.circular(8 * scale),
        ),
        child: Text('-$percent%',
            style: TextStyle(
                color: Colors.white, fontSize: 10.5 * scale, fontWeight: FontWeight.w800)),
      );
}

/// Section title with the purple accent bar and an optional "See All →".
class ShopSectionHeader extends StatelessWidget {
  const ShopSectionHeader({super.key, required this.title, this.onSeeAll});
  final String        title;
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) {
    final s = shopScale(context);
    return Row(children: [
      Container(
        width: 5 * s, height: 20 * s,
        decoration: BoxDecoration(
          color: ShopColors.violetBtn, borderRadius: BorderRadius.circular(3),
        ),
      ),
      SizedBox(width: 9 * s),
      Expanded(
        child: Text(title,
            maxLines: 1, overflow: TextOverflow.ellipsis,
            style: TextStyle(
                color: ShopColors.ink, fontSize: 17 * s, fontWeight: FontWeight.w800)),
      ),
      if (onSeeAll != null)
        InkWell(
          onTap: onSeeAll,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text('See All',
                  style: TextStyle(
                      color: ShopColors.violetBtn, fontSize: 14 * s,
                      fontWeight: FontWeight.w800)),
              SizedBox(width: 4 * s),
              Icon(Icons.arrow_forward_rounded, color: ShopColors.violetBtn, size: 18 * s),
            ]),
          ),
        ),
    ]);
  }
}

/// Empty / error state with an optional action.
class ShopStateView extends StatelessWidget {
  const ShopStateView({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData      icon;
  final String        title;
  final String?       message;
  final String?       actionLabel;
  final VoidCallback? onAction;

  factory ShopStateView.error(String message, VoidCallback onRetry) => ShopStateView(
        icon: Icons.wifi_off_rounded,
        title: 'Something went wrong',
        message: message,
        actionLabel: 'Retry',
        onAction: onRetry,
      );

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 28),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 76, height: 76,
          decoration: const BoxDecoration(color: ShopColors.lilac, shape: BoxShape.circle),
          child: Icon(icon, color: ShopColors.violet, size: 36),
        ),
        const SizedBox(height: 14),
        Text(title,
            textAlign: TextAlign.center,
            style: const TextStyle(
                color: ShopColors.ink, fontSize: 17, fontWeight: FontWeight.w800)),
        if (message != null) ...[
          const SizedBox(height: 6),
          Text(message!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: ShopColors.muted, fontSize: 13.5, height: 1.4)),
        ],
        if (actionLabel != null && onAction != null) ...[
          const SizedBox(height: 18),
          SizedBox(
            width: 170,
            child: ShopButton(label: actionLabel!, onTap: onAction, height: 44),
          ),
        ],
      ]),
    );
  }
}

/// Grey shimmer block used by every skeleton.
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({super.key, this.width, this.height, this.radius = 12});
  final double? width;
  final double? height;
  final double  radius;

  @override
  Widget build(BuildContext context) => Container(
        width: width, height: height,
        decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(radius),
        ),
      );
}

class ShopShimmer extends StatelessWidget {
  const ShopShimmer({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Shimmer.fromColors(
        baseColor: const Color(0xFFE9E4F5),
        highlightColor: const Color(0xFFF8F6FD),
        child: child,
      );
}

/// − qty + stepper.
class QtyStepper extends StatelessWidget {
  const QtyStepper({
    super.key,
    required this.qty,
    required this.onChanged,
    this.min = 1,
    this.max = 99,
    this.busy = false,
    this.compact = false,
  });

  final int qty;
  final int min;
  final int max;
  final bool busy;
  final bool compact;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final d = compact ? 28.0 : 36.0;
    Widget btn(IconData i, bool on, VoidCallback f) => InkWell(
          onTap: on && !busy ? f : null,
          borderRadius: BorderRadius.circular(d / 2),
          child: Container(
            width: d, height: d,
            decoration: BoxDecoration(
              color: on ? ShopColors.lilac : const Color(0xFFF2F0F7),
              shape: BoxShape.circle,
            ),
            child: Icon(i, size: d * 0.5,
                color: on ? ShopColors.violet : ShopColors.muted.withValues(alpha: 0.6)),
          ),
        );
    return Row(mainAxisSize: MainAxisSize.min, children: [
      btn(Icons.remove_rounded, qty > min, () => onChanged(qty - 1)),
      SizedBox(
        width: compact ? 30 : 38,
        child: busy
            ? const Center(
                child: SizedBox(width: 14, height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2, color: ShopColors.violet)))
            : Text('$qty',
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: ShopColors.ink, fontSize: compact ? 14 : 16,
                    fontWeight: FontWeight.w800)),
      ),
      btn(Icons.add_rounded, qty < max, () => onChanged(qty + 1)),
    ]);
  }
}

/// White rounded card with the soft purple shadow.
class ShopCard extends StatelessWidget {
  const ShopCard({super.key, required this.child, this.padding = const EdgeInsets.all(14), this.radius = 18});
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(radius),
          boxShadow: ShopColors.softShadow(0.07),
        ),
        child: child,
      );
}

void showShopSnack(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.maybeOf(context)
    ?..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(message),
      behavior: SnackBarBehavior.floating,
      backgroundColor: error ? ShopColors.red : ShopColors.ink,
      duration: const Duration(seconds: 3),
    ));
}

/// Small red count badge (hidden at 0).
class CountBadge extends StatelessWidget {
  const CountBadge(this.count, {super.key});
  final int count;

  @override
  Widget build(BuildContext context) {
    if (count <= 0) return const SizedBox.shrink();
    return Container(
      constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: ShopColors.red,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: Colors.white, width: 1.5),
      ),
      alignment: Alignment.center,
      child: Text(count > 99 ? '99+' : '$count',
          style: const TextStyle(
              color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800, height: 1.1)),
    );
  }
}
