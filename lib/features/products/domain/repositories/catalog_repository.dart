import 'package:deux_lapins/features/products/domain/models/product.dart';
import 'package:deux_lapins/features/products/domain/models/product_category.dart';

abstract class CatalogRepository {
  Future<List<Product>> getProducts({
    String sort = 'newest',
    String? categoryCode,
  });
  Future<Product?> getProduct(String productId);
  Future<List<ProductCategory>> getCategories();
}