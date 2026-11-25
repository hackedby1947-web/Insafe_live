import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../models/shopping_models.dart';
import '../shopping_routes.dart';
import '../shopping_theme.dart';
import '../widgets/small_widgets.dart';

/// Shown only after the server confirmed the order.
class OrderSuccessScreen extends StatelessWidget {
  const OrderSuccessScreen({super.key, required this.order});
  final ShopOrder order;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) popToShoppingHome(context);
      },
      child: ShopPage(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(children: [
                Container(
                  width: 110, height: 110,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: ShopColors.secureCard,
                    boxShadow: [BoxShadow(color: ShopColors.green.withValues(alpha: 0.35), blurRadius: 30)],
                  ),
                  child: const Icon(Icons.check_rounded, color: Colors.white, size: 64),
                ),
                const SizedBox(height: 22),
                const Text('Order placed!',
                    style: TextStyle(color: ShopColors.ink, fontSize: 24, fontWeight: FontWeight.w900)),
                const SizedBox(height: 8),
                const Text('Thank you. We will call you to confirm the order.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: ShopColors.text, fontSize: 14.5, height: 1.4)),
                const SizedBox(height: 20),
                ShopCard(
                  child: Column(children: [
                    _row('Order number', order.orderNo),
                    _row('Items', '${order.itemCount}'),
                    _row('Payment', order.paymentLabel),
                    _row('Total', formatTaka(order.total), bold: true),
                  ]),
                ),
                const SizedBox(height: 24),
                ShopButton(
                  label: 'View Order',
                  icon: Icons.receipt_long_rounded,
                  onTap: () => context.pushReplacement(ShoppingPaths.order(order.orderNo)),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: ShopOutlineButton(
                    label: 'Continue Shopping',
                    onTap: () => popToShoppingHome(context),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _row(String a, String b, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(children: [
          Text(a, style: const TextStyle(color: ShopColors.muted, fontSize: 14)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(b,
                textAlign: TextAlign.right,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    color: bold ? ShopColors.purple : ShopColors.ink,
                    fontSize: bold ? 18 : 14.5,
                    fontWeight: bold ? FontWeight.w900 : FontWeight.w700)),
          ),
        ]),
      );
}
