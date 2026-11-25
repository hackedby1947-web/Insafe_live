// Layout guard for the Shopping screens: renders the home pieces, the product
// grid, cart tiles and the checkout form at 360x800 and 412x915 with long
// Bengali/emoji names and the largest allowed text scale, and fails on any
// RenderFlex overflow. Uses the mock repository (no network).
import 'package:dexo_live/features/shopping/bloc/cart_bloc.dart';
import 'package:dexo_live/features/shopping/data/mock_shopping_repository.dart';
import 'package:dexo_live/features/shopping/data/shopping_repository.dart';
import 'package:dexo_live/features/shopping/models/shopping_models.dart';
import 'package:dexo_live/features/shopping/screens/checkout_screen.dart';
import 'package:dexo_live/features/shopping/screens/product_details_screen.dart';
import 'package:dexo_live/features/shopping/screens/product_reviews_screen.dart';
import 'package:dexo_live/features/shopping/screens/shopping_home_screen.dart';
import 'package:dexo_live/features/shopping/screens/write_review_screen.dart';
import 'package:dexo_live/features/shopping/shopping_theme.dart';
import 'package:dexo_live/features/shopping/widgets/home_widgets.dart';
import 'package:dexo_live/features/shopping/widgets/review_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

const _longName = 'অসাধারণ ব্লুটুথ ওয়্যারলেস হেডফোন সুপার বেস 😀✨ Extra Long Product Name';

final _products = List.generate(6, (i) => Product(
      id: i + 1,
      name: i.isEven ? _longName : 'Smart Watch Fitness Tracker',
      price: 1399999 + i,
      oldPrice: i == 3 ? null : 1999999,
      ratingAvg: i == 1 ? 0 : 4.6,
      ratingCount: i == 1 ? 0 : 2500,
      defaultVariantId: i,
    ));

Widget _home() => ShopPage(
      lightStatusBar: true,
      child: Builder(builder: (context) {
        final s = shopScale(context);
        return CustomScrollView(slivers: [
          SliverToBoxAdapter(
            child: ShopHeader(
              notifications: 3, cartCount: 120, bottomInset: 26,
              onBell: () {}, onCart: () {}, onSearch: (_) {}, onFilter: () {},
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 12)),
          SliverToBoxAdapter(
            child: BannerCarousel(
              banners: const [
                ShopBanner(id: 1, title: 'Big Sale Mega Festival', subtitle: 'Up to 70% OFF\nShop More, Save More!'),
                ShopBanner(id: 2, title: 'বিশাল ছাড়', subtitle: 'সর্বোচ্চ 50% ছাড়'),
              ],
              onTap: (_) {},
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.all(14 * s),
            sliver: SliverToBoxAdapter(
              child: CategoryStrip(
                categories: const [
                  ShopCategory(id: 1, name: 'Mobiles'),
                  ShopCategory(id: 2, name: 'Laptops'),
                  ShopCategory(id: 3, name: 'Fashion'),
                  ShopCategory(id: 4, name: 'Electronics'),
                  ShopCategory(id: 5, name: 'Home & Living বাড়ি'),
                  ShopCategory(id: 6, name: 'Beauty'),
                ],
                onTap: (_) {},
              ),
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: 14 * s),
            sliver: const SliverToBoxAdapter(child: InfoCards()),
          ),
          SliverPadding(
            padding: EdgeInsets.all(14 * s),
            sliver: ProductGridSliver(
              products: _products, skeletons: 2, onTap: (_) {}, onAdd: (_) {}),
          ),
        ]);
      }),
    );

Future<void> _pumpAt(WidgetTester t, Size size, Widget child) async {
  t.view.physicalSize = size * 3;
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  await t.pumpWidget(MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(size: size, devicePixelRatio: 3, textScaler: const TextScaler.linear(1.3)),
      child: BlocProvider<CartBloc>.value(value: CartBloc.shared, child: child),
    ),
  ));
  await t.pump(const Duration(milliseconds: 600));
}

void main() {
  setUpAll(() => ShoppingRepository.instance = MockShoppingRepository());

  for (final size in const [Size(360, 800), Size(412, 915)]) {
    testWidgets('home pieces have no overflow at ${size.width}x${size.height}', (t) async {
      await _pumpAt(t, size, _home());
      expect(t.takeException(), isNull);
      // scroll through the whole page so every card is laid out
      await t.drag(find.byType(CustomScrollView), const Offset(0, -2000));
      await t.pump(const Duration(milliseconds: 300));
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox()); // stops the carousel timer
    });

    testWidgets('checkout (buy now) has no overflow at ${size.width}x${size.height}', (t) async {
      await _pumpAt(t, size, CheckoutScreen(buyNowItems: [
        BuyNowLine(
          product: _products.first,
          variant: const ProductVariant(id: 1, price: 1399999, stock: 5, size: 'XXL', color: 'Midnight Black'),
          qty: 2,
        ),
      ]));
      expect(t.takeException(), isNull);
      await t.drag(find.byType(ListView), const Offset(0, -1500));
      await t.pump(const Duration(milliseconds: 300));
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('write review has no overflow at ${size.width}x${size.height}', (t) async {
      await _pumpAt(t, size, const WriteReviewScreen(target: ReviewTarget(
        orderItemId: 1, productName: _longName, variantText: 'Size: XXL · Color: Midnight Black')));
      await t.tap(find.byIcon(Icons.star_outline_rounded).at(3)); // 4 stars
      await t.pump();
      expect(find.text('Very good'), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.drag(find.byType(ListView), const Offset(0, -1200));
      await t.pump(const Duration(milliseconds: 300));
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('product reviews list has no overflow at ${size.width}x${size.height}', (t) async {
      await _pumpAt(t, size, const ProductReviewsScreen(productId: 1));
      await t.pump(const Duration(seconds: 1));
      expect(find.byType(ReviewTile), findsWidgets);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('product details + reviews section, no overflow at ${size.width}x${size.height}', (t) async {
      await _pumpAt(t, size, const ProductDetailsScreen(productId: 1));
      await t.pump(const Duration(seconds: 2));
      expect(t.takeException(), isNull);
      await t.drag(find.byType(ListView).first, const Offset(0, -2500));
      await t.pump(const Duration(seconds: 1));
      expect(find.text('Ratings & Reviews'), findsOneWidget);
      expect(find.byType(RatingSummaryView), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    });
  }

  test('order item parses review fields and old responses', () {
    final withReview = OrderItem.fromJson({
      'product_name': 'Saree', 'qty': 1, 'unit_price': 1000, 'line_total': 1000,
      'id': 7, 'product_id': 3, 'can_review': false, 'review': {'id': 9, 'rating': 4},
    });
    expect(withReview.isReviewed, isTrue);
    expect(withReview.reviewRating, 4);
    final old = OrderItem.fromJson({'product_name': 'Saree', 'qty': 1, 'unit_price': 1000, 'line_total': 1000});
    expect(old.isReviewed, isFalse);
    expect(old.canReview, isFalse);
    expect(old.id, isNull);
    final p = Product.fromJson({'id': 1, 'name': 'x', 'price': 10, 'average_rating': 4.5, 'review_count': 12});
    expect(p.ratingAvg, 4.5);
    expect(p.ratingCount, 12);
    final pOld = Product.fromJson({'id': 1, 'name': 'x', 'price': 10, 'rating_avg': 3, 'rating_count': 2});
    expect(pOld.ratingCount, 2);
  });
}
