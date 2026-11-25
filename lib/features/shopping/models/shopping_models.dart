// Shopping models. Field names follow the /shop API (snake_case JSON).
// Prices are whole Taka (int). Every parser is tolerant: a missing or
// unexpected field never throws.

int _int(dynamic v, [int d = 0]) =>
    v is int ? v : v is num ? v.toInt() : int.tryParse('${v ?? ''}') ?? d;
int? _intOrNull(dynamic v) =>
    v == null ? null : v is int ? v : v is num ? v.toInt() : int.tryParse('$v');
double _double(dynamic v) =>
    v is num ? v.toDouble() : double.tryParse('${v ?? ''}') ?? 0;
String? _str(dynamic v) {
  final s = v?.toString().trim();
  return s == null || s.isEmpty ? null : s;
}
List<Map<String, dynamic>> _list(dynamic v) => v is List
    ? v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
    : const [];

class ShopBanner {
  const ShopBanner({
    required this.id,
    this.title,
    this.subtitle,
    this.imageUrl,
    this.linkType,
    this.linkValue,
  });

  final int     id;
  final String? title;
  final String? subtitle;
  final String? imageUrl;
  /// category | product | search | null
  final String? linkType;
  final String? linkValue;

  factory ShopBanner.fromJson(Map<String, dynamic> j) => ShopBanner(
        id:        _int(j['id']),
        title:     _str(j['title']),
        subtitle:  _str(j['subtitle']),
        imageUrl:  _str(j['image_url']),
        linkType:  _str(j['link_type']),
        linkValue: _str(j['link_value']),
      );
}

class ShopCategory {
  const ShopCategory({required this.id, required this.name, this.slug, this.iconUrl});

  final int     id;
  final String  name;
  final String? slug;
  final String? iconUrl;

  factory ShopCategory.fromJson(Map<String, dynamic> j) => ShopCategory(
        id:      _int(j['id']),
        name:    _str(j['name']) ?? '',
        slug:    _str(j['slug']),
        iconUrl: _str(j['icon_url']),
      );
}

class ProductVariant {
  const ProductVariant({
    required this.id,
    required this.price,
    required this.stock,
    this.size,
    this.color,
    this.colorHex,
  });

  final int     id;
  final String? size;
  final String? color;
  final String? colorHex;
  final int     price;
  final int     stock;

  bool get inStock => stock > 0;

  factory ProductVariant.fromJson(Map<String, dynamic> j) => ProductVariant(
        id:       _int(j['id']),
        size:     _str(j['size']),
        color:    _str(j['color']),
        colorHex: _str(j['color_hex']),
        price:    _int(j['price']),
        stock:    _int(j['stock']),
      );
}

class Product {
  const Product({
    required this.id,
    required this.name,
    required this.price,
    this.oldPrice,
    this.imageUrl,
    this.ratingAvg = 0,
    this.ratingCount = 0,
    this.inStock = true,
    this.isWishlisted = false,
    this.defaultVariantId,
    this.description = '',
    this.images = const [],
    this.variants = const [],
    this.category,
  });

  final int     id;
  final String  name;
  final int     price;
  final int?    oldPrice;
  final String? imageUrl;
  final double  ratingAvg;
  final int     ratingCount;
  final bool    inStock;
  final bool    isWishlisted;
  /// Set when the product can go to the cart without choosing size/color.
  final int?    defaultVariantId;

  // Detail-only fields
  final String               description;
  final List<String>         images;
  final List<ProductVariant> variants;
  final ShopCategory?        category;

  bool get hasDiscount => oldPrice != null && oldPrice! > price;
  int  get discountPercent =>
      hasDiscount ? (((oldPrice! - price) / oldPrice!) * 100).round() : 0;
  bool get hasRating => ratingCount > 0 && ratingAvg > 0;

  List<String> get gallery =>
      images.isNotEmpty ? images : [if (imageUrl != null) imageUrl!];

  Product copyWith({bool? isWishlisted}) => Product(
        id: id, name: name, price: price, oldPrice: oldPrice, imageUrl: imageUrl,
        ratingAvg: ratingAvg, ratingCount: ratingCount, inStock: inStock,
        isWishlisted: isWishlisted ?? this.isWishlisted,
        defaultVariantId: defaultVariantId, description: description,
        images: images, variants: variants, category: category,
      );

