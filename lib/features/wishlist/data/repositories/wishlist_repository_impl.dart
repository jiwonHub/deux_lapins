import 'package:deux_lapins/core/network/rest_api_client.dart';
import 'package:deux_lapins/features/products/data/models/product_model.dart';
import 'package:deux_lapins/features/products/domain/models/product.dart';
import 'package:deux_lapins/features/wishlist/domain/repositories/wishlist_repository.dart';

class WishlistRepositoryImpl implements WishlistRepository {
  const WishlistRepositoryImpl(this._client);
  final RestApiClient _client;

  @override
  Future<List<Product>> getProducts() async {
    final results = <Product>[];
    var page = 0;

    while (true) {
      final response = await _client.request(
        'GET', '/wishlists', authenticated: true,
        queryParameters: {'page': '$page', 'size': '100'},
      );
      final data = response['data'];
      if (data is! List) {
        throw const FormatException('위시리스트 응답이 배열이 아닙니다.');
      }

      for (final item in data) {
        final row = Map<String, dynamic>.from(item as Map);
        final product = row['product'];
        if (product is! Map) {
          throw const FormatException('위시리스트 상품 정보가 없습니다.');
        }
        results.add(ProductModel.fromApiSummaryJson(
          Map<String, dynamic>.from(product),
        ).toEntity());
      }

      final meta = response['meta'];
      final totalPages = meta is Map
          ? (meta['totalPages'] as num?)?.toInt()
          : null;
      if (data.isEmpty ||
          (totalPages != null
              ? page + 1 >= totalPages
              : data.length < 100)) {
        break;
      }
      page++;
    }
    return List<Product>.unmodifiable(results);
  }

  @override
  Future<void> setSaved(String productId, bool saved) async {
    final id = int.tryParse(productId);
    if (id == null) throw const FormatException('상품 ID는 숫자여야 합니다.');
    if (saved) {
      await _client.request('POST', '/wishlists', authenticated: true,
          body: {'productId': id});
    } else {
      await _client.request('DELETE', '/wishlists/$id', authenticated: true);
    }
  }
}
