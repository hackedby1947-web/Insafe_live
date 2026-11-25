import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../bloc/cart_bloc.dart';
import '../data/bd_locations.dart';
import '../data/shopping_repository.dart';
import '../models/shopping_models.dart';
import '../shopping_routes.dart';
import '../shopping_theme.dart';
import '../widgets/product_image.dart';
import '../widgets/small_widgets.dart';

/// Checkout. [buyNowItems] = "Buy Now" from a product (the cart is left
/// alone); null = order the whole cart.
class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key, this.buyNowItems});
  final List<BuyNowLine>? buyNowItems;

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _form    = GlobalKey<FormState>();
  final _name    = TextEditingController();
  final _phone   = TextEditingController();
  final _address = TextEditingController();
  String? _division;
  String? _district;

  bool _placing = false;
  Map<String, String> _serverErrors = {};

  /// One key per checkout: retries / double taps can never create 2 orders.
  late final String _idempotencyKey = _randomKey();

  static final _bdPhone = RegExp(r'^01[3-9]\d{8}$');

  static String _randomKey() {
    final r = Random.secure();
    return List.generate(32, (_) => r.nextInt(16).toRadixString(16)).join();
  }

  @override
  void dispose() {
    for (final c in [_name, _phone, _address]) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _isBuyNow => widget.buyNowItems != null;

  Future<void> _place() async {
    if (_placing) return;
    setState(() => _serverErrors = {});
    if (!(_form.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() => _placing = true);
    try {
      final order = await ShoppingRepository.instance.placeOrder(PlaceOrderRequest(
        idempotencyKey: _idempotencyKey,
        buyNow: widget.buyNowItems,
        address: DeliveryAddress(
          fullName:    _name.text.trim(),
          phone:       _phone.text.trim(),
          division:    _division!,
          district:    _district!,
          addressLine: _address.text.trim(),
        ),
      ));
      if (!mounted) return;
      final cart = context.read<CartBloc>();
      _isBuyNow ? cart.load() : cart.clearLocal();
      // Success is shown only after the server confirmed the order.
      context.pushReplacement(ShoppingPaths.success, extra: order);
    } on ShopException catch (e) {
      if (!mounted) return;
      setState(() => _placing = false);
      switch (e.kind) {
        case ShopErrorKind.validation:
          setState(() => _serverErrors = e.fieldErrors);
          _form.currentState?.validate();
          showShopSnack(context, e.message, error: true);
        case ShopErrorKind.outOfStock:
          context.read<CartBloc>().load();
          _showStockDialog(e);
        default:
          showShopSnack(context, e.message, error: true);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _placing = false);
      showShopSnack(context, 'Could not place the order. Please try again.', error: true);
    }
  }

  void _showStockDialog(ShopException e) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Not enough stock',
            style: TextStyle(color: ShopColors.ink, fontWeight: FontWeight.w800)),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(e.message, style: const TextStyle(color: ShopColors.text)),
          const SizedBox(height: 8),
          for (final i in e.outOfStock)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text('• ${i.name}: ${i.available <= 0 ? 'out of stock' : 'only ${i.available} left'}',
                  style: const TextStyle(color: ShopColors.red, fontWeight: FontWeight.w700)),
            ),
        ]),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              if (!_isBuyNow) context.pop(); // back to the cart to fix it
            },
            child: Text(_isBuyNow ? 'OK' : 'Edit cart',
                style: const TextStyle(color: ShopColors.violet, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }

  String? _err(String key, String? local) => local ?? _serverErrors[key];

  @override
  Widget build(BuildContext context) {
    return ShopPage(
      appBar: shopAppBar(context, 'Checkout'),
      child: BlocBuilder<CartBloc, CartState>(
        builder: (context, st) {
          final lines = _isBuyNow
              ? widget.buyNowItems!.map((l) => _Line(l.product.name, l.product.imageUrl, l.variantText, l.qty, l.lineTotal)).toList()
              : st.cart.items.map((l) => _Line(l.name, l.imageUrl, l.variantText, l.qty, l.lineTotal)).toList();
          final subtotal = lines.fold<int>(0, (n, l) => n + l.total);
          final fee      = st.cart.deliveryFee;
          if (!_isBuyNow && st.cart.isEmpty && st.loaded) {
            return const Center(
              child: ShopStateView(icon: Icons.shopping_cart_outlined, title: 'Your cart is empty'),
            );
          }
          return Form(
            key: _form,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
              children: [
                const _Title('Delivery details'),
                ShopCard(
                  child: Column(children: [
                    TextFormField(
                      controller: _name,
                      style: shopInputStyle,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      maxLength: 100,
                      buildCounter: _noCounter,
                      decoration: shopFieldDecoration(hint: 'Your full name', label: 'Full name', icon: Icons.person_outline_rounded),
                      validator: (v) => _err('customer_name',
                          (v ?? '').trim().length < 2 ? 'Please enter your full name' : null),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _phone,
                      style: shopInputStyle,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      maxLength: 11,
                      buildCounter: _noCounter,
                      decoration: shopFieldDecoration(hint: '01XXXXXXXXX', label: 'Mobile number', icon: Icons.phone_outlined),
                      validator: (v) => _err('phone',
                          _bdPhone.hasMatch((v ?? '').trim()) ? null : 'Enter a valid number like 01XXXXXXXXX'),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: _division,
                      isExpanded: true,
                      dropdownColor: Colors.white,
                      style: shopInputStyle,
                      iconEnabledColor: ShopColors.violet,
                      decoration: shopFieldDecoration(hint: 'Select division', label: 'Division', icon: Icons.map_outlined),
                      items: [
                        for (final d in bdDivisions.keys)
                          DropdownMenuItem(value: d, child: Text(d)),
                      ],
                      onChanged: (v) => setState(() { _division = v; _district = null; }),
                      validator: (v) => _err('division', v == null ? 'Please select a division' : null),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      key: ValueKey(_division),
                      initialValue: _district,
                      isExpanded: true,
                      dropdownColor: Colors.white,
                      style: shopInputStyle,
                      iconEnabledColor: ShopColors.violet,
                      decoration: shopFieldDecoration(hint: 'Select district', label: 'District', icon: Icons.location_city_outlined),
                      items: [
                        for (final d in bdDivisions[_division] ?? const <String>[])
                          DropdownMenuItem(value: d, child: Text(d)),
                      ],
                      onChanged: _division == null ? null : (v) => setState(() => _district = v),
                      validator: (v) => _err('district', v == null ? 'Please select a district' : null),
                    ),

                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _address,
                      style: shopInputStyle,
                      minLines: 2,
                      maxLines: 3,
                      maxLength: 255,
                      buildCounter: _noCounter,
                      decoration: shopFieldDecoration(hint: 'House, road, village, landmark', label: 'Full address', icon: Icons.home_outlined),
                      validator: (v) => _err('address_line',
                          (v ?? '').trim().length < 5 ? 'Please enter the full address' : null),
                    ),
                    const SizedBox(height: 12),
                    const _WhatsAppHelp(),
                  ]),
                ),
                const SizedBox(height: 18),
                const _Title('Order summary'),
                ShopCard(
                  child: Column(children: [
                    for (final l in lines) _SummaryLine(l),
                    const Divider(height: 22, color: ShopColors.line),
                    _AmountRow('Subtotal', formatTaka(subtotal)),
                    _AmountRow('Delivery fee', formatTaka(fee)),
                    const SizedBox(height: 4),
                    _AmountRow('Total', formatTaka(subtotal + fee), bold: true),
                    const SizedBox(height: 6),
                    const Text('The final amount is confirmed by the shop when you place the order.',
                        style: TextStyle(color: ShopColors.muted, fontSize: 11.5)),
                  ]),
                ),
                const SizedBox(height: 18),
                const _Title('Payment'),
                ShopCard(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(children: [
                    Container(
                      width: 40, height: 40,
                      decoration: BoxDecoration(color: ShopColors.lilac, borderRadius: BorderRadius.circular(12)),
                      child: const Icon(Icons.payments_outlined, color: ShopColors.violet),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('Cash on Delivery',
                            style: TextStyle(color: ShopColors.ink, fontSize: 15, fontWeight: FontWeight.w800)),
                        Text('Pay when you receive the parcel',
                            style: TextStyle(color: ShopColors.muted, fontSize: 12.5)),
                      ]),
                    ),
                    const Icon(Icons.radio_button_checked_rounded, color: ShopColors.violet),
                  ]),
                ),
                const SizedBox(height: 22),
                ShopButton(
                  label: 'Place Order • ${formatTaka(subtotal + fee)}',
                  icon: Icons.check_circle_outline_rounded,
                  loading: _placing,
                  onTap: lines.isEmpty ? null : _place,
                  height: 52,
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  static Widget? _noCounter(BuildContext _, {required int currentLength, required bool isFocused, required int? maxLength}) => null;
}

/// Shop support WhatsApp number shown on the checkout form.
/// TODO(owner): put the real number here (01XXXXXXXXX). While it is empty the
/// help line is shown without a number.
const kShopWhatsAppNumber = '';

/// "অর্ডার করতে সমস্যা হলে WhatsApp করুন" — tap opens WhatsApp chat.
class _WhatsAppHelp extends StatelessWidget {
  const _WhatsAppHelp();

  Future<void> _open(BuildContext context) async {
    if (kShopWhatsAppNumber.isEmpty) return;
    var n = kShopWhatsAppNumber.replaceAll(RegExp(r'[\s\-()+]'), '');
    if (n.startsWith('0')) n = '88$n'; // 01XXXXXXXXX → 8801XXXXXXXXX
    final url = Uri.parse('https://wa.me/$n?text=${Uri.encodeComponent('আমি অর্ডার করতে সমস্যায় পড়েছি।')}');
    try {
      final ok = await launchUrl(url, mode: LaunchMode.externalApplication);
      if (!ok && context.mounted) showShopSnack(context, 'Could not open WhatsApp', error: true);
    } catch (_) {
      if (context.mounted) showShopSnack(context, 'Could not open WhatsApp', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    const green = Color(0xFF16A34A);
    return InkWell(
      onTap: kShopWhatsAppNumber.isEmpty ? null : () => _open(context),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFECFDF3),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFBBF7D0)),
        ),
        child: Row(children: [
          const Icon(Icons.chat_rounded, color: green, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text.rich(
              TextSpan(children: [
                const TextSpan(text: 'অর্ডার করতে সমস্যা হলে WhatsApp করুন'),
                if (kShopWhatsAppNumber.isNotEmpty)
                  TextSpan(
                    text: ': $kShopWhatsAppNumber',
                    style: const TextStyle(fontWeight: FontWeight.w800, decoration: TextDecoration.underline),
                  ),
              ]),
              style: const TextStyle(color: Color(0xFF166534), fontSize: 13.5, fontWeight: FontWeight.w600, height: 1.35),
            ),
          ),
        ]),
      ),
    );
  }
}

class _Line {
  const _Line(this.name, this.image, this.variant, this.qty, this.total);
  final String  name;
  final String? image;
  final String  variant;
  final int     qty;
  final int     total;
}

class _Title extends StatelessWidget {
  const _Title(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(left: 2, bottom: 8),
        child: Text(text,
            style: const TextStyle(color: ShopColors.ink, fontSize: 16, fontWeight: FontWeight.w800)),
      );
}

class _SummaryLine extends StatelessWidget {
  const _SummaryLine(this.l);
  final _Line l;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(width: 46, height: 46, child: ProductImage(url: l.image, cacheWidth: 46, iconSize: 18)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(l.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: ShopColors.ink, fontSize: 13.5, fontWeight: FontWeight.w600)),
              Text([if (l.variant.isNotEmpty) l.variant, 'Qty: ${l.qty}'].join(' · '),
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: ShopColors.muted, fontSize: 12)),
            ]),
          ),
          const SizedBox(width: 8),
          Text(formatTaka(l.total),
              style: const TextStyle(color: ShopColors.ink, fontSize: 13.5, fontWeight: FontWeight.w700)),
        ]),
      );
}

class _AmountRow extends StatelessWidget {
  const _AmountRow(this.label, this.value, {this.bold = false});
  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(children: [
          Text(label, style: TextStyle(
              color: bold ? ShopColors.ink : ShopColors.text,
              fontSize: bold ? 16 : 14, fontWeight: bold ? FontWeight.w800 : FontWeight.w500)),
          const Spacer(),
          Text(value, style: TextStyle(
              color: bold ? ShopColors.purple : ShopColors.ink,
              fontSize: bold ? 18 : 14, fontWeight: bold ? FontWeight.w900 : FontWeight.w700)),
        ]),
      );
}
