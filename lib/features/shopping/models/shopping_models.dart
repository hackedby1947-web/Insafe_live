// Shopping models (UI + mock data now; `fromJson` can be added when the
// API is connected). Prices are whole Taka.
// TODO: connect API — add fromJson/toJson matching the backend payloads.

class ShoppingCategory {
  const ShoppingCategory({required this.id, required this.name, required this.icon});

  final String id;
  final String name;
  /// Emoji used as the chip icon.
  final String icon;
}

class Product {
  const Product({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.images,
    required this.category,
    required this.rating,
    required this.reviewCount,
    required this.stock,
    this.discountPrice,
    this.sizes = const [],
    this.colors = const [],
  });

  final String       id;
  final String       name;
  final String       description;
  /// Regular price.
  final int          price;
  /// Sale price (null = no discount).
  final int?         discountPrice;
  /// Image URLs (empty / failing → widget placeholder).
  final List<String> images;
  /// Category id.
  final String       category;
  final double       rating;
  final int          reviewCount;
  final int          stock;
  final List<String> sizes;
  /// Color names, e.g. "Black".
  final List<String> colors;

  /// Price the customer pays.
  int get finalPrice => discountPrice ?? price;
  bool get hasDiscount => discountPrice != null && discountPrice! < price;
  int get discountPercent =>
      hasDiscount ? (((price - discountPrice!) / price) * 100).round() : 0;
  bool get inStock => stock > 0;
}

class CartItem {
  const CartItem({
    required this.product,
    required this.quantity,
    this.size,
    this.color,
  });

  final Product product;
  final int     quantity;
  final String? size;
  final String? color;

  /// Same product + same variant → same cart line.
  String get key => '${product.id}|${size ?? ''}|${color ?? ''}';
  int get lineTotal => product.finalPrice * quantity;

  String get variantText =>
      [if (size != null) 'Size: $size', if (color != null) 'Color: $color'].join(' · ');

  CartItem copyWith({int? quantity}) =>
      CartItem(product: product, quantity: quantity ?? this.quantity, size: size, color: color);
}

enum DeliveryOption { insideDhaka, outsideDhaka }

extension DeliveryOptionX on DeliveryOption {
  String get label => this == DeliveryOption.insideDhaka ? 'Inside Dhaka' : 'Outside Dhaka';
  String get eta   => this == DeliveryOption.insideDhaka ? '1–2 days' : '3–5 days';
}

enum PaymentMethod { cashOnDelivery, bkash, nagad }

extension PaymentMethodX on PaymentMethod {
  String get label => switch (this) {
        PaymentMethod.cashOnDelivery => 'Cash on Delivery',
        PaymentMethod.bkash          => 'bKash',
        PaymentMethod.nagad          => 'Nagad',
      };
}

enum OrderStatus { pending, confirmed, shipped, delivered, cancelled }

extension OrderStatusX on OrderStatus {
  String get label => switch (this) {
        OrderStatus.pending   => 'Pending',
        OrderStatus.confirmed => 'Confirmed',
        OrderStatus.shipped   => 'Shipped',
        OrderStatus.delivered => 'Delivered',
        OrderStatus.cancelled => 'Cancelled',
      };
}

class CustomerInfo {
  const CustomerInfo({
    required this.fullName,
    required this.phone,
    required this.district,
    required this.area,
    required this.address,
    this.note,
  });

  final String  fullName;
  final String  phone;
  final String  district;
  final String  area;
  final String  address;
  final String? note;
}

class Order {
  const Order({
    required this.id,
    required this.items,
    required this.subtotal,
    required this.deliveryCharge,
    required this.customer,
    required this.delivery,
    required this.paymentMethod,
    required this.status,
    required this.createdAt,
  });

  final String          id;
  final List<CartItem>  items;
  final int             subtotal;
  final int             deliveryCharge;
  final CustomerInfo    customer;
  final DeliveryOption  delivery;
  final PaymentMethod   paymentMethod;
  final OrderStatus     status;
  final DateTime        createdAt;

  int get total => subtotal + deliveryCharge;
  int get itemCount => items.fold(0, (n, i) => n + i.quantity);
}

/// What the checkout sends to the repository.
class OrderRequest {
  const OrderRequest({
    required this.items,
    required this.customer,
    required this.delivery,
    required this.paymentMethod,
  });

  final List<CartItem>  items;
  final CustomerInfo    customer;
  final DeliveryOption  delivery;
  final PaymentMethod   paymentMethod;
}
