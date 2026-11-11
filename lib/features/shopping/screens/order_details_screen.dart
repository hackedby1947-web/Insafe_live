import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../models/shopping_models.dart';
import '../shopping_theme.dart';
import '../widgets/glass_card.dart';
import '../widgets/product_image.dart';
import '../widgets/small_widgets.dart';
import 'cart_screen.dart' show SummaryRow;

/// Order details: status timeline, items, delivery info, payment, totals.
class OrderDetailsScreen extends StatelessWidget {
  const OrderDetailsScreen({super.key, required this.order});

  final Order order;

  static final _date = DateFormat('d MMM yyyy, h:mm a');

  @override
  Widget build(BuildContext context) {
    final s = shopScale(context);
    final o = order;
    final c = o.customer;

    Widget title(String t, IconData icon) => Padding(
          padding: EdgeInsets.only(bottom: 10 * s, top: 16 * s, left: 2 * s),
          child: Row(children: [
            Icon(icon, color: ShopColors.violetHi, size: 20 * s),
            SizedBox(width: 8 * s),
            Text(t, style: TextStyle(color: Colors.white, fontSize: 16 * s, fontWeight: FontWeight.w800)),
          ]),
        );

    Widget info(String label, String value) => Padding(
          padding: EdgeInsets.only(bottom: 8 * s),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 92 * s,
                child: Text(label, style: TextStyle(color: ShopColors.muted, fontSize: 13 * s)),
              ),
              Expanded(
                child: Text(value,
                    style: TextStyle(color: Colors.white, fontSize: 13.5 * s, height: 1.35)),
              ),
            ],
          ),
        );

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
                  const ShopTopBar(title: 'Order Details'),
                  Expanded(
                    child: ListView(
                      padding: EdgeInsets.fromLTRB(14 * s, 4 * s, 14 * s, 24 * s),
                      children: [
                        GlassCard(
                          glow: true,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(o.id,
                                        style: TextStyle(
                                            color: Colors.white, fontSize: 17 * s,
                                            fontWeight: FontWeight.w900)),
                                  ),
                                  OrderStatusChip(status: o.status),
                                ],
                              ),
                              SizedBox(height: 4 * s),
                              Text('Placed on ${_date.format(o.createdAt)}',
                                  style: TextStyle(color: ShopColors.muted, fontSize: 12.5 * s)),
                              SizedBox(height: 16 * s),
                              _StatusTimeline(status: o.status),
                            ],
                          ),
                        ),
                        title('Items (${o.itemCount})', Icons.shopping_bag_rounded),
                        GlassCard(
                          padding: EdgeInsets.all(10 * s),
                          child: Column(
                            children: [
                              for (final i in o.items)
                                Padding(
                                  padding: EdgeInsets.symmetric(vertical: 5 * s),
                                  child: Row(
                                    children: [
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(12),
                                        child: SizedBox(
                                          width: 54 * s, height: 54 * s,
                                          child: ProductImage(
                                            url: i.product.images.isEmpty ? '' : i.product.images.first,
                                            seed: i.product.id.hashCode,
                                            iconSize: 22 * s,
                                          ),
                                        ),
                                      ),
                                      SizedBox(width: 10 * s),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(i.product.name,
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                    color: Colors.white, fontSize: 13.5 * s,
                                                    fontWeight: FontWeight.w600)),
                                            SizedBox(height: 2 * s),
                                            Text(
                                              '${i.quantity} × ${formatTaka(i.product.finalPrice)}'
                                              '${i.variantText.isEmpty ? '' : '  ·  ${i.variantText}'}',
                                              style: TextStyle(color: ShopColors.muted, fontSize: 12 * s),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Text(formatTaka(i.lineTotal),
                                          style: TextStyle(
                                              color: Colors.white, fontSize: 14 * s,
                                              fontWeight: FontWeight.w700)),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                        title('Delivery information', Icons.location_on_rounded),
                        GlassCard(
                          child: Column(
                            children: [
                              info('Name', c.fullName),
                              info('Phone', c.phone),
                              info('Address', '${c.address}, ${c.area}, ${c.district}'),
                              info('Delivery', '${o.delivery.label} (${o.delivery.eta})'),
                              if (c.note != null) info('Note', c.note!),
                            ],
                          ),
                        ),
                        title('Payment', Icons.payments_rounded),
                        GlassCard(
                          child: Column(
                            children: [
                              info('Method', o.paymentMethod.label),
                              SizedBox(height: 4 * s),
                              SummaryRow(label: 'Subtotal', value: formatTaka(o.subtotal)),
                              SizedBox(height: 6 * s),
                              SummaryRow(label: 'Delivery charge', value: formatTaka(o.deliveryCharge)),
                              SizedBox(height: 10 * s),
                              SummaryRow(label: 'Total', value: formatTaka(o.total), strong: true),
                            ],
                          ),
                        ),
                      ],
                    ),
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

/// Pending → Confirmed → Shipped → Delivered (Cancelled shown on its own).
class _StatusTimeline extends StatelessWidget {
  const _StatusTimeline({required this.status});

  final OrderStatus status;

  static const _steps = [
    OrderStatus.pending, OrderStatus.confirmed, OrderStatus.shipped, OrderStatus.delivered,
  ];

  @override
  Widget build(BuildContext context) {
    final s = shopScale(context);
    if (status == OrderStatus.cancelled) {
      return Row(
        children: [
          Icon(Icons.cancel_rounded, color: ShopColors.red, size: 22 * s),
          SizedBox(width: 8 * s),
          Text('This order was cancelled',
              style: TextStyle(color: ShopColors.red, fontSize: 14 * s, fontWeight: FontWeight.w700)),
        ],
      );
    }
    final current = _steps.indexOf(status);
    return Row(
      children: [
        for (var i = 0; i < _steps.length; i++) ...[
          if (i > 0)
            Expanded(
              child: Container(
                height: 3,
                margin: EdgeInsets.only(bottom: 20 * s),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(2),
                  gradient: i <= current ? ShopColors.primaryGradient : null,
                  color: i <= current ? null : Colors.white12,
                ),
              ),
            ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 24 * s, height: 24 * s,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: i <= current ? ShopColors.primaryGradient : null,
                  color: i <= current ? null : const Color(0x332A1260),
                  border: Border.all(color: i <= current ? Colors.white54 : ShopColors.borderLo),
                  boxShadow: i == current
                      ? [BoxShadow(color: ShopColors.pink.withValues(alpha: 0.5), blurRadius: 10)]
                      : null,
                ),
                child: Icon(i < current ? Icons.check_rounded : Icons.circle,
                    size: (i < current ? 15 : 7) * s,
                    color: i <= current ? Colors.white : Colors.white24),
              ),
              SizedBox(height: 6 * s),
              Text(_steps[i].label,
                  style: TextStyle(
                    color: i <= current ? Colors.white : ShopColors.muted,
                    fontSize: 10.5 * s,
                    fontWeight: i == current ? FontWeight.w800 : FontWeight.w500,
                  )),
            ],
          ),
        ],
      ],
    );
  }
}
