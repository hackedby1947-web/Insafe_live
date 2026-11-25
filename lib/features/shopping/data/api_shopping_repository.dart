import 'package:dio/dio.dart';

import '../../../core/api/api_client.dart';
import '../../../core/di/injection.dart';
import '../models/shopping_models.dart';
import 'shopping_repository.dart';

/// Real backend: /api/v1/shop/... through the app's [ApiClient] (same base
/// URL, JWT header and token refresh as every other API call).
class ApiShoppingRepository implements ShoppingRepository {
  ApiClient get _c => getIt<ApiClient>();

  // ── helpers ──────────────────────────────────────────────────────────────

  Future<T> _call<T>(Future<T> Function() f) async {
    try {
      return await f();
    } on DioException catch (e) {
      throw _map(e);
    } on ShopException {
      rethrow;
    } catch (_) {
      throw const ShopException(ShopErrorKind.server, 'Something went wrong. Please try again.');
    }
  }

  ShopException _map(DioException e) {
    final res = e.response;
    if (res == null) {
      return const ShopException(ShopErrorKind.network,
          'No internet connection. Please check your connection and try again.');
    }
    final data = res.data is Map ? Map<String, dynamic>.from(res.data as Map) : const <String, dynamic>{};
    final msg  = (data['message'] as String?)?.trim();
    switch (res.statusCode) {
      case 401:
        return const ShopException(ShopErrorKind.unauthorized, 'Please log in again.');
      case 404:
        return ShopException(ShopErrorKind.notFound, msg ?? 'Not found.');
      case 422:
        if (data['code'] == 'out_of_stock') {
          final items = (data['items'] is List ? data['items'] as List : const [])
              .whereType<Map>()
              .map((m) => OutOfStockItem(
                    name: '${m['name'] ?? 'Item'}',
                    available: m['available'] is num ? (m['available'] as num).toInt() : 0,
                  ))
              .toList();
          return ShopException(ShopErrorKind.outOfStock, msg ?? 'Some items are out of stock.',
              outOfStock: items);
        }
        final errors = <String, String>{};
        if (data['errors'] is Map) {
          (data['errors'] as Map).forEach((k, v) {
            final first = v is List && v.isNotEmpty ? '${v.first}' : '$v';
            errors['$k'] = first;
          });
        }
        return ShopException(ShopErrorKind.validation, msg ?? 'Please check the form.',
            fieldErrors: errors);
      case 429:
        return const ShopException(ShopErrorKind.server, 'Too many tries. Please wait a minute.');
      default:
        return ShopException(ShopErrorKind.server, msg ?? 'Server error. Please try again.');
    }
  }

  Map<String, dynamic> _map0(dynamic r) =>
      r is Map ? Map<String, dynamic>.from(r) : const <String, dynamic>{};

  List<Map<String, dynamic>> _list(dynamic v) => v is List
      ? v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
      : const [];

  Paged<T> _paged<T>(dynamic r, T Function(Map<String, dynamic>) parse) {
    final m = _map0(r);
    return Paged(
      _list(m['data']).map(parse).toList(),
      page: m['current_page'] is num ? (m['current_page'] as num).toInt() : 1,
      hasMore: m['has_more'] == true,
    );
  }

  CartSnapshot _cart(dynamic r) => CartSnapshot.fromJson(_map0(_map0(r)['data']));
  ShopOrder _order(dynamic r) => ShopOrder.fromJson(_map0(_map0(r)['data']));

  // ── Catalog ──────────────────────────────────────────────────────────────

  @override
  Future<List<ShopBanner>> banners() => _call(() async =>
      _list(_map0(await _c.get('/shop/banners'))['data']).map(ShopBanner.fromJson).toList());

  @override
  Future<List<ShopCategory>> categories() => _call(() async =>
      _list(_map0(await _c.get('/shop/categories'))['data']).map(ShopCategory.fromJson).toList());

  @override
  Future<Paged<Product>> products({int? categoryId, String? query, String sort = 'newest', int page = 1}) =>
      _call(() async => _paged(
            await _c.get('/shop/products', params: {
              if (categoryId != null) 'category': categoryId,
              if (query != null && query.isNotEmpty) 'q': query,
              'sort': sort,
              'page': page,
            }),
            Product.fromJson,
          ));

  @override
  Future<Paged<Product>> bestSelling({int page = 1}) => _call(() async =>
      _paged(await _c.get('/shop/products/best-selling', params: {'page': page}), Product.fromJson));

