import 'package:deux_lapins/features/products/domain/models/product.dart';

abstract class WishlistRepository {
  Future<List<Product>> getProducts();
  Future<void> setSaved(String productId, bool saved);
}