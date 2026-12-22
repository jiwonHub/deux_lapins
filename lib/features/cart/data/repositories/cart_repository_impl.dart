import 'package:deux_lapins/core/network/rest_api_client.dart';
import 'package:deux_lapins/features/cart/domain/models/cart_shipping_rates.dart';
import 'package:deux_lapins/features/cart/domain/models/cart_item.dart';
import 'package:deux_lapins/features/cart/domain/models/guest_cart_line.dart';
import 'package:deux_lapins/features/cart/domain/repositories/cart_repository.dart';
import 'package:deux_lapins/features/products/domain/repositories/catalog_repository.dart';
import 'package:deux_lapins/features/products/domain/models/product.dart';
import 'package:deux_lapins/features/products/domain/models/selected_product_option.dart';
import 'package:deux_lapins/features/store_settings/domain/repositories/store_settings_repository.dart';

class CartRepositoryImpl implements CartRepository {
  CartRepositoryImpl(this._client, this._catalog, this._settings);

  final RestApiClient _client;
  final CatalogRepository _catalog;
  final StoreSettingsRepository _settings;

  @override
  Future<void> mergeGuestItems(List<GuestCartLine> lines) async {
    if (lines.isEmpty) return;

    await _client.request(
      'POST',
      '/cart/merge',
      authenticated: true,
      body: {
        'items': [
          for (final line in lines)
            {
              'variantId': int.parse(line.variantId),
              'quantity': line.quantity,
            },
        ],
      },
    );
  }

  Map<String, int> _cartItemIds = {};
  List<CartItem> _cachedItems = const [];

  Future<List<Map<String, dynamic>>> _rows() async {
    final response = await _client.request('GET', '/cart', authenticated: true);
    final data = response['data'];
    if (data is! Map || data['items'] is! List) {
      throw const FormatException('장바구니 응답의 items가 배열이 아닙니다.');
    }
    return (data['items'] as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  @override
  Future<CartShippingRates?> getShippingRates() async {
    final settings = await _settings.getSettings();
    return CartShippingRates(
      shippingFee: settings.shippingFee,
      freeShippingThreshold: settings.freeShippingThreshold ?? 2147483647,
    );
  }

  @override
  Future<List<CartItem>> getItems() async {
    final rows = await _rows();
    final products = <String, Product>{};
    final result = <CartItem>[];
    for (final row in rows) {
      final productId = row['productId'].toString();
      if (!products.containsKey(productId)) {
        final product = await _catalog.getProduct(productId);
        if (product == null) throw StateError('상품 $productId 조회 실패');
        products[productId] = product;
      }
      final product = products[productId]!;
      final variantId = row['variantId'].toString();
      final variant = product.variants
          .where((v) => v.id == variantId)
          .firstOrNull;
      result.add(
        CartItem(
          product: product,
          productVariantId: variantId,
          productName: row['productName'] as String?,
          imageUrl: row['imageUrl'] as String?,
          color: row['colorName']?.toString() ?? variant?.color ?? '',
          size: row['sizeName']?.toString() ?? variant?.size ?? '',
          quantity: (row['quantity'] as num).toInt(),
          serverUnitPrice: (row['unitPrice'] as num?)?.toInt(),
          serverLineAmount: (row['lineAmount'] as num?)?.toInt(),
          soldOut: row['soldOut'] == true,
          discontinued: row['discontinued'] == true,
        ),
      );
    }
    _cartItemIds = {
      for (final row in rows)
        row['variantId'].toString(): (row['id'] as num).toInt(),
    };
    _cachedItems = List.unmodifiable(result);
    return _cachedItems;
  }

  Future<void> _add(String variantId, int quantity) async {
    final id = int.tryParse(variantId);
    if (id == null) throw const FormatException('옵션 ID는 숫자여야 합니다.');
    await _client.request(
      'POST',
      '/cart',
      authenticated: true,
      body: {'variantId': id, 'quantity': quantity},
    );
  }

  @override
  Future<List<CartItem>> add(Product product, String size, String color) async {
    final variant = product.variantFor(color, size);
    if (variant == null) throw StateError('선택한 상품 옵션이 없습니다.');
    await _add(variant.id, 1);
    return getItems();
  }

  @override
  Future<List<CartItem>> addOptions(List<SelectedProductOption> options) async {
    if (options.isEmpty) throw StateError('옵션을 선택해주세요.');
    for (final option in options) {
      if (option.quantity < 1 || option.quantity > 999)
        throw StateError('수량은 1~999개여야 합니다.');
    }
    // 서버가 배치/트랜잭션 API를 제공하지 않으므로 각 옵션을 순차 등록한다.
    for (final option in options) {
      await _add(option.variantId, option.quantity);
    }
    return getItems();
  }

  Future<int> _cartItemId(String variantId) async {
    for (final row in await _rows()) {
      if (row['variantId'].toString() == variantId) {
        return (row['id'] as num).toInt();
      }
    }
    throw StateError('장바구니에서 해당 옵션을 찾을 수 없습니다.');
  }

  @override
  Future<List<CartItem>> updateQuantity(String productVariantId, int quantity) async {
    if (quantity <= 0) return remove(productVariantId);
    if (quantity > 999) throw StateError('수량은 999개 이하여야 합니다.');

    final id = _cartItemIds[productVariantId] ?? await _cartItemId(productVariantId);
    final response = await _client.request('PATCH', '/cart/$id',
        authenticated: true, body: {'quantity': quantity});

    final data = response['data'];
    final index = _cachedItems.indexWhere(
            (item) => item.productVariantId == productVariantId);

    if (data is! Map || index < 0) return getItems();

    final row = Map<String, dynamic>.from(data);
    if (row['variantId']?.toString() != productVariantId) return getItems();

    final old = _cachedItems[index];
    final confirmedQuantity = (row['quantity'] as num?)?.toInt() ?? quantity;
    final unitPrice = (row['unitPrice'] as num?)?.toInt() ?? old.unitPrice;

    final updatedItems = List<CartItem>.of(_cachedItems);
    updatedItems[index] = CartItem(
      product: old.product,
      productVariantId: old.productVariantId,
      productName: row['productName'] as String? ?? old.productName,
      imageUrl: row['imageUrl'] as String? ?? old.imageUrl,
      color: row['colorName'] as String? ?? old.color,
      size: row['sizeName'] as String? ?? old.size,
      quantity: confirmedQuantity,
      serverUnitPrice: unitPrice,
      serverLineAmount: (row['lineAmount'] as num?)?.toInt() ??
          unitPrice * confirmedQuantity,
      soldOut: row['soldOut'] as bool? ?? old.soldOut,
      discontinued: row['discontinued'] as bool? ?? old.discontinued,
    );

    _cachedItems = List.unmodifiable(updatedItems);
    return _cachedItems;
  }

  @override
  Future<List<CartItem>> remove(String productVariantId) async {
    final id = _cartItemIds[productVariantId] ?? await _cartItemId(productVariantId);
    await _client.request('DELETE', '/cart/$id', authenticated: true);

    final hadCachedItem = _cachedItems.any(
            (item) => item.productVariantId == productVariantId);

    _cartItemIds.remove(productVariantId);

    if (!hadCachedItem) return getItems();

    _cachedItems = List.unmodifiable(_cachedItems.where(
            (item) => item.productVariantId != productVariantId));

    return _cachedItems;
  }

  @override
  Future<List<CartItem>> clear() async {
    final rows = await _rows();
    for (final row in rows) {
      await _client.request(
        'DELETE',
        '/cart/${row['id']}',
        authenticated: true,
      );
    }
    return getItems();
  }
}
