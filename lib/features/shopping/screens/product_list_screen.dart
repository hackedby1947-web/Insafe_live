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

const shopSorts = {
  'best_selling': 'Best selling',
  'newest':       'Newest',
  'price_asc':    'Price: low to high',
  'price_desc':   'Price: high to low',
};

/// Bottom sheet to pick a sort; returns the key or null.
Future<String?> showSortSheet(BuildContext context, {String? current}) {
  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
    builder: (ctx) => SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const SizedBox(height: 10),
        Container(width: 40, height: 4,
            decoration: BoxDecoration(color: ShopColors.line, borderRadius: BorderRadius.circular(2))),
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 14, 20, 6),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text('Sort by',
                style: TextStyle(color: ShopColors.ink, fontSize: 17, fontWeight: FontWeight.w800)),
          ),
        ),
        for (final e in shopSorts.entries)
          ListTile(
            title: Text(e.value, style: const TextStyle(color: ShopColors.ink, fontSize: 15)),
            trailing: current == e.key
                ? const Icon(Icons.check_rounded, color: ShopColors.violet)
                : null,
            onTap: () => Navigator.pop(ctx, e.key),
          ),
        const SizedBox(height: 8),
      ]),
    ),
  );
}

/// Search results / category products / "See All".
class ProductListScreen extends StatefulWidget {
  const ProductListScreen({
    super.key,
    this.categoryId,
    this.query,
    this.title,
    this.sort,
  });

  final int?    categoryId;
  final String? query;
  final String? title;
  final String? sort;

  @override
  State<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends State<ProductListScreen> {
  final _scroll = ScrollController();
  final List<Product> _items = [];
  late String _sort = widget.sort ?? 'newest';
  bool    _loading = true;
  bool    _loadingMore = false;
  bool    _hasMore = true;
  int     _page = 0;
  String? _error;
  final Set<int> _adding = {};
  int _token = 0; // ignores answers of an old sort

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 400) _loadMore();
    });
    _load();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<Paged<Product>> _fetch(int page) {
    final repo = ShoppingRepository.instance;
    if (_sort == 'best_selling' && widget.categoryId == null && widget.query == null) {
      return repo.bestSelling(page: page);
    }
    return repo.products(categoryId: widget.categoryId, query: widget.query, sort: _sort, page: page);
  }

  Future<void> _load() async {
    final t = ++_token;
    setState(() { _loading = true; _error = null; _items.clear(); });
    try {
      final p = await _fetch(1);
      if (!mounted || t != _token) return;
      setState(() { _items.addAll(p.items); _page = 1; _hasMore = p.hasMore; _loading = false; });
    } on ShopException catch (e) {
      if (mounted && t == _token) setState(() { _loading = false; _error = e.message; });
    } catch (_) {
      if (mounted && t == _token) setState(() { _loading = false; _error = 'Could not load products.'; });
    }
  }

  Future<void> _loadMore() async {
    if (_loading || _loadingMore || !_hasMore || _error != null) return;
    final t = _token;
    setState(() => _loadingMore = true);
    try {
      final p = await _fetch(_page + 1);
      if (!mounted || t != _token) return;
      setState(() { _items.addAll(p.items); _page = p.page; _hasMore = p.hasMore; _loadingMore = false; });
    } catch (_) {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  Future<void> _add(Product p) async {
    if (p.defaultVariantId == null) {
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

  @override
  Widget build(BuildContext context) {
    final s = shopScale(context);
    final title = widget.query != null
        ? 'Results for "${widget.query}"'
        : (widget.title ?? 'Products');
    return ShopPage(
      appBar: shopAppBar(context, title, actions: [
        IconButton(
          tooltip: 'Sort',
          icon: const Icon(Icons.tune_rounded, color: ShopColors.ink),
          onPressed: () async {
            final v = await showSortSheet(context, current: _sort);
            if (v != null && v != _sort) {
              _sort = v;
              _load();
            }
          },
        ),
      ]),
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
            else if (!_loading && _items.isEmpty)
              SliverToBoxAdapter(
                child: ShopStateView(
                  icon: Icons.search_off_rounded,
                  title: 'No products found',
                  message: widget.query != null
                      ? 'Try another word.'
                      : 'Nothing here yet. Please check back later.',
                ),
              )
            else
              SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: 14 * s),
                sliver: ProductGridSliver(
                  products: _loading ? const [] : _items,
                  skeletons: _loading ? 6 : (_loadingMore ? 2 : 0),
                  adding: _adding,
                  onTap: (p) => context.push(ShoppingPaths.product(p.id)),
                  onAdd: _add,
                ),
              ),
            SliverToBoxAdapter(
              child: SizedBox(height: 24 + MediaQuery.paddingOf(context).bottom),
            ),
          ],
        ),
      ),
    );
  }
}
