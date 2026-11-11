import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../data/shopping_repository.dart';
import '../models/shopping_models.dart';
import '../shopping_routes.dart';
import '../shopping_theme.dart';
import '../widgets/glass_card.dart';
import '../widgets/gradient_button.dart';
import '../widgets/product_image.dart';
import '../widgets/small_widgets.dart';

/// My Orders: ID, date, item count, total and a colored status chip.
class MyOrdersScreen extends StatefulWidget {
  const MyOrdersScreen({super.key});

  @override
  State<MyOrdersScreen> createState() => _MyOrdersScreenState();
}

class _MyOrdersScreenState extends State<MyOrdersScreen> {
  List<Order>? _orders;
  String?      _error;

  static final _date = DateFormat('d MMM yyyy, h:mm a');

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      // TODO: connect API — getMyOrders on the API repository.
      final list = await ShoppingRepository.instance.getMyOrders();
      if (mounted) setState(() => _orders = list);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = shopScale(context);
    final orders = _orders;

    Widget body;
    if (_error != null && orders == null) {
      body = ShopMessage(
        icon: Icons.wifi_off_rounded,
        title: 'Could not load orders',
        action: SizedBox(width: 160 * s, child: GradientButton(label: 'Retry', onTap: _load)),
      );
    } else if (orders == null) {
      body = ListView.separated(
        padding: EdgeInsets.all(14 * s),
        itemCount: 4,
        separatorBuilder: (_, __) => SizedBox(height: 10 * s),
        itemBuilder: (_, __) => ShimmerBox(height: 104 * s, radius: 20),
      );
    } else if (orders.isEmpty) {
      body = ShopMessage(
        icon: Icons.receipt_long_rounded,
        title: 'No orders yet',
        message: 'Your orders will appear here.',
        action: SizedBox(
          width: 220 * s,
          child: GradientButton(label: 'Start Shopping', onTap: () => popToShoppingHome(context)),
        ),
      );
    } else {
      body = RefreshIndicator(
        onRefresh: _load,
        color: ShopColors.violetHi,
        child: ListView.separated(
          padding: EdgeInsets.fromLTRB(14 * s, 4 * s, 14 * s, 20 * s),
          itemCount: orders.length,
          separatorBuilder: (_, __) => SizedBox(height: 10 * s),
          itemBuilder: (_, i) => _OrderTile(order: orders[i], dateText: _date.format(orders[i].createdAt)),
        ),
      );
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: ShopColors.bgTop,
        body: Stack(
          children: [
            const Positioned.fill(child: ShoppingBackground()),
            SafeArea(
              child: Column(
                children: [
                  const ShopTopBar(title: 'My Orders'),
                  Expanded(child: body),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrderTile extends StatelessWidget {
  const _OrderTile({required this.order, required this.dateText});

  final Order  order;
  final String dateText;

  @override
  Widget build(BuildContext context) {
    final s = shopScale(context);
    final first = order.items.isEmpty ? null : order.items.first.product;
    return GestureDetector(
      onTap: () => context.push(ShoppingPaths.order(order.id), extra: order),
      child: GlassCard(
        padding: EdgeInsets.all(12 * s),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                width: 64 * s, height: 64 * s,
                child: ProductImage(
                  url: first == null || first.images.isEmpty ? '' : first.images.first,
                  seed: first?.id.hashCode ?? 0,
                  iconSize: 26 * s,
                ),
              ),
            ),
            SizedBox(width: 12 * s),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(order.id,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                color: Colors.white, fontSize: 15 * s, fontWeight: FontWeight.w800)),
                      ),
                      OrderStatusChip(status: order.status),
                    ],
                  ),
                  SizedBox(height: 4 * s),
                  Text(dateText, style: TextStyle(color: ShopColors.muted, fontSize: 12 * s)),
                  SizedBox(height: 6 * s),
                  Row(
                    children: [
                      Text('${order.itemCount} item${order.itemCount == 1 ? '' : 's'}',
                          style: TextStyle(color: ShopColors.lavender, fontSize: 13 * s)),
                      const Spacer(),
                      Text(formatTaka(order.total),
                          style: TextStyle(
                              color: ShopColors.gold, fontSize: 16 * s, fontWeight: FontWeight.w800)),
                      SizedBox(width: 4 * s),
                      Icon(Icons.chevron_right_rounded, color: ShopColors.violetHi, size: 22 * s),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
