import 'package:deux_lapins/shared/utils/editorial_image_data_url.dart';
import 'package:deux_lapins/features/products/domain/models/product.dart';

class PublicJournal {
  const PublicJournal({
    required this.id,
    required this.title,
    required this.category,
    required this.body,
    required this.publishAt,
    required this.relatedProductIds,
    this.relatedProducts = const [],
    this.coverImageBase64,
    this.additionalImageBase64 = const [],
    this.coverImageUrl,
    this.additionalImageUrls = const [],
  });

  final String id;
  final String title;
  final String category;
  final String body;
  final DateTime? publishAt;
  final String? coverImageBase64;
  final List<String> additionalImageBase64;
  final String? coverImageUrl;
  final List<String> additionalImageUrls;
  final List<String> relatedProductIds;
  final List<Product> relatedProducts;

  String? get coverImageDataUrl =>
      coverImageUrl?.isNotEmpty == true
          ? coverImageUrl
          : editorialImageDataUrl(coverImageBase64);

  String get preview => body.isEmpty
      ? category
      : (body.length <= 110 ? body : '${body.substring(0, 110)}…');
}
