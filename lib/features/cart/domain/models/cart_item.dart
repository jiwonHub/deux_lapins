import 'package:deux_lapins/features/products/domain/models/product.dart';

class CartItem {
  const CartItem({
    required this.product,
    required this.size,
    required this.color,
    required this.quantity,
    required this.productVariantId,
    this.productName,
    this.imageUrl,
    this.serverUnitPrice,
    this.serverLineAmount,
    this.soldOut = false,
    this.discontinued = false,
  });

  final Product product;
  final String productVariantId;
  final String size;
  final String color;
  final int quantity;
  final String? productName;
  final String? imageUrl;
  final int? serverUnitPrice;
  final int? serverLineAmount;
  final bool soldOut;
  final bool discontinued;

  String get displayName =>
      productName?.isNotEmpty == true ? productName! : product.name;

  String get displayImageUrl =>
      imageUrl?.isNotEmpty == true ? imageUrl! : product.imageUrl;

  int get unitPrice => serverUnitPrice ??
      product.priceForVariant(
        product.variants
            .where((variant) => variant.id == productVariantId)
            .firstOrNull,
      );

  int get total => serverLineAmount ?? unitPrice * quantity;

  bool get isUnavailable => soldOut || discontinued;

  CartItem copyWith({int? quantity}) {
    return CartItem(
      product: product,
      size: size,
      color: color,
      productVariantId: productVariantId,
      quantity: quantity ?? this.quantity,
      productName: productName,
      imageUrl: imageUrl,
      serverUnitPrice: serverUnitPrice,
      serverLineAmount:
      quantity == null ? serverLineAmount : unitPrice * quantity,
      soldOut: soldOut,
      discontinued: discontinued,
    );
  }
}
