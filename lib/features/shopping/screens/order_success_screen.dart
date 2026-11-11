import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../models/shopping_models.dart';
import '../shopping_routes.dart';
import '../shopping_theme.dart';
import '../widgets/glass_card.dart';
import '../widgets/gradient_button.dart';

/// Order placed: animated check, order ID, total, next actions.
/// (The cart was already cleared by the checkout when it came from the cart.)
class OrderSuccessScreen extends StatefulWidget {
  const OrderSuccessScreen({super.key, required this.order});

  final Order order;

  @override
  State<OrderSuccessScreen> createState() => _OrderSuccessScreenState();
}

class _OrderSuccessScreenState extends State<OrderSuccessScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = shopScale(context);
    final o = widget.order;
    final scale = CurvedAnimation(parent: _c, curve: Curves.elasticOut);
    final fade  = CurvedAnimation(parent: _c, curve: const Interval(0.3, 1, curve: Curves.easeOut));

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: PopScope(
        // Back → Shopping home (not back into checkout).
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) popToShoppingHome(context);
        },
        child: Scaffold(
          backgroundColor: ShopColors.bgTop,
          body: Stack(
            children: [
              const Positioned.fill(child: ShoppingBackground()),
              SafeArea(
                child: Center(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.all(24 * s),
                    child: Column(
                      children: [
                        ScaleTransition(
                          scale: scale,
                          child: Container(
                            width: 120 * s, height: 120 * s,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const LinearGradient(
                                colors: [Color(0xFF22C55E), Color(0xFF16A34A)],
                              ),
                              border: Border.all(color: Colors.white.withValues(alpha: 0.4), width: 2),
                              boxShadow: [
                                BoxShadow(color: ShopColors.green.withValues(alpha: 0.55), blurRadius: 34),
                              ],
                            ),
                            child: Icon(Icons.check_rounded, color: Colors.white, size: 72 * s),
                          ),
                        ),
                        SizedBox(height: 26 * s),
                        FadeTransition(
                          opacity: fade,
                          child: Column(
                            children: [
                              Text('Order Placed Successfully',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                      color: Colors.white, fontSize: 22 * s, fontWeight: FontWeight.w900)),
                              SizedBox(height: 8 * s),
                              Text('Thank you! We will call you to confirm the order.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: ShopColors.lavender, fontSize: 14 * s)),
                              SizedBox(height: 22 * s),
                              GlassCard(
                                glow: true,
                                child: Column(
                                  children: [
                                    _row('Order ID', o.id, s),
                                    SizedBox(height: 10 * s),
                                    _row('Items', '${o.itemCount}', s),
                                    SizedBox(height: 10 * s),
                                    _row('Payment', o.paymentMethod.label, s),
                                    SizedBox(height: 10 * s),
                                    _row('Total', formatTaka(o.total), s, strong: true),
                                  ],
                                ),
                              ),
                              SizedBox(height: 26 * s),
                              GradientButton(
                                label: 'View My Orders',
                                icon: Icons.receipt_long_rounded,
                                onTap: () {
                                  final router = GoRouter.of(context);
                                  popToShoppingHome(context);
                                  router.push(ShoppingPaths.orders);
                                },
                              ),
                              SizedBox(height: 12 * s),
                              GradientButton(
                                label: 'Continue Shopping',
                                outlined: true,
                                onTap: () => popToShoppingHome(context),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(String label, String value, double s, {bool strong = false}) => Row(
        children: [
          Text(label, style: TextStyle(color: ShopColors.lavender, fontSize: 14 * s)),
          const Spacer(),
          Text(value,
              style: TextStyle(
                color: strong ? ShopColors.gold : Colors.white,
                fontSize: (strong ? 18 : 14.5) * s,
                fontWeight: strong ? FontWeight.w900 : FontWeight.w700,
              )),
        ],
      );
}