  factory Product.fromJson(Map<String, dynamic> j) => Product(
        id:               _int(j['id']),
        name:             _str(j['name']) ?? '',
        price:            _int(j['price']),
        oldPrice:         _intOrNull(j['old_price']),
        imageUrl:         _str(j['image_url']),
        // New names first (review feature), old names as fallback.
        ratingAvg:        _double(j['average_rating'] ?? j['rating_avg']),
        ratingCount:      _int(j['review_count'] ?? j['rating_count']),
        inStock:          j['in_stock'] != false,
        isWishlisted:     j['is_wishlisted'] == true,
        defaultVariantId: _intOrNull(j['default_variant_id']),
        description:      _str(j['description']) ?? '',
        images:           (j['images'] is List)
            ? (j['images'] as List).map((e) => '$e').where((e) => e.isNotEmpty).toList()
            : const [],
        variants:         _list(j['variants']).map(ProductVariant.fromJson).toList(),
        category:         j['category'] is Map
            ? ShopCategory.fromJson(Map<String, dynamic>.from(j['category'] as Map))
            : null,
      );
}

class CartLine {
  const CartLine({
    required this.id,
    required this.productId,
    required this.name,
    required this.qty,
    required this.unitPrice,
    required this.lineTotal,
    required this.availableStock,
    required this.isAvailable,
    this.imageUrl,
    this.variantId,
    this.size,
    this.color,
  });

  final int     id;
  final int     productId;
  final String  name;
  final String? imageUrl;
  final int?    variantId;
  final String? size;
  final String? color;
  final int     qty;
  final int     unitPrice;
  final int     lineTotal;
  final int     availableStock;
  final bool    isAvailable;

  String get variantText =>
      [if (size != null) 'Size: $size', if (color != null) 'Color: $color'].join(' · ');

  factory CartLine.fromJson(Map<String, dynamic> j) {
    final p = j['product'] is Map ? Map<String, dynamic>.from(j['product'] as Map) : const <String, dynamic>{};
    final v = j['variant'] is Map ? Map<String, dynamic>.from(j['variant'] as Map) : const <String, dynamic>{};
    return CartLine(
      id:             _int(j['id']),
      productId:      _int(p['id']),
      name:           _str(p['name']) ?? '',
      imageUrl:       _str(p['image_url']),
      variantId:      _intOrNull(v['id']),
      size:           _str(v['size']),
      color:          _str(v['color']),
      qty:            _int(j['qty'], 1),
      unitPrice:      _int(j['unit_price']),
      lineTotal:      _int(j['line_total']),
      availableStock: _int(j['available_stock']),
      isAvailable:    j['is_available'] != false,
    );
  }
}

class CartSnapshot {
  const CartSnapshot({
    this.items = const [],
    this.subtotal = 0,
    this.deliveryFee = 0,
    this.total = 0,
  });

  final List<CartLine> items;
  final int subtotal;
  final int deliveryFee;
  final int total;

  int  get count   => items.fold(0, (n, i) => n + i.qty);
  bool get isEmpty => items.isEmpty;
  bool get hasUnavailable => items.any((i) => !i.isAvailable);

  factory CartSnapshot.fromJson(Map<String, dynamic> j) => CartSnapshot(
        items:       _list(j['items']).map(CartLine.fromJson).toList(),
        subtotal:    _int(j['subtotal']),
        deliveryFee: _int(j['delivery_fee']),
        total:       _int(j['total']),
      );
}

/// A page of results.
class Paged<T> {
  const Paged(this.items, {required this.page, required this.hasMore});
  final List<T> items;
  final int     page;
  final bool    hasMore;
}

enum OrderStatus { pending, confirmed, processing, shipped, delivered, cancelled }

extension OrderStatusX on OrderStatus {
  static OrderStatus parse(String? s) => OrderStatus.values
      .firstWhere((e) => e.name == s, orElse: () => OrderStatus.pending);

  String get label => switch (this) {
        OrderStatus.pending    => 'Pending',
        OrderStatus.confirmed  => 'Confirmed',
        OrderStatus.processing => 'Processing',
        OrderStatus.shipped    => 'Shipped',
        OrderStatus.delivered  => 'Delivered',
        OrderStatus.cancelled  => 'Cancelled',
      };
}

class OrderItem {
  const OrderItem({
    required this.name,
    required this.qty,
    required this.unitPrice,
    required this.lineTotal,
    this.imageUrl,
    this.size,
    this.color,
    this.id,
    this.productId,
    this.canReview = false,
    this.reviewId,
    this.reviewRating,
  });

