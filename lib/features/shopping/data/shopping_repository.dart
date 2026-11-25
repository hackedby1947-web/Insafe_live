import '../models/shopping_models.dart';
import 'api_shopping_repository.dart';

/// Shopping data source. Screens and the cart only talk to this interface.
/// Errors are thrown as [ShopException].
///
/// Production uses [ApiShoppingRepository] (/api/v1/shop). For design work
/// without a server, set `ShoppingRepository.instance = MockShoppingRepository();`.
abstract class ShoppingRepository {
  static ShoppingRepository instance = ApiShoppingRepository();

  // Catalog
  Future<List<ShopBanner>>   banners();
  Future<List<ShopCategory>> categories();
  Future<Paged<Product>>     products({int? categoryId, String? query, String sort = 'newest', int page = 1});
  Future<Paged<Product>>     bestSelling({int page = 1});
  Future<Product>            product(int id);

  // Wishlist
  Future<Paged<Product>>     wishlist({int page = 1});
  /// Returns the new state (true = in wishlist).
  Future<bool>               toggleWishlist(int productId);

  // Cart (server cart)
  Future<CartSnapshot>       cart();
  Future<CartSnapshot>       addToCart({required int productId, required int variantId, required int qty});
  Future<CartSnapshot>       updateCartQty(int lineId, int qty);
  Future<CartSnapshot>       removeCartLine(int lineId);
  Future<CartSnapshot>       clearCart();

  // Orders
  Future<ShopOrder>          placeOrder(PlaceOrderRequest request);
  Future<Paged<ShopOrder>>   myOrders({int page = 1});
  Future<ShopOrder>          order(String orderNo);
  Future<ShopOrder>          cancelOrder(String orderNo);

  // Reviews
  Future<Paged<ShopReview>>  productReviews(int productId, {int page = 1});
  Future<RatingSummary>      ratingSummary(int productId);
  /// [imagePaths] = local files (already compressed). Max 5.
  Future<ShopReview>         createReview({
    required int orderItemId,
    required int rating,
    String? comment,
    List<String> imagePaths = const [],
  });
}
