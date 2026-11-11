import 'dart:math';

import '../models/shopping_models.dart';
import 'shopping_repository.dart';

/// In-memory mock data with a fake ~600 ms delay so loading states show.
/// Orders placed in this session are kept in memory.
class MockShoppingRepository implements ShoppingRepository {
  static const _delay = Duration(milliseconds: 600);

  final List<Order> _orders = [];
  final _rand = Random();

  static const _categories = <ShoppingCategory>[
    ShoppingCategory(id: 'fashion',     name: 'Fashion',     icon: '👗'),
    ShoppingCategory(id: 'electronics', name: 'Electronics', icon: '🎧'),
    ShoppingCategory(id: 'beauty',      name: 'Beauty',      icon: '💄'),
    ShoppingCategory(id: 'home',        name: 'Home',        icon: '🏠'),
    ShoppingCategory(id: 'gadgets',     name: 'Gadgets',     icon: '📱'),
  ];

  // Images left empty on purpose → widget placeholder.
  static const _products = <Product>[
    Product(
      id: 'p1', name: 'Premium Cotton Panjabi — Royal Purple Edition',
      description: 'Soft premium cotton panjabi with fine embroidery on the collar '
          'and placket. Breathable fabric, perfect for Eid, weddings and festive '
          'evenings. Regular fit, machine washable.',
      price: 2490, discountPrice: 1890, images: ['', ''], category: 'fashion',
      rating: 4.6, reviewCount: 128, stock: 24,
      sizes: ['M', 'L', 'XL', 'XXL'], colors: ['Purple', 'Black', 'White'],
    ),
    Product(
      id: 'p2', name: 'Women\'s Silk Saree with Golden Border',
      description: 'Elegant silk saree with a rich golden border and a matching '
          'blouse piece. Lightweight and comfortable for all-day wear.',
      price: 4500, discountPrice: 3200, images: [''], category: 'fashion',
      rating: 4.8, reviewCount: 86, stock: 9, colors: ['Red', 'Pink', 'Blue'],
    ),
    Product(
      id: 'p3', name: 'Casual Sneakers — Lightweight Running Shoes',
      description: 'Breathable mesh upper, cushioned sole and anti-slip grip. '
          'Great for daily walks, gym and running.',
      price: 1850, images: ['', ''], category: 'fashion',
      rating: 4.3, reviewCount: 211, stock: 40, sizes: ['39', '40', '41', '42', '43'],
    ),
    Product(
      id: 'p4', name: 'Wireless Bluetooth Earbuds Pro (ANC)',
      description: 'Active noise cancellation, 30 hours total battery with the '
          'charging case, low-latency game mode and IPX5 water resistance.',
      price: 3990, discountPrice: 2490, images: ['', '', ''], category: 'electronics',
      rating: 4.5, reviewCount: 342, stock: 18, colors: ['Black', 'White'],
    ),
    Product(
      id: 'p5', name: 'Smart Watch with AMOLED Display',
      description: '1.43" AMOLED display, heart-rate and SpO2 monitoring, 100+ '
          'sport modes and up to 10 days of battery life.',
      price: 5490, discountPrice: 4290, images: ['', ''], category: 'electronics',
      rating: 4.4, reviewCount: 97, stock: 0, colors: ['Black', 'Silver'],
    ),
    Product(
      id: 'p6', name: 'Portable Power Bank 20000mAh Fast Charge',
      description: '22.5W fast charging, dual USB-A + USB-C output and a digital '
          'battery display. Charges a phone 4–5 times.',
      price: 1990, images: [''], category: 'electronics',
      rating: 4.2, reviewCount: 158, stock: 55,
    ),
    Product(
      id: 'p7', name: 'Matte Liquid Lipstick Set (6 Shades)',
      description: 'Long-lasting, transfer-proof matte finish in six everyday '
          'shades. Enriched with vitamin E.',
      price: 1200, discountPrice: 799, images: [''], category: 'beauty',
      rating: 4.7, reviewCount: 412, stock: 33,
    ),
    Product(
      id: 'p8', name: 'Vitamin C Brightening Face Serum 30ml',
      description: 'Brightens dull skin, evens tone and boosts hydration. '
          'Suitable for all skin types.',
      price: 950, images: ['', ''], category: 'beauty',
      rating: 4.5, reviewCount: 265, stock: 70,
    ),
    Product(
      id: 'p9', name: 'LED Ring Light 10" with Tripod Stand',
      description: 'Three light modes with 10 brightness levels, phone holder and '
          'an adjustable tripod — made for live streaming and selfies.',
      price: 1650, discountPrice: 1290, images: ['', ''], category: 'home',
      rating: 4.6, reviewCount: 189, stock: 21,
    ),
    Product(
      id: 'p10', name: 'Aroma Diffuser with 7-Color Night Light',
      description: 'Ultrasonic cool-mist diffuser, 300 ml tank, auto shut-off and '
          'a soft color-changing light.',
      price: 1450, images: [''], category: 'home',
      rating: 4.1, reviewCount: 64, stock: 15, colors: ['Wood', 'White'],
    ),
    Product(
      id: 'p11', name: 'Gaming Phone Cooler — Magnetic RGB',
      description: 'Semiconductor cooling with a magnetic mount and RGB light; '
          'keeps the phone cool during long games and lives.',
      price: 1290, discountPrice: 990, images: [''], category: 'gadgets',
      rating: 4.3, reviewCount: 143, stock: 28,
    ),
    Product(
      id: 'p12', name: 'Mini Wireless Lavalier Microphone (Type-C)',
      description: 'Clip-on wireless mic with noise reduction for clear voice in '
          'live streams, vlogs and calls. Plug and play.',
      price: 1890, discountPrice: 1490, images: ['', ''], category: 'gadgets',
      rating: 4.6, reviewCount: 231, stock: 12,
    ),
  ];