  final String  name;
  final String? imageUrl;
  final String? size;
  final String? color;
  final int     qty;
  final int     unitPrice;
  final int     lineTotal;

  // Review feature (null / false on older server responses)
  final int?    id;
  final int?    productId;
  final bool    canReview;
  final int?    reviewId;
  final int?    reviewRating;

  bool get isReviewed => reviewId != null;

  String get variantText =>
      [if (size != null) 'Size: $size', if (color != null) 'Color: $color'].join(' · ');

  factory OrderItem.fromJson(Map<String, dynamic> j) {
    final r = j['review'] is Map ? Map<String, dynamic>.from(j['review'] as Map) : null;
    return OrderItem(
      name:         _str(j['product_name']) ?? '',
      imageUrl:     _str(j['image_url']),
      size:         _str(j['size']),
      color:        _str(j['color']),
      qty:          _int(j['qty'], 1),
      unitPrice:    _int(j['unit_price']),
      lineTotal:    _int(j['line_total']),
      id:           _intOrNull(j['id']),
      productId:    _intOrNull(j['product_id']),
      canReview:    j['can_review'] == true,
      reviewId:     r == null ? null : _intOrNull(r['id']),
      reviewRating: r == null ? null : _intOrNull(r['rating']),
    );
  }
}

// ── Reviews ──────────────────────────────────────────────────────────────

class ReviewImage {
  const ReviewImage({required this.id, required this.url});
  final int    id;
  final String url;
}

class ShopReview {
  const ShopReview({
    required this.id,
    required this.rating,
    required this.userName,
    required this.createdAt,
    this.comment,
    this.userAvatar,
    this.images = const [],
  });

  final int               id;
  final int               rating;
  final String?           comment;
  final String            userName;
  final String?           userAvatar;
  final DateTime          createdAt;
  final List<ReviewImage> images;

  factory ShopReview.fromJson(Map<String, dynamic> j) {
    final u = j['user'] is Map ? Map<String, dynamic>.from(j['user'] as Map) : const <String, dynamic>{};
    final imgs = <ReviewImage>[];
    if (j['images'] is List) {
      for (final e in j['images'] as List) {
        if (e is Map && _str(e['url']) != null) {
          imgs.add(ReviewImage(id: _int(e['id']), url: _str(e['url'])!));
        } else if (e is String && e.isNotEmpty) {
          imgs.add(ReviewImage(id: 0, url: e));
        }
      }
    }
    return ShopReview(
      id:         _int(j['id']),
      rating:     _int(j['rating']).clamp(1, 5),
      comment:    _str(j['comment']),
      userName:   _str(u['name']) ?? 'Customer',
      userAvatar: _str(u['avatar_url']),
      createdAt:  DateTime.tryParse('${j['created_at']}')?.toLocal() ?? DateTime.now(),
      images:     imgs,
    );
  }
}

class RatingSummary {
  const RatingSummary({required this.average, required this.count, required this.stars});
  final double         average;
  final int            count;
  /// star (1..5) → number of reviews
  final Map<int, int>  stars;

  static const empty = RatingSummary(average: 0, count: 0, stars: {});

  factory RatingSummary.fromJson(Map<String, dynamic> j) {
    final s = j['stars'] is Map ? Map<String, dynamic>.from(j['stars'] as Map) : const <String, dynamic>{};
    return RatingSummary(
      average: _double(j['average']),
      count:   _int(j['count']),
      stars:   {for (var i = 1; i <= 5; i++) i: _int(s['$i'])},
    );
  }
}

/// What the Write Review screen needs (from an order item).
class ReviewTarget {
  const ReviewTarget({
    required this.orderItemId,
    required this.productName,
    this.imageUrl,
    this.variantText = '',
  });

  final int     orderItemId;
  final String  productName;
  final String? imageUrl;
  final String  variantText;
}

class OrderStatusLog {
  const OrderStatusLog({required this.status, required this.at, this.note});
  final OrderStatus status;
  final DateTime    at;
  final String?     note;

  factory OrderStatusLog.fromJson(Map<String, dynamic> j) => OrderStatusLog(
        status: OrderStatusX.parse(_str(j['status'])),
        at:     DateTime.tryParse('${j['created_at']}')?.toLocal() ?? DateTime.now(),
        note:   _str(j['note']),
      );
}

