import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../bloc/cart_bloc.dart';
import '../models/shopping_models.dart';
import '../shopping_routes.dart';
import '../shopping_theme.dart';
import '../widgets/glass_card.dart';
import '../widgets/gradient_button.dart';
import '../widgets/product_image.dart';
import '../widgets/small_widgets.dart';

/// Cart: items (swipe or tap the bin to remove), summary, Checkout.
class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  /// Delivery shown in the cart summary (final charge chosen at checkout).
  static const _deliveryFrom = 70;

  @override
  Widget build(BuildContext context) {
    final s = shopScale(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: ShopColors.bgTop,
        body: Stack(
          children: [
            const Positioned.fill(child: ShoppingBackground()),
            SafeArea(
              child: BlocBuilder<CartBloc, CartState>(
                builder: (context, cart) => Column(
                  children: [
                    ShopTopBar(
                      title: cart.isEmpty ? 'My Cart' : 'My Cart (${cart.count})',
                    ),
                    Expanded(
                      child: cart.isEmpty
                          ? ShopMessage(
                              icon: Icons.shopping_cart_outlined,
                              title: 'Your cart is empty',
                              message: 'Add something you love and it will show up here.',
                              action: SizedBox(
                                width: 220 * s,
                                child: GradientButton(
                                  label: 'Continue Shopping',
                                  onTap: () => context.go(ShoppingPaths.home),
                                ),
                              ),
                            )
                          : ListView(
                              padding: EdgeInsets.fromLTRB(14 * s, 4 * s, 14 * s, 16 * s),
                              children: [
                                for (final item in cart.items) ...[
                                  _CartRow(item: item),
                                  SizedBox(height: 10 * s),
                                ],
                                SizedBox(height: 6 * s),
                                _Summary(subtotal: cart.subtotal, delivery: _deliveryFrom),
                              ],
                            ),
                    ),
                    if (!cart.isEmpty)
                      Padding(
                        padding: EdgeInsets.fromLTRB(14 * s, 4 * s, 14 * s, 12 * s),
                        child: GradientButton(
                          label: 'Checkout  •  ${formatTaka(cart.subtotal + _deliveryFrom)}',
                          icon: Icons.lock_rounded,
                          onTap: () => context.push(ShoppingPaths.checkout),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CartRow extends StatelessWidget {
  const _CartRow({required this.item});

  final CartItem item;

  @override
  Widget build(BuildContext context) {
    final s = shopScale(context);
    final p = item.product;
    final bloc = context.read<CartBloc>();

    return Dismissible(
      key: ValueKey(item.key),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => bloc.add(CartItemRemoved(item.key)),
      background: Container(
        alignment: Alignment.centerRight,
        padding: EdgeInsets.only(right: 22 * s),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: ShopColors.red.withValues(alpha: 0.25),
          border: Border.all(color: ShopColors.red.withValues(alpha: 0.6)),
        ),
        child: Icon(Icons.delete_outline_rounded, color: Colors.white, size: 26 * s),
      ),
      child: GestureDetector(
        onTap: () => context.push(ShoppingPaths.product(p.id)),
        child: GlassCard(
          padding: EdgeInsets.all(10 * s),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  width: 78 * s, height: 78 * s,
                  child: ProductImage(
                    url: p.images.isEmpty ? '' : p.images.first,
                    seed: p.id.hashCode,
                    iconSize: 30 * s,
                  ),
                ),
              ),
              SizedBox(width: 12 * s),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            p.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                color: Colors.white, fontSize: 14 * s, fontWeight: FontWeight.w600, height: 1.25),
                          ),
                        ),
                        GestureDetector(
                          onTap: () => bloc.add(CartItemRemoved(item.key)),
                          child: Padding(
                            padding: EdgeInsets.only(left: 6 * s),
                            child: Icon(Icons.delete_outline_rounded,
                                color: ShopColors.muted, size: 21 * s),
                          ),
                        ),
                      ],
                    ),
                    if (item.variantText.isNotEmpty) ...[
                      SizedBox(height: 3 * s),
                      Text(item.variantText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: ShopColors.muted, fontSize: 12 * s)),
                    ],
                    SizedBox(height: 8 * s),
                    Row(
                      children: [
                        Expanded(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              formatTaka(item.lineTotal),
                              style: TextStyle(
                                  color: ShopColors.gold, fontSize: 16 * s, fontWeight: FontWeight.w800),
                            ),
                          ),
                        ),
                        QuantityStepper(
                          compact: true,
                          value: item.quantity,
                          max: p.stock < 1 ? 1 : p.stock,
                          onChanged: (v) => bloc.add(CartQuantityChanged(item.key, v)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.subtotal, required this.delivery});

  final int subtotal;
  final int delivery;

  @override
  Widget build(BuildContext context) {
    final s = shopScale(context);
    return GlassCard(
      glow: true,
      child: Column(
        children: [
          SummaryRow(label: 'Subtotal', value: formatTaka(subtotal)),
          SizedBox(height: 8 * s),
          SummaryRow(label: 'Delivery charge (from)', value: formatTaka(delivery)),
          Padding(
            padding: EdgeInsets.symmetric(vertical: 10 * s),
            child: const Divider(color: ShopColors.borderLo, height: 1),
          ),
          SummaryRow(label: 'Total', value: formatTaka(subtotal + delivery), strong: true),
        ],
      ),
    );
  }
}

/// "Label ........ ৳1,250" row used by cart / checkout / order details.
class SummaryRow extends StatelessWidget {
  const SummaryRow({super.key, required this.label, required this.value, this.strong = false});

  final String label;
  final String value;
  final bool   strong;

  @override
  Widget build(BuildContext context) {
    final s = shopScale(context);
    return Row(
      children: [
        Expanded(
          child: Text(label,
              style: TextStyle(
                color: strong ? Colors.white : ShopColors.lavender,
                fontSize: (strong ? 16 : 14) * s,
                fontWeight: strong ? FontWeight.w800 : FontWeight.w500,
              )),
        ),
        Text(value,
            style: TextStyle(
              color: strong ? ShopColors.gold : Colors.white,
              fontSize: (strong ? 18 : 14) * s,
              fontWeight: strong ? FontWeight.w900 : FontWeight.w600,
            )),
      ],
    );
  }
}
