import 'package:flutter/material.dart';

import 'chat_colors.dart';

/// Circular "glass" button: translucent purple fill, thin purple border.
/// No BackdropFilter (cheap).
class GlassIconButton extends StatelessWidget {
  const GlassIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.size      = 44,
    this.iconSize,
    this.iconColor = Colors.white,
    this.gradient,
    this.glow,
    this.tooltip,
  });

  final IconData      icon;
  final VoidCallback? onTap;
  final double        size;
  final double?       iconSize;
  final Color         iconColor;
  /// Optional filled gradient (e.g. gold gift button).
  final Gradient?     gradient;
  /// Optional glow color.
  final Color?        glow;
  final String?       tooltip;

  @override
  Widget build(BuildContext context) {
    final button = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width:  size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: gradient == null ? ChatColors.glassFill : null,
          gradient: gradient,
          border: Border.all(
            color: gradient == null ? ChatColors.border : Colors.white.withValues(alpha: 0.5),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: (glow ?? ChatColors.purple).withValues(alpha: glow == null ? 0.25 : 0.55),
              blurRadius: glow == null ? 10 : 14,
            ),
          ],
        ),
        child: Icon(icon, color: iconColor, size: iconSize ?? size * 0.48),
      ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip!, child: button);
  }
}
