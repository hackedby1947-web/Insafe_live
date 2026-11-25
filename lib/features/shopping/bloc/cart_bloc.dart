import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/shopping_repository.dart';
import '../models/shopping_models.dart';

class CartState {
  const CartState({
    this.cart = const CartSnapshot(),
    this.loading = false,
    this.loaded = false,
    this.error,
    this.busyLines = const {},
  });

  final CartSnapshot cart;
  final bool         loading;
  final bool         loaded;
  final String?      error;
  /// Cart lines with a request in flight (their buttons are disabled).
  final Set<int>     busyLines;

  int  get count   => cart.count;
  bool get isEmpty => cart.isEmpty;

  CartState copyWith({
    CartSnapshot? cart,
    bool? loading,
    bool? loaded,
    String? error,
    bool clearError = false,
    Set<int>? busyLines,
  }) =>
      CartState(
        cart:      cart ?? this.cart,
        loading:   loading ?? this.loading,
        loaded:    loaded ?? this.loaded,
        error:     clearError ? null : (error ?? this.error),
        busyLines: busyLines ?? this.busyLines,
      );
}

/// The server cart, shared by all shopping screens. Every change waits for
/// the server (no optimistic totals), so prices/stock are always the
/// server's. Methods return a [ShopException] on failure (null = ok).
class CartBloc extends Cubit<CartState> {
  CartBloc() : super(const CartState());

  static final CartBloc shared = CartBloc();

  ShoppingRepository get _repo => ShoppingRepository.instance;

  Future<void> load() async {
    if (state.loading) return;
    emit(state.copyWith(loading: true, clearError: true));
    try {
      final c = await _repo.cart();
      emit(state.copyWith(cart: c, loading: false, loaded: true));
    } on ShopException catch (e) {
      emit(state.copyWith(loading: false, error: e.message));
    } catch (_) {
      emit(state.copyWith(loading: false, error: 'Could not load your cart'));
    }
  }

  Future<ShopException?> add({required int productId, required int variantId, int qty = 1}) =>
      _run(null, () => _repo.addToCart(productId: productId, variantId: variantId, qty: qty));

  Future<ShopException?> setQty(int lineId, int qty) =>
      _run(lineId, () => qty <= 0 ? _repo.removeCartLine(lineId) : _repo.updateCartQty(lineId, qty));

  Future<ShopException?> remove(int lineId) =>
      _run(lineId, () => _repo.removeCartLine(lineId));

  /// After an order from the cart the server already emptied it.
  void clearLocal() => emit(state.copyWith(cart: const CartSnapshot(), loaded: true));

  Future<ShopException?> _run(int? lineId, Future<CartSnapshot> Function() call) async {
    if (lineId != null) {
      if (state.busyLines.contains(lineId)) return null; // ignore repeated taps
      emit(state.copyWith(busyLines: {...state.busyLines, lineId}));
    }
    try {
      final c = await call();
      emit(state.copyWith(
        cart: c, loaded: true, clearError: true,
        busyLines: lineId == null ? null : ({...state.busyLines}..remove(lineId)),
      ));
      return null;
    } on ShopException catch (e) {
      if (lineId != null) emit(state.copyWith(busyLines: {...state.busyLines}..remove(lineId)));
      return e;
    } catch (e) {
      if (lineId != null) emit(state.copyWith(busyLines: {...state.busyLines}..remove(lineId)));
      return ShopException(ShopErrorKind.server, 'Something went wrong. Please try again.');
    }
  }
}

/// Wishlist hearts shared by every product card. Optimistic toggle (safe:
/// it is reverted if the server refuses).
class WishlistStore extends ChangeNotifier {
  WishlistStore._();
  static final WishlistStore shared = WishlistStore._();

  final Map<int, bool> _state = {};
  final Set<int> _busy = {};

  bool isFav(Product p) => _state[p.id] ?? p.isWishlisted;

  /// Returns an error message, or null.
  Future<String?> toggle(Product p) async {
    if (_busy.contains(p.id)) return null;
    final before = isFav(p);
    _busy.add(p.id);
    _state[p.id] = !before;
    notifyListeners();
    try {
      _state[p.id] = await ShoppingRepository.instance.toggleWishlist(p.id);
      return null;
    } on ShopException catch (e) {
      _state[p.id] = before;
      return e.message;
    } catch (_) {
      _state[p.id] = before;
      return 'Could not update wishlist';
    } finally {
      _busy.remove(p.id);
      notifyListeners();
    }
  }
}
