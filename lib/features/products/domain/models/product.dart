class Product {
  const Product({
    required this.id,
    required this.brand,
    required this.name,
    required this.category,
    required this.price,
    required this.imageUrl,
    required this.hoverImageUrl,
    required this.description,
    required this.colors,
    required this.sizes,
    this.isNew = false,
    this.isBest = false,
    this.isPremium = false,
    this.originalPrice,
    this.productCode = '',
    this.line = 'classic',
    this.saleStatus = 'selling',
    this.publishStatus = 'published',
    this.variants = const [],
    this.detailImageUrls = const [],
    this.material = '',
    this.fit = '',
    this.detail = '',
    this.care = '',
    this.sizeSpecs = const [],
  });
  final String id;
  final String brand;
  final String name;
  final String category;
  final int price;
  final int? originalPrice;
  final String imageUrl;
  final String hoverImageUrl;
  final String description;
  final List<String> colors;
  final List<String> sizes;
  final bool isNew;
  final bool isBest;
  final bool isPremium;
  final String productCode;
  final String line;
  final String saleStatus;
  final String publishStatus;
  final List<ProductVariant> variants;
  final List<String> detailImageUrls;
  final String material;
  final String fit;
  final String detail;
  final String care;
  final List<ProductSizeSpec> sizeSpecs;

  bool get isVisible =>
      publishStatus == 'published' && saleStatus != 'hidden';

  bool get isSoldOut =>
      saleStatus != 'selling' ||
          !variants.any((variant) => !variant.isSoldOut);

  int priceForVariant(ProductVariant? variant) {
    return variant?.sellingPrice ?? price;
  }

  String? colorHexFor(String color) {
    for (final variant in variants) {
      final hex = variant.colorHex;

      if (variant.isActive &&
          variant.color.trim().toUpperCase() ==
              color.trim().toUpperCase() &&
          hex != null &&
          RegExp(r'^#[0-9A-Fa-f]{6}$').hasMatch(hex)) {
        return hex;
      }
    }

    return null;
  }

  ProductVariant? variantFor(String? color, String? size) {
    if (color == null || size == null) return null;
    for (final variant in variants) {
      if (variant.color.trim().toUpperCase() == color.trim().toUpperCase() &&
          variant.size.trim().toUpperCase() == size.trim().toUpperCase() &&
          variant.isActive) {
        return variant;
      }
    }
    return null;
  }
}

class ProductSizeSpec {
  const ProductSizeSpec({
    required this.sizeName,
    required this.specName,
    required this.valueCm,
    required this.sortOrder,
  });

  final String sizeName;
  final String specName;
  final double? valueCm;
  final int sortOrder;
}

class ProductVariant {
  const ProductVariant({
    required this.id,
    required this.color,
    this.colorHex,
    required this.size,
    required this.stockQuantity,
    this.lowStockThreshold = 3,
    this.isActive = true,
    this.soldOut,
    this.sellingPrice,
  });

  final String id;
  final String color;
  final String? colorHex;
  final String size;
  final int stockQuantity;
  final int lowStockThreshold;
  final bool isActive;
  final bool? soldOut;
  final int? sellingPrice;

  bool get isSoldOut =>
      !isActive || (soldOut ?? (stockQuantity <= 0));
  bool get isLowStock =>
      isActive && stockQuantity > 0 && stockQuantity <= lowStockThreshold;
}
