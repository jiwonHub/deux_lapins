import 'package:deux_lapins/core/network/rest_api_client.dart';
import 'package:deux_lapins/features/products/data/models/product_model.dart';
import 'package:deux_lapins/features/products/domain/models/product.dart';
import 'package:deux_lapins/features/products/domain/models/product_category.dart';
import 'package:deux_lapins/features/products/domain/repositories/catalog_repository.dart';

class CatalogRepositoryImpl implements CatalogRepository {
  const CatalogRepositoryImpl(this._client);

  final RestApiClient _client;

  @override
  Future<List<Product>> getProducts({
    String sort = 'newest',
    String? categoryCode,
  }) async {
    final products = <Product>[];
    var page = 0;
    while (true) {
      final response = await _client.get(
        '/products',
        queryParameters: {
          'page': '$page',
          'size': '100',
          'sort': sort,
          if (categoryCode != null && categoryCode != 'ALL')
            'categoryCode': categoryCode,
        },
      );
      final data = response['data'];
      if (data is! List) {
        throw const FormatException('상품 목록의 data가 배열이 아닙니다.');
      }
      for (final row in data) {
        products.add(
          ProductModel.fromApiSummaryJson(row as Map<String, dynamic>)
              .toEntity(),
        );
      }

      final meta = response['meta'];
      final totalPages = meta is Map<String, dynamic>
          ? meta['totalPages'] as num?
          : null;
      if (data.isEmpty ||
          (totalPages != null
              ? page + 1 >= totalPages.toInt()
              : data.length < 100)) {
        break;
      }
      page++;
    }
    return products;
  }

  @override
  Future<Product?> getProduct(String productId) async {
    final response = await _client.get(
      '/products/${Uri.encodeComponent(productId)}',
    );

    final data = response['data'];
    if (data == null) return null;

    return ProductModel.fromApiDetailJson(
      Map<String, dynamic>.from(data as Map),
    ).toEntity();
  }

  @override
  Future<List<ProductCategory>> getCategories() async {
    final response = await _client.get('/categories');
    final data = response['data'];

    if (data is! List) {
      throw const ApiRequestException(
        '상품 분류 정보를 불러오지 못했습니다. 다시 시도해주세요.',
      );
    }

    return data.map((row) {
      final category = Map<String, dynamic>.from(row as Map);
      return ProductCategory(
        id: (category['id'] as num).toInt(),
        code: category['code'] as String,
        name: category['name'] as String,
      );
    }).toList(growable: false);
  }
}