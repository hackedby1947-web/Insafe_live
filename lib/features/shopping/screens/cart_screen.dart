import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../bloc/cart_bloc.dart';
import '../models/shopping_models.dart';
import '../shopping_routes.dart';
import '../shopping_theme.dart';
import '../widgets/product_image.dart';
import '../widgets/small_widgets.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  @override
  void initState() {
    super.initState();
    context.read<CartBloc>().load(); // always fresh prices / stock
  }

  Future<void> _setQty(CartLine l, int q) async {
    final err = await context.read<CartBloc>().setQty(l.id, q);
    if (err != null && mounted) showShopSnack(context, err.message, error: true);
  }

  Future<void> _remove(CartLine l) async {
    final err = await context.read<CartBloc>().remove(l.id);
    if (err != null && mounted) showShopSnack(context, err.message, error: true);
  }

  @override
  Widget build(BuildContext context) {
    return ShopPage(
      appBar: shopAppBar(context, 'My Cart', actions: [
        IconButton(
          tooltip: 'Wishlist',
          icon: const Icon(Icons.favorite_border_rounded, color: ShopColors.ink),
          onPressed: () => context.push(ShoppingPaths.wishlist),
        ),
        IconButton(
          tooltip: 'My Orders',
          icon: const Icon(Icons.receipt_long_rounded, color: ShopColors.ink),
          onPressed: () => context.push(ShoppingPaths.orders),
        ),
      ]),
      child: BlocBuilder<CartBloc, CartState>(
        builder: (context, st) {
          if (st.loading && !st.loaded) {
            return const Center(child: CircularProgressIndicator(color: ShopColors.violet));
          }
          if (st.error != null && !st.loaded) {
            return Center(child: ShopStateView.error(st.error!, () => context.read<CartBloc>().load()));
          }
          if (st.isEmpty) {
            return Center(
              child: ShopStateView(
                icon: Icons.shopping_cart_outlined,
                title: 'Your cart is empty',
                message: 'Add products you like and they will show up here.',
                actionLabel: 'Start Shopping',
                onAction: () => popToShoppingHome(context),
              ),
            );
          }
          final c = st.cart;
          return Column(children: [
            Expanded(
              child: RefreshIndicator(
                color: ShopColors.violet,
                onRefresh: () => context.read<CartBloc>().load(),
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                  itemCount: c.items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final l = c.items[i];
                    return _CartTile(
                      line: l,
                      busy: st.busyLines.contains(l.id),
                      onQty: (q) => _setQty(l, q),
                      onRemove: () => _remove(l),
                      onOpen: () => context.push(ShoppingPaths.product(l.productId)),
                    );
                  },
                ),
              ),
            ),
            _Summary(
              cart: c,
              onCheckout: c.hasUnavailable
                  ? null
                  : () => context.push(ShoppingPaths.checkout),
            ),
          ]);
        },
      ),
    );
  }
}

class _CartTile extends StatelessWidget {
  const _CartTile({
    required this.line,
    required this.busy,
    required this.onQty,
    required this.onRemove,
    required this.onOpen,
  });

  final CartLine line;
  final bool busy;
  final ValueChanged<int> onQty;
  final VoidCallback onRemove;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final l = line;
    return ShopCard(
      padding: const EdgeInsets.all(10),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        GestureDetector(
          onTap: onOpen,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(width: 78, height: 78,
                child: ProductImage(url: l.imageUrl, cacheWidth: 78, iconSize: 24)),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Text(l.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: ShopColors.ink, fontSize: 13.5, fontWeight: FontWeight.w700, height: 1.3)),
              ),
              InkWell(
                onTap: busy ? null : onRemove,
                borderRadius: BorderRadius.circular(16),
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(Icons.delete_outline_rounded, color: ShopColors.muted, size: 20),
                ),
              ),
            ]),
            if (l.variantText.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Text(l.variantText,
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: ShopColors.muted, fontSize: 12)),
              ),
            if (!l.isAvailable)
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Text(
                  l.availableStock <= 0
                      ? 'Out of stock — please remove it'
                      : 'Only ${l.availableStock} left — lower the quantity',
                  style: const TextStyle(color: ShopColors.red, fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
            const SizedBox(height: 6),
            Row(children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(formatTaka(l.lineTotal),
                      style: const TextStyle(
                          color: ShopColors.purple, fontSize: 16, fontWeight: FontWeight.w800)),
                ),
              ),
              QtyStepper(
                qty: l.qty,
                min: 1,
                max: l.availableStock < 1 ? l.qty : l.availableStock,
                busy: busy,
                compact: true,
                onChanged: onQty,
              ),
            ]),
          ]),
        ),
      ]),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.cart, required this.onCheckout});
  final CartSnapshot cart;
  final VoidCallback? onCheckout;

  @override
  Widget build(BuildContext context) {
    Widget row(String a, String b, {bool bold = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(children: [
            Text(a, style: TextStyle(
                color: bold ? ShopColors.ink : ShopColors.text,
                fontSize: bold ? 16 : 14, fontWeight: bold ? FontWeight.w800 : FontWeight.w500)),
            const Spacer(),
            Text(b, style: TextStyle(
                color: bold ? ShopColors.purple : ShopColors.ink,
                fontSize: bold ? 18 : 14, fontWeight: bold ? FontWeight.w900 : FontWeight.w700)),
          ]),
        );
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 14, offset: const Offset(0, -3))],
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          row('Subtotal (${cart.count} items)', formatTaka(cart.subtotal)),
          row('Delivery fee', formatTaka(cart.deliveryFee)),
          const Divider(height: 18, color: ShopColors.line),
          row('Total', formatTaka(cart.total), bold: true),
          if (cart.hasUnavailable)
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Text('Fix the items marked in red to continue.',
                  style: TextStyle(color: ShopColors.red, fontSize: 12.5)),
            ),
          const SizedBox(height: 10),
          ShopButton(label: 'Checkout', icon: Icons.lock_outline_rounded, onTap: onCheckout),
        ]),
      ),
    );
  }
}