  @override
  Future<List<ShoppingCategory>> getCategories() async {
    await Future<void>.delayed(_delay);
    return _categories;
  }

  @override
  Future<List<Product>> getProducts({String? categoryId}) async {
    await Future<void>.delayed(_delay);
    if (categoryId == null) return _products;
    return _products.where((p) => p.category == categoryId).toList();
  }

  @override
  Future<Product?> getProductById(String id) async {
    await Future<void>.delayed(_delay);
    for (final p in _products) {
      if (p.id == id) return p;
    }
    return null;
  }

  @override
  int deliveryCharge(DeliveryOption option) =>
      option == DeliveryOption.insideDhaka ? 70 : 130;

  @override
  Future<Order> placeOrder(OrderRequest request) async {
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    final subtotal = request.items.fold<int>(0, (n, i) => n + i.lineTotal);
    final order = Order(
      id: 'ORD-${DateTime.now().millisecondsSinceEpoch % 1000000}'
          '${_rand.nextInt(90) + 10}',
      items:          List.unmodifiable(request.items),
      subtotal:       subtotal,
      deliveryCharge: deliveryCharge(request.delivery),
      customer:       request.customer,
      delivery:       request.delivery,
      paymentMethod:  request.paymentMethod,
      status:         OrderStatus.pending,
      createdAt:      DateTime.now(),
    );
    _orders.insert(0, order);
    return order;
  }

  @override
  Future<List<Order>> getMyOrders() async {
    await Future<void>.delayed(_delay);
    return [..._orders, ..._sampleOrders()];
  }

  /// A few older sample orders so every status chip can be seen.
  List<Order> _sampleOrders() {
    const customer = CustomerInfo(
      fullName: 'Sample Customer', phone: '01700000000',
      district: 'Dhaka', area: 'Dhanmondi', address: 'House 12, Road 5',
    );
    Order o(String id, int days, OrderStatus st, List<CartItem> items) => Order(
          id: id,
          items: items,
          subtotal: items.fold(0, (n, i) => n + i.lineTotal),
          deliveryCharge: 70,
          customer: customer,
          delivery: DeliveryOption.insideDhaka,
          paymentMethod: PaymentMethod.cashOnDelivery,
          status: st,
          createdAt: DateTime.now().subtract(Duration(days: days)),
        );
    return [
      o('ORD-482910', 2, OrderStatus.confirmed,
          [CartItem(product: _products[3], quantity: 1, color: 'Black')]),
      o('ORD-473305', 6, OrderStatus.shipped,
          [CartItem(product: _products[6], quantity: 2)]),
      o('ORD-461127', 14, OrderStatus.delivered, [
        CartItem(product: _products[0], quantity: 1, size: 'L', color: 'Purple'),
        CartItem(product: _products[8], quantity: 1),
      ]),
      o('ORD-450086', 30, OrderStatus.cancelled,
          [CartItem(product: _products[10], quantity: 1)]),
    ];
  }
}
