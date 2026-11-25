import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../bloc/cart_bloc.dart';
import '../data/shopping_repository.dart';
import '../models/shopping_models.dart';
import '../shopping_routes.dart';
import '../shopping_theme.dart';
import '../widgets/small_widgets.dart';
import 'shopping_home_screen.dart';

class WishlistScreen extends StatefulWidget {
  const WishlistScreen({super.key});

  @override
  State<WishlistScreen> createState() => _WishlistScreenState();
}

class _WishlistScreenState extends State<WishlistScreen> {
  final _scroll = ScrollController();
  final List<Product> _items = [];
  bool _loading = true, _loadingMore = false, _hasMore = true;
  int _page = 0;
  String? _error;
  final Set<int> _adding = {};

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 400) _more();
    });
    WishlistStore.shared.addListener(_onWishChanged);
    _load();
  }

  @override
  void dispose() {
    WishlistStore.shared.removeListener(_onWishChanged);
    _scroll.dispose();
    super.dispose();
  }

  // Hide products un-hearted on this screen.
  void _onWishChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final p = await ShoppingRepository.instance.wishlist(page: 1);
      if (!mounted) return;
      setState(() { _items..clear()..addAll(p.items); _page = 1; _hasMore = p.hasMore; _loading = false; });
    } on ShopException catch (e) {
      if (mounted) setState(() { _loading = false; _error = e.message; });
    } catch (_) {
      if (mounted) setState(() { _loading = false; _error = 'Could not load your wishlist.'; });
    }
  }

  Future<void> _more() async {
    if (_loading || _loadingMore || !_hasMore) return;
    setState(() => _loadingMore = true);
    try {
      final p = await ShoppingRepository.instance.wishlist(page: _page + 1);
      if (!mounted) return;
      setState(() { _items.addAll(p.items); _page = p.page; _hasMore = p.hasMore; _loadingMore = false; });
    } catch (_) {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  Future<void> _add(Product p) async {
    if (p.defaultVariantId == null) { context.push(ShoppingPaths.product(p.id)); return; }
    if (_adding.contains(p.id)) return;
    setState(() => _adding.add(p.id));
    final err = await context.read<CartBloc>().add(productId: p.id, variantId: p.defaultVariantId!);
    if (!mounted) return;
    setState(() => _adding.remove(p.id));
    showShopSnack(context, err?.message ?? 'Added to cart', error: err != null);
  }

  @override
  Widget build(BuildContext context) {
    final s = shopScale(context);
    final visible = _items.where(WishlistStore.shared.isFav).toList();
    return ShopPage(
      appBar: shopAppBar(context, 'My Wishlist'),
      child: RefreshIndicator(
        color: ShopColors.violet,
        onRefresh: _load,
        child: CustomScrollView(
          controller: _scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(child: SizedBox(height: 12 * s)),
            if (_error != null && _items.isEmpty)
              SliverToBoxAdapter(child: ShopStateView.error(_error!, _load))
            else if (!_loading && visible.isEmpty)
              SliverToBoxAdapter(
                child: ShopStateView(
                  icon: Icons.favorite_border_rounded,
                  title: 'Your wishlist is empty',
                  message: 'Tap the heart on a product to save it here.',
                  actionLabel: 'Start Shopping',
                  onAction: () => popToShoppingHome(context),
                ),
              )
            else
              SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: 14 * s),
                sliver: ProductGridSliver(
                  products: _loading ? const [] : visible,
                  skeletons: _loading ? 4 : (_loadingMore ? 2 : 0),
                  adding: _adding,
                  onTap: (p) => context.push(ShoppingPaths.product(p.id)),
                  onAdd: _add,
                ),
              ),
            SliverToBoxAdapter(child: SizedBox(height: 24 + MediaQuery.paddingOf(context).bottom)),
          ],
        ),
      ),
    );
  }
}
