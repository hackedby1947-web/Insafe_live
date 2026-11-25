import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../data/shopping_repository.dart';
import '../models/shopping_models.dart';
import '../shopping_routes.dart';
import '../shopping_theme.dart';
import '../widgets/product_image.dart';
import '../widgets/small_widgets.dart';

final shopDateFmt = DateFormat('d MMM yyyy, h:mm a');

Color orderStatusColor(OrderStatus s) => switch (s) {
      OrderStatus.pending    => const Color(0xFFF59E0B),
      OrderStatus.confirmed  => const Color(0xFF3B82F6),
      OrderStatus.processing => const Color(0xFF8B5CF6),
      OrderStatus.shipped    => const Color(0xFF0EA5E9),
      OrderStatus.delivered  => ShopColors.green,
      OrderStatus.cancelled  => ShopColors.red,
    };

class OrderStatusChip extends StatelessWidget {
  const OrderStatusChip(this.status, {super.key});
  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    final c = orderStatusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(status.label,
          style: TextStyle(color: c, fontSize: 12, fontWeight: FontWeight.w800)),
    );
  }
}

class MyOrdersScreen extends StatefulWidget {
  const MyOrdersScreen({super.key});

  @override
  State<MyOrdersScreen> createState() => _MyOrdersScreenState();
}

class _MyOrdersScreenState extends State<MyOrdersScreen> {
  final _scroll = ScrollController();
  final List<ShopOrder> _orders = [];
  bool _loading = true, _loadingMore = false, _hasMore = true;
  int _page = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 300) _more();
    });
    _load();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final p = await ShoppingRepository.instance.myOrders(page: 1);
      if (!mounted) return;
      setState(() {
        _orders..clear()..addAll(p.items);
        _page = 1; _hasMore = p.hasMore; _loading = false;
      });
    } on ShopException catch (e) {
      if (mounted) setState(() { _loading = false; _error = e.message; });
    } catch (_) {
      if (mounted) setState(() { _loading = false; _error = 'Could not load your orders.'; });
    }
  }

  Future<void> _more() async {
    if (_loading || _loadingMore || !_hasMore) return;
    setState(() => _loadingMore = true);
    try {
      final p = await ShoppingRepository.instance.myOrders(page: _page + 1);
      if (!mounted) return;
      setState(() { _orders.addAll(p.items); _page = p.page; _hasMore = p.hasMore; _loadingMore = false; });
    } catch (_) {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ShopPage(
      appBar: shopAppBar(context, 'My Orders'),
      child: RefreshIndicator(
        color: ShopColors.violet,
        onRefresh: _load,
        child: _loading
            ? ShopShimmer(
                child: ListView(
                  padding: const EdgeInsets.all(14),
                  children: List.generate(5, (_) => const Padding(
                    padding: EdgeInsets.only(bottom: 10),
                    child: SkeletonBox(height: 92, radius: 18),
                  )),
                ),
              )
            : _error != null
                ? ListView(children: [const SizedBox(height: 80), ShopStateView.error(_error!, _load)])
                : _orders.isEmpty
                    ? ListView(children: [
                        const SizedBox(height: 80),
                        ShopStateView(
                          icon: Icons.receipt_long_rounded,
                          title: 'No orders yet',
                          message: 'Your orders will appear here.',
                          actionLabel: 'Start Shopping',
                          onAction: () => popToShoppingHome(context),
                        ),
                      ])
                    : ListView.separated(
                        controller: _scroll,
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(14),
                        itemCount: _orders.length + (_loadingMore ? 1 : 0),
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (_, i) {
                          if (i >= _orders.length) {
                            return const Padding(
                              padding: EdgeInsets.all(12),
                              child: Center(child: CircularProgressIndicator(color: ShopColors.violet, strokeWidth: 2)),
                            );
                          }
                          final o = _orders[i];
                          return InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: () async {
                              final changed = await context.push<bool>(ShoppingPaths.order(o.orderNo));
                              if (changed == true) _load();
                            },
                            child: ShopCard(
                              padding: const EdgeInsets.all(12),
                              child: Row(children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: SizedBox(width: 62, height: 62,
                                      child: ProductImage(url: o.firstImage, cacheWidth: 62, iconSize: 22)),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                    Row(children: [
                                      Expanded(
                                        child: Text(o.orderNo,
                                            maxLines: 1, overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(color: ShopColors.ink, fontSize: 14, fontWeight: FontWeight.w800)),
                                      ),
                                      OrderStatusChip(o.status),
                                    ]),
                                    const SizedBox(height: 4),
                                    Text(shopDateFmt.format(o.placedAt),
                                        style: const TextStyle(color: ShopColors.muted, fontSize: 12)),
                                    const SizedBox(height: 4),
                                    Text('${o.itemCount} item${o.itemCount == 1 ? '' : 's'} • ${formatTaka(o.total)}',
                                        style: const TextStyle(color: ShopColors.purple, fontSize: 14, fontWeight: FontWeight.w800)),
                                    if (o.status == OrderStatus.delivered)
                                      const Padding(
                                        padding: EdgeInsets.only(top: 3),
                                        child: Text('★ Rate your items',
                                            maxLines: 1, overflow: TextOverflow.ellipsis,
                                            style: TextStyle(color: ShopColors.star, fontSize: 12.5, fontWeight: FontWeight.w700)),
                                      ),
                                  ]),
                                ),
                              ]),
                            ),
                          );
                        },
                      ),
      ),
    );
  }
}
