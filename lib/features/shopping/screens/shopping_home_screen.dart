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
import '../widgets/product_card.dart';
import '../widgets/promo_banner.dart';
import '../widgets/small_widgets.dart';

/// Shopping home: header (back, title, orders, cart), search, promo
/// carousel, category chips, 2-column product grid.
class ShoppingHomeScreen extends StatefulWidget {
  const ShoppingHomeScreen({super.key});

  @override
  State<ShoppingHomeScreen> createState() => _ShoppingHomeScreenState();
}

class _ShoppingHomeScreenState extends State<ShoppingHomeScreen> {
  final _repo   = ShoppingRepository.instance;
  final _search = TextEditingController();

  List<ShoppingCategory> _categories = [];
  List<Product>          _products   = [];
  bool    _loading = true;
  String? _error;
  String? _category; // null = All
  String  _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error   = null;
    });
    try {
      // TODO: connect API — same calls on the API repository.
      final results = await Future.wait([_repo.getCategories(), _repo.getProducts()]);
      if (!mounted) return;
      setState(() {
        _categories = results[0] as List<ShoppingCategory>;
        _products   = results[1] as List<Product>;
        _loading    = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error   = e.toString();
        _loading = false;
      });
    }
  }

  List<Product> get _visible {
    final q = _query.trim().toLowerCase();
    return _products.where((p) {
      if (_category != null && p.category != _category) return false;
      if (q.isEmpty) return true;
      return p.name.toLowerCase().contains(q) || p.description.toLowerCase().contains(q);
    }).toList();
  }

  void _quickAdd(Product p) {
    // Products with sizes / colors need a choice → open details.
    if (p.sizes.isNotEmpty || p.colors.isNotEmpty) {
      context.push(ShoppingPaths.product(p.id));
      return;
    }
    context.read<CartBloc>().add(CartItemAdded(CartItem(product: p, quantity: 1)));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text('Added to cart: ${p.name}', maxLines: 1, overflow: TextOverflow.ellipsis),
        backgroundColor: const Color(0xFF2A1260),
        action: SnackBarAction(
          label: 'VIEW CART',
          textColor: ShopColors.gold,
          onPressed: () => context.push(ShoppingPaths.cart),
        ),
      ));
  }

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
              bottom: false,
              child: Column(
                children: [
                  _header(s),
                  Expanded(child: _body(s)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header(double s) {
    return Padding(
      padding: EdgeInsets.fromLTRB(14 * s, 8 * s, 14 * s, 6 * s),
      child: Row(
        children: [
          ShopIconButton(icon: Icons.arrow_back_rounded, onTap: () => Navigator.maybePop(context)),
          SizedBox(width: 12 * s),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text('Shopping',
                      style: TextStyle(color: Colors.white, fontSize: 24 * s, fontWeight: FontWeight.w900)),
                ),
                Text('Shop • Save • Smile',
                    maxLines: 1,
                    style: TextStyle(color: ShopColors.lavender, fontSize: 12.5 * s)),
              ],
            ),
          ),
          ShopIconButton(
            icon:  Icons.receipt_long_rounded,
            onTap: () => context.push(ShoppingPaths.orders),
          ),
          SizedBox(width: 10 * s),
          CartBadgeIcon(onTap: () => context.push(ShoppingPaths.cart)),
        ],
      ),
    );
  }

  Widget _searchBar(double s) {
    return Container(
      height: 50 * s,
      padding: EdgeInsets.symmetric(horizontal: 16 * s),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(colors: [Color(0x803A1A78), Color(0x66231050)]),
        border: Border.all(color: ShopColors.border, width: 1.2),
        boxShadow: [BoxShadow(color: ShopColors.purple.withValues(alpha: 0.22), blurRadius: 12)],
      ),
      child: Row(
        children: [
          Icon(Icons.search_rounded, color: ShopColors.lavender, size: 22 * s),
          SizedBox(width: 10 * s),
          Expanded(
            child: TextField(
              controller: _search,
              maxLines: 1,
              onChanged: (v) => setState(() => _query = v),
              textInputAction: TextInputAction.search,
              textAlignVertical: TextAlignVertical.center,
              cursorColor: ShopColors.lavender,
              style: TextStyle(color: Colors.white, fontSize: 15 * s),
              decoration: InputDecoration(
                hintText:  'Search products...',
                hintStyle: TextStyle(color: ShopColors.lavender.withValues(alpha: 0.6), fontSize: 15 * s),
                filled: false,
                isDense: true,
                contentPadding: EdgeInsets.zero,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
              ),
            ),
          ),
          if (_query.isNotEmpty)
            GestureDetector(
              onTap: () {
                _search.clear();
                setState(() => _query = '');
              },
              child: Icon(Icons.close_rounded, color: ShopColors.lavender, size: 20 * s),
            ),
        ],
      ),
    );
  }

  Widget _chips(double s) {
    return SizedBox(
      height: 40 * s,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: 14 * s),
        children: [
          CategoryChip(
            label: 'All',
            icon: '✨',
            selected: _category == null,
            onTap: () => setState(() => _category = null),
          ),
          for (final c in _categories) ...[
            SizedBox(width: 8 * s),
            CategoryChip(
              label: c.name,
              icon: c.icon,
              selected: _category == c.id,
              onTap: () => setState(() => _category = c.id),
            ),
          ],
        ],
      ),
    );
  }

  Widget _body(double s) {
    if (_error != null && _products.isEmpty) {
      return ShopMessage(
        icon: Icons.wifi_off_rounded,
        title: 'Could not load products',
        message: 'Please check your connection and try again.',
        action: SizedBox(width: 180 * s, child: GradientButton(label: 'Retry', onTap: _load)),
      );
    }

    final items = _visible;
    final gridDelegate = SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount:   2,
      mainAxisSpacing:  12 * s,
      crossAxisSpacing: 12 * s,
      childAspectRatio: ProductCard.aspectRatio,
    );

    return RefreshIndicator(
      onRefresh: _load,
      color: ShopColors.violetHi,
      child: CustomScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(14 * s, 6 * s, 14 * s, 14 * s),
              child: _searchBar(s),
            ),
          ),
          if (_query.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.only(bottom: 14 * s),
                child: const PromoBannerCarousel(),
              ),
            ),
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.only(bottom: 14 * s),
              child: _loading && _categories.isEmpty
                  ? SizedBox(height: 40 * s)
                  : _chips(s),
            ),
          ),
          if (_loading && _products.isEmpty)
            SliverPadding(
              padding: EdgeInsets.fromLTRB(14 * s, 0, 14 * s, 24 * s),
              sliver: SliverGrid(
                gridDelegate: gridDelegate,
                delegate: SliverChildBuilderDelegate(
                  (_, __) => const ProductCardSkeleton(),
                  childCount: 6,
                ),
              ),
            )
          else if (items.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: ShopMessage(
                icon: Icons.search_off_rounded,
                title: 'No products found',
                message: _query.isNotEmpty
                    ? 'Try a different word or category.'
                    : 'Nothing in this category yet.',
              ),
            )
          else
            SliverPadding(
              padding: EdgeInsets.fromLTRB(14 * s, 0, 14 * s, 24 * s),
              sliver: SliverGrid(
                gridDelegate: gridDelegate,
                delegate: SliverChildBuilderDelegate(
                  (_, i) {
                    final p = items[i];
                    return ProductCard(
                      product: p,
                      seed: _products.indexOf(p),
                      onTap: () => context.push(ShoppingPaths.product(p.id)),
                      onAdd: p.inStock ? () => _quickAdd(p) : null,
                    );
                  },
                  childCount: items.length,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
