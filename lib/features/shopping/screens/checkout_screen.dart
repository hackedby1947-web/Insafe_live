import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../bloc/cart_bloc.dart';
import '../data/shopping_repository.dart';
import '../models/shopping_models.dart';
import '../shopping_routes.dart';
import '../shopping_theme.dart';
import '../widgets/glass_card.dart';
import '../widgets/gradient_button.dart';
import '../widgets/small_widgets.dart';
import 'cart_screen.dart' show SummaryRow;

/// Checkout: delivery info (validated), delivery option, payment method,
/// order summary, Place Order.
class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key, this.buyNowItems});

  /// "Order Now" from product details (one item). Null → the whole cart.
  final List<CartItem>? buyNowItems;

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _form    = GlobalKey<FormState>();
  final _name    = TextEditingController();
  final _phone   = TextEditingController();
  final _area    = TextEditingController();
  final _address = TextEditingController();
  final _note    = TextEditingController();
  final _repo    = ShoppingRepository.instance;

  String?         _district;
  DeliveryOption  _delivery = DeliveryOption.insideDhaka;
  PaymentMethod   _payment  = PaymentMethod.cashOnDelivery;
  bool            _placing  = false;

  bool get _fromCart => widget.buyNowItems == null;

  @override
  void dispose() {
    for (final c in [_name, _phone, _area, _address, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  List<CartItem> _items(CartState cart) => widget.buyNowItems ?? cart.items;

  Future<void> _placeOrder(List<CartItem> items) async {
    FocusScope.of(context).unfocus();
    if (!(_form.currentState?.validate() ?? false)) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(
          content: Text('Please fix the highlighted fields'),
          backgroundColor: Color(0xFF7F1D1D),
        ));
      return;
    }
    setState(() => _placing = true);
    try {
      // TODO: connect API — placeOrder on the API repository (and start the
      // bKash / Nagad payment flow here when payments are added).
      final order = await _repo.placeOrder(OrderRequest(
        items: items,
        customer: CustomerInfo(
          fullName: _name.text.trim(),
          phone:    _phone.text.trim(),
          district: _district!,
          area:     _area.text.trim(),
          address:  _address.text.trim(),
          note:     _note.text.trim().isEmpty ? null : _note.text.trim(),
        ),
        delivery:      _delivery,
        paymentMethod: _payment,
      ));
      if (!mounted) return;
      if (_fromCart) context.read<CartBloc>().add(CartCleared());
      context.pushReplacement(ShoppingPaths.success, extra: order);
    } catch (e) {
      if (!mounted) return;
      setState(() => _placing = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Could not place the order: $e'),
        backgroundColor: const Color(0xFF7F1D1D),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = shopScale(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: ShopColors.bgTop,
        resizeToAvoidBottomInset: true,
        body: Stack(
          children: [
            const Positioned.fill(child: ShoppingBackground()),
            SafeArea(
              child: BlocBuilder<CartBloc, CartState>(
                builder: (context, cart) {
                  final items    = _items(cart);
                  final subtotal = items.fold<int>(0, (n, i) => n + i.lineTotal);
                  final delivery = _repo.deliveryCharge(_delivery);
                  if (items.isEmpty) {
                    return Column(children: [
                      const ShopTopBar(title: 'Checkout'),
                      Expanded(
                        child: ShopMessage(
                          icon: Icons.shopping_cart_outlined,
                          title: 'Nothing to check out',
                          action: SizedBox(
                            width: 220 * s,
                            child: GradientButton(
                              label: 'Continue Shopping',
                              onTap: () => popToShoppingHome(context),
                            ),
                          ),
                        ),
                      ),
                    ]);
                  }
                  return Column(
                    children: [
                      const ShopTopBar(title: 'Checkout'),
                      Expanded(
                        child: Form(
                          key: _form,
                          child: ListView(
                            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                            padding: EdgeInsets.fromLTRB(14 * s, 4 * s, 14 * s, 16 * s),
                            children: [
                              _section('Delivery information', Icons.location_on_rounded, s),
                              GlassCard(child: _deliveryFields(s)),
                              SizedBox(height: 18 * s),
                              _section('Delivery option', Icons.local_shipping_rounded, s),
                              Row(
                                children: [
                                  for (final o in DeliveryOption.values) ...[
                                    if (o != DeliveryOption.values.first) SizedBox(width: 10 * s),
                                    Expanded(
                                      child: _OptionCard(
                                        selected: _delivery == o,
                                        title: o.label,
                                        subtitle: '${formatTaka(_repo.deliveryCharge(o))} · ${o.eta}',
                                        icon: o == DeliveryOption.insideDhaka
                                            ? Icons.location_city_rounded
                                            : Icons.map_rounded,
                                        onTap: () => setState(() => _delivery = o),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              SizedBox(height: 18 * s),
                              _section('Payment method', Icons.payments_rounded, s),
                              for (final m in PaymentMethod.values) ...[
                                _PaymentCard(
                                  method: m,
                                  selected: _payment == m,
                                  onTap: () => setState(() => _payment = m),
                                ),
                                SizedBox(height: 10 * s),
                              ],
                              SizedBox(height: 8 * s),
                              _section('Order summary', Icons.receipt_long_rounded, s),
                              GlassCard(
                                glow: true,
                                child: Column(
                                  children: [
                                    for (final i in items) ...[
                                      Row(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              '${i.quantity} × ${i.product.name}'
                                              '${i.variantText.isEmpty ? '' : '\n${i.variantText}'}',
                                              style: TextStyle(
                                                  color: ShopColors.lavender, fontSize: 13 * s, height: 1.35),
                                            ),
                                          ),
                                          SizedBox(width: 10 * s),
                                          Text(formatTaka(i.lineTotal),
                                              style: TextStyle(
                                                  color: Colors.white, fontSize: 13.5 * s,
                                                  fontWeight: FontWeight.w600)),
                                        ],
                                      ),
                                      SizedBox(height: 8 * s),
                                    ],
                                    const Divider(color: ShopColors.borderLo, height: 12),
                                    SizedBox(height: 4 * s),
                                    SummaryRow(label: 'Subtotal', value: formatTaka(subtotal)),
                                    SizedBox(height: 6 * s),
                                    SummaryRow(
                                        label: 'Delivery (${_delivery.label})',
                                        value: formatTaka(delivery)),
                                    SizedBox(height: 10 * s),
                                    SummaryRow(
                                        label: 'Total', value: formatTaka(subtotal + delivery), strong: true),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.fromLTRB(14 * s, 6 * s, 14 * s, 12 * s),
                        child: GradientButton(
                          label: 'Place Order  •  ${formatTaka(subtotal + delivery)}',
                          icon: Icons.check_circle_rounded,
                          loading: _placing,
                          onTap: () => _placeOrder(items),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _section(String title, IconData icon, double s) => Padding(
        padding: EdgeInsets.only(bottom: 10 * s, left: 2 * s),
        child: Row(
          children: [
            Icon(icon, color: ShopColors.violetHi, size: 20 * s),
            SizedBox(width: 8 * s),
            Text(title,
                style: TextStyle(color: Colors.white, fontSize: 16 * s, fontWeight: FontWeight.w800)),
          ],
        ),
      );

  Widget _deliveryFields(double s) {
    final style = TextStyle(color: Colors.white, fontSize: 14.5 * s);
    final gap   = SizedBox(height: 12 * s);
    return Column(
      children: [
        TextFormField(
          controller: _name,
          style: style,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          decoration: shopFieldDecoration(hint: 'Full name', icon: Icons.person_rounded),
          validator: (v) {
            final t = v?.trim() ?? '';
            if (t.isEmpty) return 'Please enter your full name';
            if (t.length < 3) return 'Name is too short';
            return null;
          },
        ),
        gap,
        TextFormField(
          controller: _phone,
          style: style,
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.next,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(11),
          ],
          decoration: shopFieldDecoration(hint: 'Phone (01XXXXXXXXX)', icon: Icons.phone_rounded),
          validator: (v) {
            final t = v?.trim() ?? '';
            if (t.isEmpty) return 'Please enter your phone number';
            if (!RegExp(r'^01[3-9]\d{8}$').hasMatch(t)) {
              return 'Enter a valid 11-digit number starting with 01';
            }
            return null;
          },
        ),
        gap,
        DropdownButtonFormField<String>(
          initialValue: _district,
          isExpanded: true,
          dropdownColor: const Color(0xFF1E1035),
          menuMaxHeight: 360,
          style: style,
          iconEnabledColor: ShopColors.lavender,
          decoration: shopFieldDecoration(hint: 'District', icon: Icons.location_city_rounded),
          items: [
            for (final d in kBdDistricts)
              DropdownMenuItem(value: d, child: Text(d, style: style)),
          ],
          onChanged: (v) => setState(() {
            _district = v;
            // Convenience: Dhaka → inside Dhaka delivery.
            _delivery = v == 'Dhaka' ? DeliveryOption.insideDhaka : DeliveryOption.outsideDhaka;
          }),
          validator: (v) => v == null ? 'Please select your district' : null,
        ),
        gap,
        TextFormField(
          controller: _area,
          style: style,
          textInputAction: TextInputAction.next,
          decoration: shopFieldDecoration(hint: 'Area / Thana', icon: Icons.place_rounded),
          validator: (v) => (v?.trim().isEmpty ?? true) ? 'Please enter your area' : null,
        ),
        gap,
        TextFormField(
          controller: _address,
          style: style,
          minLines: 2,
          maxLines: 3,
          textInputAction: TextInputAction.newline,
          decoration: shopFieldDecoration(
              hint: 'Full address (house, road, landmark)', icon: Icons.home_rounded),
          validator: (v) {
            final t = v?.trim() ?? '';
            if (t.isEmpty) return 'Please enter your full address';
            if (t.length < 8) return 'Please add a bit more detail';
            return null;
          },
        ),
        gap,
        TextFormField(
          controller: _note,
          style: style,
          maxLines: 2,
          decoration: shopFieldDecoration(hint: 'Note (optional)', icon: Icons.sticky_note_2_rounded),
        ),
      ],
    );
  }
}

class _OptionCard extends StatelessWidget {
  const _OptionCard({
    required this.selected,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  final bool         selected;
  final String       title;
  final String       subtitle;
  final IconData     icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = shopScale(context);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.all(12 * s),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: selected ? const Color(0x664C1D95) : const Color(0x80150A2E),
          border: Border.all(
            color: selected ? ShopColors.violetHi : ShopColors.borderLo,
            width: selected ? 1.6 : 1,
          ),
          boxShadow: selected
              ? [BoxShadow(color: ShopColors.violetHi.withValues(alpha: 0.35), blurRadius: 12)]
              : null,
        ),
        child: Row(
          children: [
            Icon(icon, color: selected ? ShopColors.gold : ShopColors.lavender, size: 22 * s),
            SizedBox(width: 8 * s),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(title,
                        style: TextStyle(
                            color: Colors.white, fontSize: 14 * s, fontWeight: FontWeight.w700)),
                  ),
                  SizedBox(height: 2 * s),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(subtitle,
                        style: TextStyle(color: ShopColors.muted, fontSize: 12 * s)),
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

class _PaymentCard extends StatelessWidget {
  const _PaymentCard({required this.method, required this.selected, required this.onTap});

  final PaymentMethod method;
  final bool          selected;
  final VoidCallback  onTap;

  @override
  Widget build(BuildContext context) {
    final s = shopScale(context);
    final (String? asset, IconData icon, String sub) = switch (method) {
      PaymentMethod.cashOnDelivery => (null, Icons.payments_rounded, 'Pay when you receive the parcel'),
      PaymentMethod.bkash          => ('assets/images/bkash.png', Icons.account_balance_wallet_rounded, 'Pay with bKash'),
      PaymentMethod.nagad          => ('assets/images/nagad.png', Icons.account_balance_wallet_rounded, 'Pay with Nagad'),
    };
    final fallback = Icon(icon, color: ShopColors.gold, size: 24 * s);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.symmetric(horizontal: 14 * s, vertical: 12 * s),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: selected ? const Color(0x664C1D95) : const Color(0x80150A2E),
          border: Border.all(
            color: selected ? ShopColors.violetHi : ShopColors.borderLo,
            width: selected ? 1.6 : 1,
          ),
          boxShadow: selected
              ? [BoxShadow(color: ShopColors.violetHi.withValues(alpha: 0.35), blurRadius: 12)]
              : null,
        ),
        child: Row(
          children: [
            Container(
              width: 44 * s, height: 44 * s,
              padding: EdgeInsets.all(6 * s),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: asset == null ? const Color(0x33FFC93C) : Colors.white,
              ),
              child: asset == null
                  ? fallback
                  : Image.asset(asset, fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => fallback),
            ),
            SizedBox(width: 12 * s),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(method.label,
                      style: TextStyle(color: Colors.white, fontSize: 15 * s, fontWeight: FontWeight.w700)),
                  SizedBox(height: 2 * s),
                  Text(sub, style: TextStyle(color: ShopColors.muted, fontSize: 12 * s)),
                ],
              ),
            ),
            Icon(
              selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
              color: selected ? ShopColors.violetHi : ShopColors.muted,
              size: 22 * s,
            ),
          ],
        ),
      ),
    );
  }
}

/// The 64 districts of Bangladesh.
const kBdDistricts = <String>[
  'Bagerhat', 'Bandarban', 'Barguna', 'Barishal', 'Bhola', 'Bogura',
  'Brahmanbaria', 'Chandpur', 'Chapainawabganj', 'Chattogram', 'Chuadanga',
  "Cox's Bazar", 'Cumilla', 'Dhaka', 'Dinajpur', 'Faridpur', 'Feni',
  'Gaibandha', 'Gazipur', 'Gopalganj', 'Habiganj', 'Jamalpur', 'Jashore',
  'Jhalokathi', 'Jhenaidah', 'Joypurhat', 'Khagrachhari', 'Khulna',
  'Kishoreganj', 'Kurigram', 'Kushtia', 'Lakshmipur', 'Lalmonirhat',
  'Madaripur', 'Magura', 'Manikganj', 'Meherpur', 'Moulvibazar',
  'Munshiganj', 'Mymensingh', 'Naogaon', 'Narail', 'Narayanganj',
  'Narsingdi', 'Natore', 'Netrokona', 'Nilphamari', 'Noakhali', 'Pabna',
  'Panchagarh', 'Patuakhali', 'Pirojpur', 'Rajbari', 'Rajshahi',
  'Rangamati', 'Rangpur', 'Satkhira', 'Shariatpur', 'Sherpur', 'Sirajganj',
  'Sunamganj', 'Sylhet', 'Tangail', 'Thakurgaon',
];
