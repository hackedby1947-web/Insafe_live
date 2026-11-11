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
import 'screens/shopping_home_screen.dart';

/// Shopping paths.
class ShoppingPaths {
  ShoppingPaths._();

  static const home     = '/shopping';
  static const cart     = '/shopping/cart';
  static const checkout = '/shopping/checkout';
  static const success  = '/shopping/success';
  static const orders   = '/shopping/orders';

  static String product(String id) => '/shopping/product/$id';
  static String order(String id)   => '/shopping/orders/$id';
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
    path: '/shopping/product/:id',
    builder: (_, state) =>
        _withCart(ProductDetailsScreen(productId: state.pathParameters['id']!)),
  ),
  GoRoute(
    path: ShoppingPaths.cart,
    builder: (_, __) => _withCart(const CartScreen()),
  ),
  GoRoute(
    path: ShoppingPaths.checkout,
    // extra: List<CartItem> for "Order Now" (single item); null = whole cart.
    builder: (_, state) => _withCart(
      CheckoutScreen(buyNowItems: state.extra is List<CartItem> ? state.extra as List<CartItem> : null),
    ),
  ),
  GoRoute(
    path: ShoppingPaths.success,
    builder: (_, state) => _withCart(OrderSuccessScreen(order: state.extra as Order)),
  ),
  GoRoute(
    path: ShoppingPaths.orders,
    builder: (_, __) => _withCart(const MyOrdersScreen()),
  ),
  GoRoute(
    path: '/shopping/orders/:id',
    builder: (_, state) => _withCart(OrderDetailsScreen(order: state.extra as Order)),
  ),
];
