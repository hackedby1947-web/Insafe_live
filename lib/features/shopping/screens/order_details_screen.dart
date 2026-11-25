import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../data/shopping_repository.dart';
import '../models/shopping_models.dart';
import '../shopping_routes.dart';
import '../shopping_theme.dart';
import '../widgets/product_image.dart';
import '../widgets/small_widgets.dart';
import 'my_orders_screen.dart';

/// Order detail with status timeline. Cancel only while pending
/// (the server checks it again). Pops `true` when the order changed.
class OrderDetailsScreen extends StatefulWidget {
  const OrderDetailsScreen({super.key, required this.orderNo});
  final String orderNo;

  @override
  State<OrderDetailsScreen> createState() => _OrderDetailsScreenState();
}

class _OrderDetailsScreenState extends State<OrderDetailsScreen> {
  ShopOrder? _o;
  String? _error;
  bool _loading = true;
  bool _cancelling = false;
  bool _changed = false;

  static const _flow = [
    OrderStatus.pending, OrderStatus.confirmed, OrderStatus.processing,
    OrderStatus.shipped, OrderStatus.delivered,
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final o = await ShoppingRepository.instance.order(widget.orderNo);
      if (mounted) setState(() { _o = o; _loading = false; });
    } on ShopException catch (e) {
      if (mounted) setState(() { _loading = false; _error = e.message; });
    } catch (_) {
      if (mounted) setState(() { _loading = false; _error = 'Could not load this order.'; });
    }
  }

  /// Opens Write Review; on success reloads the order so the item shows
  /// "Reviewed ✓".
  Future<void> _writeReview(OrderItem i) async {
    final done = await context.push<bool>(ShoppingPaths.writeReview, extra: ReviewTarget(
      orderItemId: i.id!,
      productName: i.name,
      imageUrl: i.imageUrl,
      variantText: i.variantText,
    ));
    if (done == true && mounted) {
      _changed = true;
      _load();
    }
  }

  Future<void> _cancel() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Cancel this order?',
            style: TextStyle(color: ShopColors.ink, fontWeight: FontWeight.w800)),
        content: const Text('This cannot be undone.', style: TextStyle(color: ShopColors.text)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep order', style: TextStyle(color: ShopColors.muted)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Cancel order',
                style: TextStyle(color: ShopColors.red, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
    if (ok != true || !mounted || _cancelling) return;
    setState(() => _cancelling = true);
    try {
      final o = await ShoppingRepository.instance.cancelOrder(widget.orderNo);
      if (!mounted) return;
      setState(() { _o = o; _cancelling = false; _changed = true; });
      showShopSnack(context, 'Order cancelled');
    } on ShopException catch (e) {
      if (!mounted) return;
      setState(() => _cancelling = false);
      showShopSnack(context, e.message, error: true);
      _load();
    } catch (_) {
      if (!mounted) return;
      setState(() => _cancelling = false);
      showShopSnack(context, 'Could not cancel the order.', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.pop(_changed);
      },
      child: ShopPage(
        appBar: shopAppBar(context, 'Order Details'),
        child: _loading
            ? const Center(child: CircularProgressIndicator(color: ShopColors.violet))
            : _error != null
                ? Center(child: ShopStateView.error(_error!, _load))
                : RefreshIndicator(
                    color: ShopColors.violet,
                    onRefresh: _load,
                    child: _content(_o!),
                  ),
      ),
    );
  }

  Widget _content(ShopOrder o) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
      children: [
        ShopCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                child: Text(o.orderNo,
                    style: const TextStyle(color: ShopColors.ink, fontSize: 17, fontWeight: FontWeight.w900)),
              ),
              OrderStatusChip(o.status),
            ]),
            const SizedBox(height: 4),
            Text('Placed ${shopDateFmt.format(o.placedAt)}',
                style: const TextStyle(color: ShopColors.muted, fontSize: 12.5)),
          ]),
        ),
        const SizedBox(height: 12),
        _section('Status', _timeline(o)),
        const SizedBox(height: 12),
        _section('Items', Column(children: [
          for (final i in o.items) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(width: 54, height: 54,
                      child: ProductImage(url: i.imageUrl, cacheWidth: 54, iconSize: 20)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(i.name, maxLines: 2, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: ShopColors.ink, fontSize: 13.5, fontWeight: FontWeight.w700)),
                    Text([if (i.variantText.isNotEmpty) i.variantText, '${i.qty} × ${formatTaka(i.unitPrice)}'].join(' · '),
                        style: const TextStyle(color: ShopColors.muted, fontSize: 12)),
                  ]),
                ),
                Text(formatTaka(i.lineTotal),
                    style: const TextStyle(color: ShopColors.ink, fontSize: 14, fontWeight: FontWeight.w800)),
              ]),
            ),
            // Review action under the item — only for delivered orders
            if (o.status == OrderStatus.delivered && (i.isReviewed || (i.canReview && i.id != null)))
              _ReviewAction(item: i, onWrite: () => _writeReview(i)),
          ],
          const Divider(height: 20, color: ShopColors.line),
          _amount('Subtotal', o.subtotal),
          _amount('Delivery fee', o.deliveryFee),
          _amount('Total', o.total, bold: true),
          const SizedBox(height: 4),
          Row(children: [
            const Text('Payment', style: TextStyle(color: ShopColors.text, fontSize: 14)),
            const Spacer(),
            Text(o.paymentLabel, style: const TextStyle(color: ShopColors.ink, fontSize: 14, fontWeight: FontWeight.w700)),
          ]),
        ])),
        const SizedBox(height: 12),
        _section('Delivery address', Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (o.customerName != null)
            Text(o.customerName!, style: const TextStyle(color: ShopColors.ink, fontSize: 14.5, fontWeight: FontWeight.w800)),
          if (o.phone != null)
            Text(o.phone!, style: const TextStyle(color: ShopColors.text, fontSize: 13.5)),
          const SizedBox(height: 4),
          Text(o.fullAddress, style: const TextStyle(color: ShopColors.text, fontSize: 13.5, height: 1.4)),
          if (o.note != null) ...[
            const SizedBox(height: 4),
            Text('Note: ${o.note}', style: const TextStyle(color: ShopColors.muted, fontSize: 12.5)),
          ],
        ])),
        if (o.canCancel && o.status == OrderStatus.pending) ...[
          const SizedBox(height: 20),
          ShopOutlineButton(
            label: 'Cancel Order',
            icon: Icons.close_rounded,
            color: ShopColors.red,
            loading: _cancelling,
            onTap: _cancel,
          ),
        ],
      ],
    );
  }

  Widget _section(String title, Widget child) => ShopCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(color: ShopColors.ink, fontSize: 15.5, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          child,
        ]),
      );

  Widget _amount(String label, int v, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(children: [
          Text(label, style: TextStyle(color: bold ? ShopColors.ink : ShopColors.text,
              fontSize: bold ? 15.5 : 14, fontWeight: bold ? FontWeight.w800 : FontWeight.w500)),
          const Spacer(),
          Text(formatTaka(v), style: TextStyle(color: bold ? ShopColors.purple : ShopColors.ink,
              fontSize: bold ? 17 : 14, fontWeight: bold ? FontWeight.w900 : FontWeight.w700)),
        ]),
      );

  Widget _timeline(ShopOrder o) {
    final logged = {for (final l in o.logs) l.status: l};
    final steps = o.status == OrderStatus.cancelled
        ? [...o.logs.map((l) => l.status)]
        : _flow;
    final reached = o.status == OrderStatus.cancelled ? steps.length - 1 : _flow.indexOf(o.status);
    return Column(children: [
      for (var i = 0; i < steps.length; i++)
        _TimelineRow(
          label: steps[i].label,
          time: logged[steps[i]] == null ? null : shopDateFmt.format(logged[steps[i]]!.at),
          note: logged[steps[i]]?.note,
          done: i <= reached,
          color: steps[i] == OrderStatus.cancelled ? ShopColors.red : ShopColors.violet,
          last: i == steps.length - 1,
        ),
    ]);
  }
}

