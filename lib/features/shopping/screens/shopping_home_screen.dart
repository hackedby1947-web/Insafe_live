import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../notifications/bloc/notification_bloc.dart';
import '../bloc/cart_bloc.dart';
import '../data/shopping_repository.dart';
import '../models/shopping_models.dart';
import '../shopping_routes.dart';
import '../shopping_theme.dart';
import '../widgets/home_widgets.dart';
import '../widgets/product_card.dart';
import '../widgets/small_widgets.dart';
import 'product_list_screen.dart';

class ShoppingHomeScreen extends StatefulWidget {
  const ShoppingHomeScreen({super.key});

  @override
  State<ShoppingHomeScreen> createState() => _ShoppingHomeScreenState();
}

class _ShoppingHomeScreenState extends State<ShoppingHomeScreen> {
  ShoppingRepository get _repo => ShoppingRepository.instance;
  final _scroll = ScrollController();

  List<ShopBanner>?   _banners;
  List<ShopCategory>? _categories;
  final List<Product> _products = [];
  bool    _loading   = true;
  bool    _loadingMore = false;
  bool    _hasMore   = true;
  int     _page      = 0;
  String? _error;
  final Set<int> _adding = {};

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _load();
    final cart = context.read<CartBloc>();
    if (!cart.state.loaded) cart.load();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 400) _loadMore();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final r = await Future.wait([
        _repo.banners().catchError((_) => <ShopBanner>[]),
        _repo.categories().catchError((_) => <ShopCategory>[]),
        _repo.bestSelling(page: 1),
      ]);
      if (!mounted) return;
      final page = r[2] as Paged<Product>;
      setState(() {
        _banners    = r[0] as List<ShopBanner>;
        _categories = r[1] as List<ShopCategory>;
        _products..clear()..addAll(page.items);
        _page    = 1;
        _hasMore = page.hasMore;
        _loading = false;
      });
    } on ShopException catch (e) {
      if (mounted) setState(() { _loading = false; _error = e.message; });
    } catch (_) {
      if (mounted) setState(() { _loading = false; _error = 'Could not load the shop.'; });
    }
  }

  Future<void> _loadMore() async {
    if (_loading || _loadingMore || !_hasMore || _error != null) return;
    setState(() => _loadingMore = true);
    try {
      final page = await _repo.bestSelling(page: _page + 1);
      if (!mounted) return;
      setState(() {
        _products.addAll(page.items);
        _page    = page.page;
        _hasMore = page.hasMore;
        _loadingMore = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  Future<void> _addToCart(Product p) async {
    if (p.defaultVariantId == null) {
      // Size / color must be chosen first.
      context.push(ShoppingPaths.product(p.id));
      return;
    }
    if (_adding.contains(p.id)) return;
    setState(() => _adding.add(p.id));
    final err = await context.read<CartBloc>().add(productId: p.id, variantId: p.defaultVariantId!);
    if (!mounted) return;
    setState(() => _adding.remove(p.id));
    showShopSnack(context, err?.message ?? 'Added to cart', error: err != null);
  }

  void _openBanner(ShopBanner b) {
    final v = b.linkValue;
    switch (b.linkType) {
      case 'product':
        final id = int.tryParse(v ?? '');
        if (id != null) context.push(ShoppingPaths.product(id));
      case 'category':
        final id = int.tryParse(v ?? '');
        if (id != null) context.push(ShoppingPaths.list(categoryId: id, title: b.title));
      case 'search':
        if (v != null) context.push(ShoppingPaths.list(query: v));
      default:
        context.push(ShoppingPaths.list(title: 'All Products'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s       = shopScale(context);
    final overlap = 26 * s; // banner overlaps the header bottom
    final side    = 14 * s;

    return ShopPage(
      lightStatusBar: true,
      child: RefreshIndicator(
        color: ShopColors.violet,
        edgeOffset: MediaQuery.paddingOf(context).top,
        onRefresh: () async {
          await Future.wait([_load(), context.read<CartBloc>().load()]);
        },
        child: CustomScrollView(
          controller: _scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // Header + banner (overlapping)
            SliverToBoxAdapter(
              child: Stack(clipBehavior: Clip.none, children: [
                Column(children: [
                  BlocBuilder<NotificationBloc, NotificationState>(
                    buildWhen: (a, b) => a.unreadCount != b.unreadCount,
                    builder: (ctx, n) => BlocBuilder<CartBloc, CartState>(
                      buildWhen: (a, b) => a.count != b.count,
                      builder: (ctx, cart) => ShopHeader(
                        notifications: n.unreadCount,
                        cartCount: cart.count,
                        bottomInset: overlap,
                        onBell: () => ctx.push('/notifications'),
                        onCart: () => ctx.push(ShoppingPaths.cart),
                        onSearch: (q) => ctx.push(ShoppingPaths.list(query: q)),
                        onFilter: () => _openSort(ctx),
                      ),
                    ),
                  ),
                  SizedBox(height: BannerCarousel.heightFor(context) - overlap),
                ]),
                Positioned(
                  left: 0, right: 0, bottom: 0,
                  child: _loading && _banners == null
                      ? const BannerSkeleton()
                      : (_banners?.isNotEmpty ?? false)
                          ? BannerCarousel(banners: _banners!, onTap: _openBanner)
                          : Padding(
                              padding: EdgeInsets.symmetric(horizontal: side),
                              child: SizedBox(height: BannerCarousel.heightFor(context)),
                            ),
                ),
              ]),
            ),
            SliverToBoxAdapter(child: SizedBox(height: 12 * s)),

            // Categories
            if (_loading || (_categories?.isNotEmpty ?? false))
              SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: side),
                sliver: SliverToBoxAdapter(
                  child: _loading
                      ? const CategorySkeleton()
                      : CategoryStrip(
                          categories: _categories!,
                          onTap: (c) => context.push(
                              ShoppingPaths.list(categoryId: c.id, title: c.name)),
                        ),
                ),
              ),
            SliverToBoxAdapter(child: SizedBox(height: 12 * s)),

            // Info cards
            SliverPadding(
              padding: EdgeInsets.symmetric(horizontal: side),
              sliver: const SliverToBoxAdapter(child: InfoCards()),
            ),
            SliverToBoxAdapter(child: SizedBox(height: 16 * s)),

            // Section header
            SliverPadding(
              padding: EdgeInsets.symmetric(horizontal: side),
              sliver: SliverToBoxAdapter(
                child: ShopSectionHeader(
                  title: 'Best Selling Products',
                  onSeeAll: () => context.push(ShoppingPaths.list(
                      title: 'Best Selling Products', sort: 'best_selling')),
                ),
              ),
            ),
            SliverToBoxAdapter(child: SizedBox(height: 10 * s)),

            // Grid / states
            if (_error != null && _products.isEmpty)
              SliverToBoxAdapter(child: ShopStateView.error(_error!, _load))
            else if (!_loading && _products.isEmpty)
              const SliverToBoxAdapter(
                child: ShopStateView(
                  icon: Icons.inventory_2_outlined,
                  title: 'No products yet',
                  message: 'New products will appear here soon.',
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: ProductGridSliver(
                  products: _loading ? const [] : _products,
                  skeletons: _loading ? 4 : (_loadingMore ? 2 : 0),
                  adding: _adding,
                  onTap: (p) => context.push(ShoppingPaths.product(p.id)),
                  onAdd: _addToCart,
                ),
              ),
            SliverToBoxAdapter(
              child: SizedBox(height: 24 * s + MediaQuery.paddingOf(context).bottom),
            ),
          ],
        ),
      ),
    );
  }

  void _openSort(BuildContext ctx) async {
    final sort = await showSortSheet(ctx, current: null);
    if (sort != null && ctx.mounted) {
      ctx.push(ShoppingPaths.list(title: 'All Products', sort: sort));
    }
  }
}

/// 2-column grid of horizontal product cards (+ trailing skeletons).
class ProductGridSliver extends StatelessWidget {
  const ProductGridSliver({
    super.key,
    required this.products,
    required this.onTap,
    required this.onAdd,
    this.adding = const {},
    this.skeletons = 0,
  });

  final List<Product> products;
  final ValueChanged<Product> onTap;
  final ValueChanged<Product> onAdd;
  final Set<int> adding;
  final int skeletons;

  @override
  Widget build(BuildContext context) {
    // Cell height follows the real card width (image + fixed info block).
    return SliverLayoutBuilder(builder: (context, constraints) {
      const gap   = 12.0;
      final cardW = (constraints.crossAxisExtent - gap) / 2;
      return SliverGrid(
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: gap,
        mainAxisSpacing: 13,
        mainAxisExtent: ProductCard.heightFor(context, cardW),
      ),
      delegate: SliverChildBuilderDelegate(
        (_, i) {
          if (i >= products.length) return const ProductCardSkeleton();
          final p = products[i];
          return ProductCard(
            key: ValueKey(p.id),
            product: p,
            adding: adding.contains(p.id),
            onTap: () => onTap(p),
            onAddToCart: () => onAdd(p),
          );
        },
        childCount: products.length + skeletons,
      ),
    );
    });
  }
}
