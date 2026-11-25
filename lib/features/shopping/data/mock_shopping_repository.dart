import 'dart:async';

import '../models/shopping_models.dart';
import 'shopping_repository.dart';

/// In-memory data for design work and offline UI tests. The app uses
/// [ApiShoppingRepository]; this one is never used in production.
class MockShoppingRepository implements ShoppingRepository {
  static const _delay = Duration(milliseconds: 450);

  final _categories = const [
    ShopCategory(id: 1, name: 'Mobiles'),
    ShopCategory(id: 2, name: 'Laptops'),
    ShopCategory(id: 3, name: 'Fashion'),
    ShopCategory(id: 4, name: 'Electronics'),
    ShopCategory(id: 5, name: 'Home & Living'),
  ];

  late final List<Product> _products = List.generate(14, (i) {
    const names = [
      'Wireless Earbuds Bluetooth 5.3',
      'Smart Watch Fitness Tracker',
      'Running Shoes For Men',
      'Ladies Handbag Fashion Bag',
      'ব্লুটুথ স্পিকার মিনি পোর্টেবল',
      'Gaming Mouse RGB 7200 DPI',
    ];
    final price = 999 + i * 250;
    final variants = i % 3 == 2
        ? [
            for (final s in ['40', '41', '42'])
              ProductVariant(id: i * 10 + s.hashCode % 7, size: s, color: 'White',
                  colorHex: '#FFFFFF', price: price, stock: s == '42' ? 0 : 5),
          ]
        : [ProductVariant(id: i * 10, price: price, stock: i == 5 ? 0 : 8)];
    return Product(
      id: i + 1,
      name: names[i % names.length],
      price: price,
      oldPrice: i % 4 == 3 ? null : price + 300 + i * 40,
      ratingAvg: i % 5 == 4 ? 0 : 4.5,
      ratingCount: i % 5 == 4 ? 0 : 1200 + i * 90,
      inStock: variants.any((v) => v.inStock),
      defaultVariantId: variants.length == 1 ? variants.first.id : null,
      description: 'Demo product for the shopping design.',
      variants: variants,
      category: _categories[i % _categories.length],
    );
  });

  final Set<int> _wish = {};
  final List<CartLine> _cart = [];
  final List<ShopOrder> _orders = [];
  int _lineSeq = 1;

  Product _withWish(Product p) => p.copyWith(isWishlisted: _wish.contains(p.id));

  Paged<Product> _page(List<Product> all, int page) {
    const per = 6;
    final start = (page - 1) * per;
    final items = all.skip(start).take(per).map(_withWish).toList();
    return Paged(items, page: page, hasMore: start + per < all.length);
  }

  CartSnapshot _snapshot() {
    final sub = _cart.fold<int>(0, (n, l) => n + l.lineTotal);
    final fee = _cart.isEmpty ? 0 : 60;
    return CartSnapshot(items: List.of(_cart), subtotal: sub, deliveryFee: fee, total: sub + fee);
  }

  @override
  Future<List<ShopBanner>> banners() async {
    await Future<void>.delayed(_delay);
    return const [
      ShopBanner(id: 1, title: 'Big Sale', subtitle: 'Up to 70% OFF\nShop More, Save More!'),
      ShopBanner(id: 2, title: 'New Arrivals', subtitle: 'Fresh picks every week'),
    ];
  }

  @override
  Future<List<ShopCategory>> categories() async {
    await Future<void>.delayed(_delay);
    return _categories;
  }

  @override
  Future<Paged<Product>> products({int? categoryId, String? query, String sort = 'newest', int page = 1}) async {
    await Future<void>.delayed(_delay);
    var all = _products.where((p) =>
        (categoryId == null || p.category?.id == categoryId) &&
        (query == null || p.name.toLowerCase().contains(query.toLowerCase()))).toList();
    if (sort == 'price_asc') all.sort((a, b) => a.price.compareTo(b.price));
    if (sort == 'price_desc') all.sort((a, b) => b.price.compareTo(a.price));
    return _page(all, page);
  }

  @override
  Future<Paged<Product>> bestSelling({int page = 1}) async {
    await Future<void>.delayed(_delay);
    return _page(_products, page);
  }

  @override
  Future<Product> product(int id) async {
    await Future<void>.delayed(_delay);
    final p = _products.where((p) => p.id == id).firstOrNull;
    if (p == null) throw const ShopException(ShopErrorKind.notFound, 'Product not found');
    return _withWish(p);
  }

  @override
  Future<Paged<Product>> wishlist({int page = 1}) async {
    await Future<void>.delayed(_delay);
    return _page(_products.where((p) => _wish.contains(p.id)).toList(), page);
  }

  @override
  Future<bool> toggleWishlist(int productId) async {
    await Future<void>.delayed(_delay);
    if (!_wish.remove(productId)) _wish.add(productId);
    return _wish.contains(productId);
  }

  @override
  Future<CartSnapshot> cart() async {
    await Future<void>.delayed(_delay);
    return _snapshot();
  }

  @override
  Future<CartSnapshot> addToCart({required int productId, required int variantId, required int qty}) async {
    await Future<void>.delayed(_delay);
    final p = _products.firstWhere((p) => p.id == productId);
    final v = p.variants.firstWhere((v) => v.id == variantId);
    final i = _cart.indexWhere((l) => l.variantId == variantId);
    final newQty = (i == -1 ? 0 : _cart[i].qty) + qty;
    if (newQty > v.stock) {
      throw ShopException(ShopErrorKind.outOfStock, 'Only ${v.stock} left of ${p.name}',
          outOfStock: [OutOfStockItem(name: p.name, available: v.stock)]);
    }
    final line = CartLine(
      id: i == -1 ? _lineSeq++ : _cart[i].id, productId: p.id, name: p.name,
      imageUrl: p.imageUrl, variantId: v.id, size: v.size, color: v.color, qty: newQty,
      unitPrice: v.price, lineTotal: v.price * newQty, availableStock: v.stock, isAvailable: true,
    );
    if (i == -1) { _cart.add(line); } else { _cart[i] = line; }
    return _snapshot();
  }

