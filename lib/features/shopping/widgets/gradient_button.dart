import 'package:flutter/material.dart';

import '../shopping_theme.dart';

/// Pill button: gradient fill + glow ([outlined] → transparent with a
/// gradient-colored border). Shows a spinner when [loading].
class GradientButton extends StatelessWidget {
  const GradientButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.outlined = false,
    this.loading  = false,
    this.height   = 52,
  });

  final String        label;
  final VoidCallback? onTap;
  final IconData?     icon;
  final bool          outlined;
  final bool          loading;
  final double        height;

  @override
  Widget build(BuildContext context) {
    final s       = shopScale(context);
    final enabled = onTap != null && !loading;
    final content = loading
        ? SizedBox(
            width: 22, height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2.4,
              color: outlined ? ShopColors.violetHi : Colors.white,
            ),
          )
        : FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, color: outlined ? ShopColors.lavender : Colors.white, size: 20 * s),
                  SizedBox(width: 8 * s),
                ],
                Text(
                  label,
                  style: TextStyle(
                    color:      outlined ? ShopColors.lavender : Colors.white,
                    fontSize:   15.5 * s,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          );

    return Opacity(
      opacity: enabled || loading ? 1 : 0.5,
      child: GestureDetector(
        onTap: enabled ? onTap : null,
        child: Container(
          height: height * s,
          alignment: Alignment.center,
          padding: EdgeInsets.symmetric(horizontal: 16 * s),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            gradient: outlined ? null : ShopColors.primaryGradient,
            color: outlined ? const Color(0x332A1260) : null,
            border: Border.all(
              color: outlined ? ShopColors.violetHi : Colors.white.withValues(alpha: 0.35),
              width: outlined ? 1.5 : 1,
            ),
            boxShadow: outlined
                ? null
                : [BoxShadow(color: ShopColors.pink.withValues(alpha: 0.4), blurRadius: 16)],
          ),
          child: content,
        ),
      ),
    );
  }
}