class ShopOrder {
  const ShopOrder({
    required this.orderNo,
    required this.status,
    required this.subtotal,
    required this.deliveryFee,
    required this.total,
    required this.itemCount,
    required this.placedAt,
    this.paymentMethod = 'cod',
    this.paymentStatus = 'unpaid',
    this.firstImage,
    this.canCancel = false,
    this.customerName,
    this.phone,
    this.division,
    this.district,
    this.area,
    this.addressLine,
    this.note,
    this.items = const [],
    this.logs = const [],
  });

  final String      orderNo;
  final OrderStatus status;
  final String      paymentMethod;
  final String      paymentStatus;
  final int         subtotal;
  final int         deliveryFee;
  final int         total;
  final int         itemCount;
  final DateTime    placedAt;
  final String?     firstImage;
  final bool        canCancel;

  // Detail-only
  final String? customerName;
  final String? phone;
  final String? division;
  final String? district;
  final String? area;
  final String? addressLine;
  final String? note;
  final List<OrderItem>      items;
  final List<OrderStatusLog> logs;

  String get paymentLabel => paymentMethod == 'cod' ? 'Cash on Delivery' : paymentMethod;
  String get fullAddress =>
      [addressLine, area, district, division].whereType<String>().join(', ');

  factory ShopOrder.fromJson(Map<String, dynamic> j) => ShopOrder(
        orderNo:       _str(j['order_no']) ?? '',
        status:        OrderStatusX.parse(_str(j['status'])),
        paymentMethod: _str(j['payment_method']) ?? 'cod',
        paymentStatus: _str(j['payment_status']) ?? 'unpaid',
        subtotal:      _int(j['subtotal']),
        deliveryFee:   _int(j['delivery_fee']),
        total:         _int(j['total']),
        itemCount:     _int(j['item_count']),
        placedAt:      DateTime.tryParse('${j['placed_at']}')?.toLocal() ?? DateTime.now(),
        firstImage:    _str(j['first_image']),
        canCancel:     j['can_cancel'] == true,
        customerName:  _str(j['customer_name']),
        phone:         _str(j['phone']),
        division:      _str(j['division']),
        district:      _str(j['district']),
        area:          _str(j['area']),
        addressLine:   _str(j['address_line']),
        note:          _str(j['note']),
        items:         _list(j['items']).map(OrderItem.fromJson).toList(),
        logs:          _list(j['status_logs']).map(OrderStatusLog.fromJson).toList(),
      );
}

/// Delivery details typed on the checkout form.
class DeliveryAddress {
  const DeliveryAddress({
    required this.fullName,
    required this.phone,
    required this.division,
    required this.district,
    required this.addressLine,
    this.area,
    this.note,
  });

  final String  fullName;
  final String  phone;
  final String  division;
  final String  district;
  /// Optional (the checkout form no longer asks for it).
  final String? area;
  final String  addressLine;
  final String? note;
}

/// One line of a "Buy Now" order (not taken from the cart).
class BuyNowLine {
  const BuyNowLine({
    required this.product,
    required this.variant,
    required this.qty,
  });

  final Product        product;
  final ProductVariant variant;
  final int            qty;

  int get lineTotal => variant.price * qty;
  String get variantText => [
        if (variant.size != null) 'Size: ${variant.size}',
        if (variant.color != null) 'Color: ${variant.color}',
      ].join(' · ');
}

class PlaceOrderRequest {
  const PlaceOrderRequest({
    required this.address,
    required this.idempotencyKey,
    this.buyNow,
  });

  final DeliveryAddress   address;
  /// null → order the whole server cart.
  final List<BuyNowLine>? buyNow;
  /// Same key for every retry of one checkout → never two orders.
  final String            idempotencyKey;
}

// ── Errors ────────────────────────────────────────────────────────────────

enum ShopErrorKind { network, unauthorized, validation, outOfStock, notFound, server }

class OutOfStockItem {
  const OutOfStockItem({required this.name, required this.available});
  final String name;
  final int    available;
}

class ShopException implements Exception {
  const ShopException(
    this.kind,
    this.message, {
    this.fieldErrors = const {},
    this.outOfStock = const [],
  });

  final ShopErrorKind          kind;
  final String                 message;
  final Map<String, String>    fieldErrors;
  final List<OutOfStockItem>   outOfStock;

  @override
  String toString() => message;
}
