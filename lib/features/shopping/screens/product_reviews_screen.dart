import 'package:flutter/material.dart';

import '../data/shopping_repository.dart';
import '../models/shopping_models.dart';
import '../shopping_theme.dart';
import '../widgets/review_widgets.dart';
import '../widgets/small_widgets.dart';

/// All reviews of a product (paginated, newest first).
class ProductReviewsScreen extends StatefulWidget {
  const ProductReviewsScreen({super.key, required this.productId});
  final int productId;

  @override
  State<ProductReviewsScreen> createState() => _ProductReviewsScreenState();
}

class _ProductReviewsScreenState extends State<ProductReviewsScreen> {
  final _scroll = ScrollController();
  final List<ShopReview> _items = [];
  RatingSummary? _summary;
  bool _loading = true, _loadingMore = false, _hasMore = true;
  int _page = 0;
  String? _error;

  ShoppingRepository get _repo => ShoppingRepository.instance;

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
      final r = await Future.wait([_repo.ratingSummary(widget.productId), _repo.productReviews(widget.productId)]);
      if (!mounted) return;
      final page = r[1] as Paged<ShopReview>;
      setState(() {
        _summary = r[0] as RatingSummary;
        _items..clear()..addAll(page.items);
        _page = 1; _hasMore = page.hasMore; _loading = false;
      });
    } on ShopException catch (e) {
      if (mounted) setState(() { _loading = false; _error = e.message; });
    } catch (_) {
      if (mounted) setState(() { _loading = false; _error = 'Could not load reviews.'; });
    }
  }

  Future<void> _more() async {
    if (_loading || _loadingMore || !_hasMore) return;
    setState(() => _loadingMore = true);
    try {
      final p = await _repo.productReviews(widget.productId, page: _page + 1);
      if (!mounted) return;
      setState(() { _items.addAll(p.items); _page = p.page; _hasMore = p.hasMore; _loadingMore = false; });
    } catch (_) {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ShopPage(
      appBar: shopAppBar(context, 'Ratings & Reviews'),
      child: RefreshIndicator(
        color: ShopColors.violet,
        onRefresh: _load,
        child: _loading
            ? ListView(padding: const EdgeInsets.all(14), children: List.generate(5, (_) => const ReviewTileSkeleton()))
            : _error != null
                ? ListView(children: [const SizedBox(height: 80), ShopStateView.error(_error!, _load)])
                : _items.isEmpty
                    ? ListView(children: const [
                        SizedBox(height: 80),
                        ShopStateView(
                          icon: Icons.rate_review_outlined,
                          title: 'No reviews yet',
                          message: 'Buyers can review this product after delivery.',
                        ),
                      ])
                    : ListView.separated(
                        controller: _scroll,
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
                        itemCount: _items.length + 1 + (_loadingMore ? 1 : 0),
                        separatorBuilder: (_, i) => i == 0
                            ? const SizedBox(height: 14)
                            : const Divider(height: 22, color: ShopColors.line),
                        itemBuilder: (_, i) {
                          if (i == 0) {
                            return ShopCard(child: RatingSummaryView(summary: _summary ?? RatingSummary.empty));
                          }
                          if (i > _items.length) {
                            return const Padding(
                              padding: EdgeInsets.all(12),
                              child: Center(child: CircularProgressIndicator(color: ShopColors.violet, strokeWidth: 2)),
                            );
                          }
                          return ReviewTile(review: _items[i - 1]);
                        },
                      ),
      ),
    );
  }
}
