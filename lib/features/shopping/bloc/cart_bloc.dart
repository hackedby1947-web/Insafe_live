import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/shopping_models.dart';

// ── Events ──────────────────────────────────────────────────────────────────

abstract class CartEvent {}

class CartItemAdded extends CartEvent {
  CartItemAdded(this.item);
  final CartItem item;
}

class CartQuantityChanged extends CartEvent {
  CartQuantityChanged(this.key, this.quantity);
  final String key;
  final int    quantity;
}

class CartItemRemoved extends CartEvent {
  CartItemRemoved(this.key);
  final String key;
}

class CartCleared extends CartEvent {}

// ── State ───────────────────────────────────────────────────────────────────

class CartState {
  const CartState({this.items = const []});

  final List<CartItem> items;

  int get count    => items.fold(0, (n, i) => n + i.quantity);
  int get subtotal => items.fold(0, (n, i) => n + i.lineTotal);
  bool get isEmpty => items.isEmpty;
}

// ── Bloc ────────────────────────────────────────────────────────────────────

/// Cart kept in memory for now.
/// TODO: connect API — persist / sync the cart with the backend if needed.
class CartBloc extends Bloc<CartEvent, CartState> {
  CartBloc() : super(const CartState()) {
    on<CartItemAdded>((e, emit) {
      final items = [...state.items];
      final i = items.indexWhere((x) => x.key == e.item.key);
      if (i == -1) {
        items.add(e.item);
      } else {
        final max = e.item.product.stock;
        final q   = (items[i].quantity + e.item.quantity).clamp(1, max < 1 ? 1 : max);
        items[i] = items[i].copyWith(quantity: q);
      }
      emit(CartState(items: items));
    });
    on<CartQuantityChanged>((e, emit) {
      final items = state.items
          .map((x) => x.key == e.key ? x.copyWith(quantity: e.quantity) : x)
          .where((x) => x.quantity > 0)
          .toList();
      emit(CartState(items: items));
    });
    on<CartItemRemoved>((e, emit) {
      emit(CartState(items: state.items.where((x) => x.key != e.key).toList()));
    });
    on<CartCleared>((_, emit) => emit(const CartState()));
  }

  /// One cart shared by all shopping screens (created here, so the app's
  /// root providers stay unchanged).
  static final CartBloc shared = CartBloc();
}