  @override
  Future<CartSnapshot> updateCartQty(int lineId, int qty) async {
    await Future<void>.delayed(_delay);
    final i = _cart.indexWhere((l) => l.id == lineId);
    if (i != -1) {
      final l = _cart[i];
      _cart[i] = CartLine(
        id: l.id, productId: l.productId, name: l.name, imageUrl: l.imageUrl,
        variantId: l.variantId, size: l.size, color: l.color, qty: qty,
        unitPrice: l.unitPrice, lineTotal: l.unitPrice * qty,
        availableStock: l.availableStock, isAvailable: l.isAvailable,
      );
    }
    return _snapshot();
  }

  @override
  Future<CartSnapshot> removeCartLine(int lineId) async {
    await Future<void>.delayed(_delay);
    _cart.removeWhere((l) => l.id == lineId);
    return _snapshot();
  }

  @override
  Future<CartSnapshot> clearCart() async {
    await Future<void>.delayed(_delay);
    _cart.clear();
    return _snapshot();
  }

  @override
  Future<ShopOrder> placeOrder(PlaceOrderRequest r) async {
    await Future<void>.delayed(_delay * 2);
    final items = r.buyNow != null
        ? r.buyNow!.map((l) => OrderItem(name: l.product.name, size: l.variant.size,
            color: l.variant.color, qty: l.qty, unitPrice: l.variant.price, lineTotal: l.lineTotal)).toList()
        : _cart.map((l) => OrderItem(name: l.name, size: l.size, color: l.color,
            qty: l.qty, unitPrice: l.unitPrice, lineTotal: l.lineTotal)).toList();
    final sub = items.fold<int>(0, (n, i) => n + i.lineTotal);
    final now = DateTime.now();
    final o = ShopOrder(
      orderNo: 'SH-DEMO-${_orders.length + 1}', status: OrderStatus.pending,
      subtotal: sub, deliveryFee: 60, total: sub + 60,
      itemCount: items.fold(0, (n, i) => n + i.qty), placedAt: now, canCancel: true,
      customerName: r.address.fullName, phone: r.address.phone, division: r.address.division,
      district: r.address.district, area: r.address.area, addressLine: r.address.addressLine,
      note: r.address.note, items: items,
      logs: [OrderStatusLog(status: OrderStatus.pending, at: now)],
    );
    _orders.insert(0, o);
    if (r.buyNow == null) _cart.clear();
    return o;
  }

  @override
  Future<Paged<ShopOrder>> myOrders({int page = 1}) async {
    await Future<void>.delayed(_delay);
    return Paged(List.of(_orders), page: 1, hasMore: false);
  }

  @override
  Future<ShopOrder> order(String orderNo) async {
    await Future<void>.delayed(_delay);
    return _orders.firstWhere((o) => o.orderNo == orderNo,
        orElse: () => throw const ShopException(ShopErrorKind.notFound, 'Order not found'));
  }

  @override
  Future<ShopOrder> cancelOrder(String orderNo) async {
    await Future<void>.delayed(_delay);
    final i = _orders.indexWhere((o) => o.orderNo == orderNo);
    final o = _orders[i];
    final c = ShopOrder(
      orderNo: o.orderNo, status: OrderStatus.cancelled, subtotal: o.subtotal,
      deliveryFee: o.deliveryFee, total: o.total, itemCount: o.itemCount, placedAt: o.placedAt,
      customerName: o.customerName, phone: o.phone, division: o.division, district: o.district,
      area: o.area, addressLine: o.addressLine, note: o.note, items: o.items,
      logs: [...o.logs, OrderStatusLog(status: OrderStatus.cancelled, at: DateTime.now())],
    );
    _orders[i] = c;
    return c;
  }

  // ── Reviews (demo) ───────────────────────────────────────────────────────

  final List<ShopReview> _reviews = [
    ShopReview(id: 1, rating: 5, userName: 'রহিম Uddin', comment: 'খুব সুন্দর, ছবির মতোই এসেছে 😍',
        createdAt: DateTime(2026, 11, 10)),
    ShopReview(id: 2, rating: 4, userName: 'Nusrat', comment: 'Good quality, delivery was fast.',
        createdAt: DateTime(2026, 11, 8)),
  ];

  @override
  Future<Paged<ShopReview>> productReviews(int productId, {int page = 1}) async {
    await Future<void>.delayed(_delay);
    return Paged(page == 1 ? List.of(_reviews) : const [], page: page, hasMore: false);
  }

  @override
  Future<RatingSummary> ratingSummary(int productId) async {
    await Future<void>.delayed(_delay);
    final stars = {for (var s = 1; s <= 5; s++) s: _reviews.where((r) => r.rating == s).length};
    final n = _reviews.length;
    final avg = n == 0 ? 0.0 : _reviews.fold<int>(0, (a, r) => a + r.rating) / n;
    return RatingSummary(average: double.parse(avg.toStringAsFixed(1)), count: n, stars: stars);
  }

  @override
  Future<ShopReview> createReview({
    required int orderItemId,
    required int rating,
    String? comment,
    List<String> imagePaths = const [],
  }) async {
    await Future<void>.delayed(_delay * 2);
    final r = ShopReview(id: _reviews.length + 1, rating: rating, comment: comment,
        userName: 'You', createdAt: DateTime.now());
    _reviews.insert(0, r);
    return r;
  }
}
