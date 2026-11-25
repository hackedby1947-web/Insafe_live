import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'bloc/cart_bloc.dart';
import 'models/shopping_models.dart';
import 'screens/cart_screen.dart';
import 'screens/checkout_screen.dart';
import 'screens/my_orders_screen.dart';
import 'screens/order_details_screen.dart';
import 'screens/order_success_screen.dart';
import 'screens/product_details_screen.dart';
import 'screens/product_list_screen.dart';
import 'screens/product_reviews_screen.dart';
import 'screens/shopping_home_screen.dart';
import 'screens/wishlist_screen.dart';
import 'screens/write_review_screen.dart';

/// Shopping paths.
class ShoppingPaths {
  ShoppingPaths._();

  static const home     = '/shopping';
  static const cart     = '/shopping/cart';
  static const checkout = '/shopping/checkout';
  static const success  = '/shopping/success';
  static const orders   = '/shopping/orders';
  static const wishlist = '/shopping/wishlist';
  static const writeReview = '/shopping/review';

  static String product(int id)        => '/shopping/product/$id';
  static String productReviews(int id) => '/shopping/product/$id/reviews';
  static String order(String orderNo)  => '/shopping/orders/${Uri.encodeComponent(orderNo)}';

  static String list({int? categoryId, String? query, String? title, String? sort}) =>
      Uri(path: '/shopping/products', queryParameters: {
        if (categoryId != null) 'category': '$categoryId',
        if (query != null) 'q': query,
        if (title != null) 'title': title,
        if (sort != null) 'sort': sort,
      }).toString();
}

/// Back to the Shopping home that is already in the stack (go_router names
/// each page after its route path), keeping the app's Home under it.
void popToShoppingHome(BuildContext context) {
  Navigator.of(context).popUntil(
    (r) => r.settings.name == ShoppingPaths.home || r.isFirst,
  );
}

/// Every shopping screen gets the one shared cart.
Widget _withCart(Widget child) =>
    BlocProvider<CartBloc>.value(value: CartBloc.shared, child: child);

/// All shopping routes — registered in the app router with
/// `...shoppingRoutes`.
final List<RouteBase> shoppingRoutes = [
  GoRoute(
    path: ShoppingPaths.home,
    builder: (_, __) => _withCart(const ShoppingHomeScreen()),
  ),
  GoRoute(
    path: '/shopping/products',
    builder: (_, state) {
      final q = state.uri.queryParameters;
      return _withCart(ProductListScreen(
        categoryId: int.tryParse(q['category'] ?? ''),
        query: (q['q']?.trim().isEmpty ?? true) ? null : q['q']!.trim(),
        title: q['title'],
        sort: q['sort'],
      ));
    },
  ),
  GoRoute(
    path: '/shopping/product/:id',
    builder: (_, state) => _withCart(
        ProductDetailsScreen(productId: int.tryParse(state.pathParameters['id']!) ?? 0)),
  ),
  GoRoute(
    path: ShoppingPaths.cart,
    builder: (_, __) => _withCart(const CartScreen()),
  ),
  GoRoute(
    path: ShoppingPaths.checkout,
    // extra: List<BuyNowLine> for "Buy Now"; null = whole cart.
    builder: (_, state) => _withCart(CheckoutScreen(
      buyNowItems: state.extra is List<BuyNowLine> ? state.extra as List<BuyNowLine> : null,
    )),
  ),
  GoRoute(
    path: ShoppingPaths.success,
    redirect: (_, state) => state.extra is ShopOrder ? null : ShoppingPaths.orders,
    builder: (_, state) => _withCart(OrderSuccessScreen(order: state.extra as ShopOrder)),
  ),
  GoRoute(
    path: ShoppingPaths.orders,
    builder: (_, __) => _withCart(const MyOrdersScreen()),
  ),
  GoRoute(
    path: '/shopping/orders/:orderNo',
    builder: (_, state) => _withCart(OrderDetailsScreen(orderNo: state.pathParameters['orderNo']!)),
  ),
  GoRoute(
    path: ShoppingPaths.wishlist,
    builder: (_, __) => _withCart(const WishlistScreen()),
  ),
  GoRoute(
    path: '/shopping/product/:id/reviews',
    builder: (_, state) => _withCart(
        ProductReviewsScreen(productId: int.tryParse(state.pathParameters['id']!) ?? 0)),
  ),
  GoRoute(
    path: ShoppingPaths.writeReview,
    // extra: ReviewTarget (from an order item); without it → My Orders.
    redirect: (_, state) => state.extra is ReviewTarget ? null : ShoppingPaths.orders,
    builder: (_, state) => _withCart(WriteReviewScreen(target: state.extra as ReviewTarget)),
  ),
];
