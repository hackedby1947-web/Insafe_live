import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/cart_bloc.dart';
import '../models/shopping_models.dart';
import '../shopping_theme.dart';

/// Round glass icon button (header actions).
class ShopIconButton extends StatelessWidget {
  const ShopIconButton({super.key, required this.icon, required this.onTap, this.size = 42});

  final IconData      icon;
  final VoidCallback? onTap;
  final double        size;

  @override
  Widget build(BuildContext context) {
    final s = shopScale(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width:  size * s,
        height: size * s,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0x8C241050),
          border: Border.all(color: ShopColors.border, width: 1.1),
          boxShadow: [BoxShadow(color: ShopColors.purple.withValues(alpha: 0.25), blurRadius: 10)],
        ),
        child: Icon(icon, color: Colors.white, size: size * 0.5 * s),
      ),
    );
  }
}

/// Cart icon with the live item-count badge (reads CartBloc).
class CartBadgeIcon extends StatelessWidget {
  const CartBadgeIcon({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = shopScale(context);
    return BlocBuilder<CartBloc, CartState>(
      buildWhen: (a, b) => a.count != b.count,
      builder: (context, cart) => Stack(
        clipBehavior: Clip.none,
        children: [
          ShopIconButton(icon: Icons.shopping_cart_outlined, onTap: onTap),
          if (cart.count > 0)
            Positioned(
              right: -3 * s,
              top:   -3 * s,
              child: Container(
                constraints: BoxConstraints(minWidth: 19 * s),
                height: 19 * s,
                padding: EdgeInsets.symmetric(horizontal: 5 * s),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10 * s),
                  gradient: const LinearGradient(colors: [ShopColors.pink, ShopColors.violet]),
                  border: Border.all(color: ShopColors.bgTop, width: 1.5),
                ),
                child: Text(
                  cart.count > 99 ? '99+' : '${cart.count}',
                  style: TextStyle(color: Colors.white, fontSize: 10.5 * s, fontWeight: FontWeight.w800),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Category chip; selected → gradient fill + glow.
class CategoryChip extends StatelessWidget {
  const CategoryChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String       label;
  final String?      icon;
  final bool         selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = shopScale(context);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.symmetric(horizontal: 14 * s, vertical: 8 * s),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: selected ? ShopColors.primaryGradient : null,
          color: selected ? null : const Color(0x662A1260),
          border: Border.all(
            color: selected ? Colors.white.withValues(alpha: 0.35) : ShopColors.borderLo,
          ),
          boxShadow: selected
              ? [BoxShadow(color: ShopColors.pink.withValues(alpha: 0.35), blurRadius: 12)]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Text(icon!, style: TextStyle(fontSize: 14 * s)),
              SizedBox(width: 6 * s),
            ],
            Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : ShopColors.lavender,
                fontSize: 13.5 * s,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// − 1 + stepper.
class QuantityStepper extends StatelessWidget {
  const QuantityStepper({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 1,
    this.max = 99,
    this.compact = false,
  });

  final int               value;
  final ValueChanged<int> onChanged;
  final int               min;
  final int               max;
  final bool              compact;

  @override
  Widget build(BuildContext context) {
    final s = shopScale(context);
    final d = (compact ? 28 : 36) * s;
    Widget btn(IconData icon, bool enabled, int next) => GestureDetector(
          onTap: enabled ? () => onChanged(next) : null,
          child: Container(
            width: d, height: d,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: enabled ? ShopColors.primaryGradient : null,
              color: enabled ? null : const Color(0x332A1260),
            ),
            child: Icon(icon, size: d * 0.55,
                color: enabled ? Colors.white : Colors.white.withValues(alpha: 0.3)),
          ),
        );
    return Container(
      padding: EdgeInsets.all(3 * s),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        color: const Color(0x592A1260),
        border: Border.all(color: ShopColors.borderLo),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          btn(Icons.remove_rounded, value > min, value - 1),
          SizedBox(
            width: (compact ? 30 : 40) * s,
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white, fontSize: (compact ? 14 : 16) * s, fontWeight: FontWeight.w800,
              ),
            ),
          ),
          btn(Icons.add_rounded, value < max, value + 1),
        ],
      ),
    );
  }
}

/// Colored order-status chip.
class OrderStatusChip extends StatelessWidget {
  const OrderStatusChip({super.key, required this.status});

  final OrderStatus status;

  static Color colorOf(OrderStatus s) => switch (s) {
        OrderStatus.pending   => const Color(0xFFF59E0B),
        OrderStatus.confirmed => const Color(0xFF3B82F6),
        OrderStatus.shipped   => const Color(0xFFA855F7),
        OrderStatus.delivered => const Color(0xFF22C55E),
        OrderStatus.cancelled => const Color(0xFFEF4444),
      };

  @override
  Widget build(BuildContext context) {
    final s = shopScale(context);
    final c = colorOf(status);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10 * s, vertical: 4 * s),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: c.withValues(alpha: 0.18),
        border: Border.all(color: c.withValues(alpha: 0.8)),
      ),
      child: Text(
        status.label,
        style: TextStyle(color: c, fontSize: 12 * s, fontWeight: FontWeight.w700),
      ),
    );
  }
}

/// Simple top bar used by the inner shopping screens.
class ShopTopBar extends StatelessWidget {
  const ShopTopBar({super.key, required this.title, this.trailing, this.onBack});

  final String        title;
  final Widget?       trailing;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final s = shopScale(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(14 * s, 8 * s, 14 * s, 8 * s),
      child: Row(
        children: [
          ShopIconButton(
            icon:  Icons.arrow_back_rounded,
            onTap: onBack ?? () => Navigator.maybePop(context),
          ),
          SizedBox(width: 12 * s),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: Colors.white, fontSize: 21 * s, fontWeight: FontWeight.w800),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// Centered message with icon + optional button (empty / error states).
class ShopMessage extends StatelessWidget {
  const ShopMessage({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.action,
  });

  final IconData icon;
  final String   title;
  final String?  message;
  final Widget?  action;

  @override
  Widget build(BuildContext context) {
    final s = shopScale(context);
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(28 * s),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 96 * s, height: 96 * s,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(colors: [Color(0x665B21B6), Color(0x66C026D3)]),
                border: Border.all(color: ShopColors.border),
                boxShadow: [BoxShadow(color: ShopColors.purple.withValues(alpha: 0.35), blurRadius: 24)],
              ),
              child: Icon(icon, color: Colors.white, size: 46 * s),
            ),
            SizedBox(height: 18 * s),
            Text(title,
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white, fontSize: 18 * s, fontWeight: FontWeight.w800)),
            if (message != null) ...[
              SizedBox(height: 8 * s),
              Text(message!,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: ShopColors.muted, fontSize: 14 * s, height: 1.4)),
            ],
            if (action != null) ...[SizedBox(height: 20 * s), action!],
          ],
        ),
      ),
    );
  }
}
