import '../models/shopping_models.dart';
import 'mock_shopping_repository.dart';

/// Shopping data source. The UI only talks to this interface.
///
/// TODO: connect API — create `ApiShoppingRepository implements
/// ShoppingRepository` (e.g. with the app's ApiClient) and set it in
/// [ShoppingRepository.instance]. No screen needs to change.
abstract class ShoppingRepository {
  static ShoppingRepository instance = MockShoppingRepository();

  Future<List<ShoppingCategory>> getCategories();
  Future<List<Product>>          getProducts({String? categoryId});
  Future<Product?>               getProductById(String id);
  Future<Order>                  placeOrder(OrderRequest request);
  Future<List<Order>>            getMyOrders();

  /// Delivery charge for an option (from the API later).
  int deliveryCharge(DeliveryOption option);
}