  @override
  Future<Product> product(int id) => _call(() async =>
      Product.fromJson(_map0(_map0(await _c.get('/shop/products/$id'))['data'])));

  // ── Wishlist ─────────────────────────────────────────────────────────────

  @override
  Future<Paged<Product>> wishlist({int page = 1}) => _call(() async =>
      _paged(await _c.get('/shop/wishlist', params: {'page': page}), Product.fromJson));

  @override
  Future<bool> toggleWishlist(int productId) => _call(() async =>
      _map0(await _c.post('/shop/wishlist/$productId/toggle'))['wishlisted'] == true);

  // ── Cart ─────────────────────────────────────────────────────────────────

  @override
  Future<CartSnapshot> cart() => _call(() async => _cart(await _c.get('/shop/cart')));

  @override
  Future<CartSnapshot> addToCart({required int productId, required int variantId, required int qty}) =>
      _call(() async => _cart(await _c.post('/shop/cart', data: {
            'product_id': productId,
            'variant_id': variantId,
            'qty': qty,
          })));

  @override
  Future<CartSnapshot> updateCartQty(int lineId, int qty) =>
      _call(() async => _cart(await _c.put('/shop/cart/$lineId', data: {'qty': qty})));

  @override
  Future<CartSnapshot> removeCartLine(int lineId) => _call(() async {
        await _c.delete('/shop/cart/$lineId');
        return _cart(await _c.get('/shop/cart'));
      });

  @override
  Future<CartSnapshot> clearCart() => _call(() async {
        await _c.delete('/shop/cart');
        return _cart(await _c.get('/shop/cart'));
      });

  // ── Orders ───────────────────────────────────────────────────────────────

  @override
  Future<ShopOrder> placeOrder(PlaceOrderRequest r) => _call(() async {
        final a = r.address;
        final res = await _c.post('/shop/orders', data: {
          'customer_name': a.fullName,
          'phone': a.phone,
          'division': a.division,
          'district': a.district,
          if (a.area != null && a.area!.isNotEmpty) 'area': a.area,
          'address_line': a.addressLine,
          if (a.note != null) 'note': a.note,
          'payment_method': 'cod',
          // Same key on every retry → the server never creates two orders.
          'idempotency_key': r.idempotencyKey,
          if (r.buyNow != null)
            'items': r.buyNow!
                .map((l) => {'product_id': l.product.id, 'variant_id': l.variant.id, 'qty': l.qty})
                .toList(),
        });
        return _order(res);
      });

  @override
  Future<Paged<ShopOrder>> myOrders({int page = 1}) => _call(() async =>
      _paged(await _c.get('/shop/orders', params: {'page': page}), ShopOrder.fromJson));

  @override
  Future<ShopOrder> order(String orderNo) =>
      _call(() async => _order(await _c.get('/shop/orders/${Uri.encodeComponent(orderNo)}')));

  @override
  Future<ShopOrder> cancelOrder(String orderNo) =>
      _call(() async => _order(await _c.post('/shop/orders/${Uri.encodeComponent(orderNo)}/cancel')));

  // ── Reviews ──────────────────────────────────────────────────────────────

  @override
  Future<Paged<ShopReview>> productReviews(int productId, {int page = 1}) => _call(() async =>
      _paged(await _c.get('/shop/products/$productId/reviews', params: {'page': page}), ShopReview.fromJson));

  @override
  Future<RatingSummary> ratingSummary(int productId) => _call(() async =>
      RatingSummary.fromJson(_map0(_map0(await _c.get('/shop/products/$productId/rating-summary'))['data'])));

  @override
  Future<ShopReview> createReview({
    required int orderItemId,
    required int rating,
    String? comment,
    List<String> imagePaths = const [],
  }) =>
      _call(() async {
        // Built field by field so the keys are exactly what Laravel expects
        // (images[] → an array of files).
        final form = FormData()
          ..fields.add(MapEntry('order_item_id', '$orderItemId'))
          ..fields.add(MapEntry('rating', '$rating'));
        if (comment != null && comment.trim().isNotEmpty) {
          form.fields.add(MapEntry('comment', comment.trim()));
        }
        for (final p in imagePaths.take(5)) {
          form.files.add(MapEntry(
            'images[]',
            await MultipartFile.fromFile(p, filename: p.split(RegExp(r'[\\/]')).last),
          ));
        }
        return ShopReview.fromJson(_map0(_map0(await _c.post('/shop/reviews', data: form))['data']));
      });
}
