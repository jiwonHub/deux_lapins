import 'package:deux_lapins/features/products/domain/models/product.dart';

class ProductModel {
  const ProductModel({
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

  factory ProductModel.fromApiSummaryJson(Map<String, dynamic> json) {
    final mainImage = (json['mainImageUrl'] as String?) ?? '';
    final hoverImage = (json['hoverImageUrl'] as String?) ?? '';
    return ProductModel(
      id: (json['id'] as num).toInt().toString(),
      brand: (json['brandName'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      category: (json['categoryCode'] as String?) ?? '',
      price: (json['sellingPrice'] as num).toInt(),
      originalPrice: (json['price'] as num?)?.toInt(),
      imageUrl: mainImage,
      hoverImageUrl: hoverImage.isEmpty ? mainImage : hoverImage,
      description: '',
      colors: const [],
      sizes: const [],
      isNew: (json['isNew'] ?? json['new']) == true,
      isBest: (json['isBest'] ?? json['best']) == true,
      isPremium: (json['isPremium'] ?? json['premium']) == true,
      line: json['line'] as String? ?? '',
      saleStatus: (json['saleStatus'] as String?) ?? 'selling',
      publishStatus: 'published',
    );
  }

  factory ProductModel.fromApiDetailJson(
      Map<String, dynamic> json,
      ) {
    final images = (json['images'] as List<dynamic>? ?? const [])
        .map((row) => Map<String, dynamic>.from(row as Map))
        .toList()
      ..sort((a, b) =>
          ((a['sortOrder'] as num?)?.toInt() ?? 0)
              .compareTo(
            ((b['sortOrder'] as num?)?.toInt() ?? 0),
          ));

    String imageFor(String type) {
      for (final image in images) {
        if (image['imageType'] == type) {
          return image['imageUrl'] as String? ?? '';
        }
      }
      return '';
    }

    final mainImage = imageFor('main');
    final hoverImage = imageFor('hover');

    final variants = (json['variants'] as List<dynamic>? ?? const [])
        .map((row) {
      final item = Map<String, dynamic>.from(row as Map);
      return ProductVariant(
        id: (item['id'] as num).toInt().toString(),
        color: item['colorName'] as String,
        colorHex: item['colorHex'] as String?,
        size: item['sizeName'] as String,
        stockQuantity: -1,
        soldOut: item['soldOut'] as bool,
        sellingPrice:
        (item['sellingPrice'] as num?)?.toInt() ??
            ((json['sellingPrice'] as num).toInt() +
                ((item['additionalPrice'] as num?)?.toInt() ?? 0)),
      );
    })
        .toList(growable: false);

    final sizeSpecs = (json['sizeSpecs'] as List<dynamic>? ?? const [])
        .map((row) {
      final item = Map<String, dynamic>.from(row as Map);

      return ProductSizeSpec(
        sizeName: item['sizeName'] as String? ?? '',
        specName: item['specName'] as String? ?? '',
        valueCm: (item['valueCm'] as num?)?.toDouble(),
        sortOrder: (item['sortOrder'] as num?)?.toInt() ?? 0,
      );
    }).toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

    return ProductModel(
      id: (json['id'] as num).toInt().toString(),
      productCode: json['productCode'] as String? ?? '',
      brand: json['brandName'] as String? ?? '',
      name: json['name'] as String? ?? '',
      category: json['categoryCode'] as String? ?? '',
      price: (json['sellingPrice'] as num).toInt(),
      originalPrice: (json['price'] as num?)?.toInt(),
      imageUrl: mainImage,
      hoverImageUrl: hoverImage.isEmpty ? mainImage : hoverImage,
      description: json['description'] as String? ?? '',
      material: json['material'] as String? ?? '',
      fit: json['fit'] as String? ?? '',
      detail: json['detail'] as String? ?? '',
      care: json['care'] as String? ?? '',
      sizeSpecs: sizeSpecs,
      colors: variants
          .map((item) => item.color)
          .toSet()
          .toList(growable: false),
      sizes: variants
          .map((item) => item.size)
          .toSet()
          .toList(growable: false),
      isNew: (json['isNew'] ?? json['new']) == true,
      isBest: (json['isBest'] ?? json['best']) == true,
      isPremium: (json['isPremium'] ?? json['premium']) == true,
      line: json['line'] as String? ?? '',
      saleStatus: json['saleStatus'] as String? ?? 'selling',
      publishStatus: 'published',
      variants: variants,
      detailImageUrls: images
          .where((image) => image['imageType'] == 'detail')
          .map((image) => image['imageUrl'] as String)
          .toList(growable: false),
    );
  }

  static ProductVariant _variantFromJson(Map<String, dynamic> json) => ProductVariant(
    id: json['id'] as String,
    color: json['color_name'] as String,
    colorHex: json['color_hex'] as String?,
    size: json['size_name'] as String,
    stockQuantity: json['stock_quantity'] as int,
    lowStockThreshold: (json['low_stock_threshold'] as int?) ?? 3,
    isActive: (json['is_active'] as bool?) ?? true,
  );

  static Map<String, dynamic> _variantToJson(ProductVariant variant) => {
    'id': variant.id,
    'color_name': variant.color,
    'color_hex': variant.colorHex,
    'size_name': variant.size,
    'stock_quantity': variant.stockQuantity,
    'low_stock_threshold': variant.lowStockThreshold,
    'is_active': variant.isActive,
  };

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    final images = (json['images'] as List<dynamic>? ?? const [])
        .cast<Map<String, dynamic>>();
    String imageUrl(String kind) {
      for (final image in images) {
        if (image['image_type'] == kind) {
          return image['image_url'] as String;
        }
      }
      return '';
    }

    final mainImage = imageUrl('main');
    final hoverImage = imageUrl('hover');
    return ProductModel(
      id: json['id'] as String,
      brand: json['brand'] as String,
      name: json['name'] as String,
      category: json['category'] as String,
      price: json['price'] as int,
      imageUrl: mainImage,
      hoverImageUrl: hoverImage.isEmpty ? mainImage : hoverImage,
      description: json['description'] as String,
      colors: (json['colors'] as List<dynamic>).cast<String>(),
      sizes: (json['sizes'] as List<dynamic>).cast<String>(),
      isNew: (json['is_new'] as bool?) ?? false,
      isBest: (json['is_best'] as bool?) ?? false,
      isPremium: (json['is_premium'] as bool?) ?? false,
      productCode: (json['product_code'] as String?) ?? '',
      line: (json['line'] as String?) ?? 'classic',
      saleStatus: (json['sale_status'] as String?) ?? 'selling',
      publishStatus: (json['publish_status'] as String?) ?? 'draft',
      variants: (json['variants'] as List<dynamic>? ?? const [])
          .map((row) => _variantFromJson(row as Map<String, dynamic>))
          .toList(growable: false),
      detailImageUrls: images
          .where((image) => image['image_type'] == 'detail')
          .map((image) => image['image_url'] as String)
          .toList(growable: false),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'product_code': productCode.isEmpty ? id.toUpperCase() : productCode,
    'brand': brand,
    'name': name,
    'category': category,
    'line': line,
    'price': price,
    'description': description,
    'colors': colors,
    'sizes': sizes,
    'sale_status': saleStatus,
    'publish_status': publishStatus,
    'is_new': isNew,
    'is_best': isBest,
    'is_premium': isPremium,
    'variants': variants.map((variant) => _variantToJson(variant)).toList(),
    'images': [
      {'image_type': 'main', 'image_url': imageUrl, 'sort_order': 0},
      {'image_type': 'hover', 'image_url': hoverImageUrl, 'sort_order': 0},
      for (var index = 0; index < detailImageUrls.length; index++)
        {
          'image_type': 'detail',
          'image_url': detailImageUrls[index],
          'sort_order': index,
        },
    ],
  };

  Product toEntity() => Product(
        id: id,
        brand: brand,
        name: name,
        category: category,
        price: price,
        originalPrice: originalPrice,
        imageUrl: imageUrl,
        hoverImageUrl: hoverImageUrl,
        description: description,
        colors: colors,
        sizes: sizes,
    isNew: isNew,
    isBest: isBest,
    isPremium: isPremium,
    productCode: productCode,
    line: line,
    saleStatus: saleStatus,
    publishStatus: publishStatus,
    variants: variants,
    detailImageUrls: detailImageUrls,
    material: material,
    fit: fit,
    detail: detail,
    care: care,
    sizeSpecs: sizeSpecs,
  );
}