/// "Write a Review" button or "Reviewed ✓" under an order item.
class _ReviewAction extends StatelessWidget {
  const _ReviewAction({required this.item, required this.onWrite});
  final OrderItem item;
  final VoidCallback onWrite;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 64, bottom: 6),
      child: Align(
        alignment: Alignment.centerLeft,
        child: item.isReviewed
            ? Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFECFDF3),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Text('Reviewed ✓',
                      style: TextStyle(color: Color(0xFF166534), fontSize: 12.5, fontWeight: FontWeight.w800)),
                  if (item.reviewRating != null) ...[
                    const SizedBox(width: 6),
                    const Icon(Icons.star_rounded, color: ShopColors.star, size: 14),
                    Text('${item.reviewRating}',
                        style: const TextStyle(color: ShopColors.text, fontSize: 12.5, fontWeight: FontWeight.w700)),
                  ],
                ]),
              )
            : SizedBox(
                height: 34,
                child: OutlinedButton.icon(
                  onPressed: onWrite,
                  icon: const Icon(Icons.rate_review_outlined, size: 16),
                  label: const Text('Write a Review', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: ShopColors.violet,
                    side: BorderSide(color: ShopColors.violet.withValues(alpha: 0.6)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                ),
              ),
      ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({
    required this.label,
    required this.done,
    required this.color,
    required this.last,
    this.time,
    this.note,
  });

  final String  label;
  final String? time;
  final String? note;
  final bool    done;
  final Color   color;
  final bool    last;

  @override
  Widget build(BuildContext context) {
    final c = done ? color : ShopColors.line;
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(
          width: 24,
          child: Column(children: [
            Container(
              width: 18, height: 18,
              decoration: BoxDecoration(color: c, shape: BoxShape.circle),
              child: done ? const Icon(Icons.check_rounded, color: Colors.white, size: 12) : null,
            ),
            if (!last) Expanded(child: Container(width: 2, color: c)),
          ]),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(bottom: last ? 0 : 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: TextStyle(
                  color: done ? ShopColors.ink : ShopColors.muted, fontSize: 14, fontWeight: FontWeight.w700)),
              if (time != null)
                Text(time!, style: const TextStyle(color: ShopColors.muted, fontSize: 12)),
              if (note != null)
                Text(note!, style: const TextStyle(color: ShopColors.text, fontSize: 12)),
            ]),
          ),
        ),
      ]),
    );
  }
}
