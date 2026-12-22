import 'package:deux_lapins/features/journals/domain/models/journal.dart';
import 'package:deux_lapins/features/products/data/models/product_model.dart';

class JournalApiMapper {
  const JournalApiMapper._();

  static PublicJournal journalFromSummary(Map<String, dynamic> json) =>
      PublicJournal(
        id: (json['id'] as num).toInt().toString(),
        title: json['title'] as String? ?? '',
        category: json['category'] as String? ?? 'JOURNAL',
        body: '',
        publishAt: DateTime.tryParse(json['publishAt'] as String? ?? ''),
        relatedProductIds: const [],
        coverImageUrl: json['coverImageUrl'] as String?,
      );

  static PublicJournal journalFromDetail(Map<String, dynamic> json) {
    final images = (json['images'] as List<dynamic>? ?? const [])
        .map((row) => Map<String, dynamic>.from(row as Map))
        .toList()
      ..sort((a, b) =>
          ((a['sortOrder'] as num?)?.toInt() ?? 0).compareTo(
            (b['sortOrder'] as num?)?.toInt() ?? 0,
          ));

    String? coverImage;
    final additionalImages = <String>[];

    for (final image in images) {
      final url = image['imageUrl'] as String?;
      if (url == null || url.isEmpty) continue;

      if (image['imageType'] == 'cover') {
        coverImage ??= url;
      }
      if (image['imageType'] == 'additional') {
        additionalImages.add(url);
      }
    }

    final products = (json['products'] as List<dynamic>? ?? const [])
        .map((row) => ProductModel.fromApiSummaryJson(
      Map<String, dynamic>.from(row as Map),
    ).toEntity())
        .toList(growable: false);

    return PublicJournal(
      id: (json['id'] as num).toInt().toString(),
      title: json['title'] as String? ?? '',
      category: json['category'] as String? ?? 'JOURNAL',
      body: json['body'] as String? ?? '',
      publishAt: DateTime.tryParse(json['publishAt'] as String? ?? ''),
      relatedProductIds: products.map((item) => item.id).toList(growable: false),
      relatedProducts: products,
      coverImageUrl: coverImage,
      additionalImageUrls: additionalImages,
    );
  }

  static PublicJournal journalFromLegacyJson(Map<String, dynamic> json) =>
      PublicJournal(
        id: json['id'] as String,
        title: json['title'] as String,
        category: json['category'] as String? ?? 'JOURNAL',
        body: json['body'] as String? ?? '',
        publishAt: DateTime.parse(json['publish_at'] as String),
        coverImageBase64: json['cover_image_base64'] as String?,
        additionalImageBase64:
        (json['additional_image_base64'] as List<dynamic>? ?? const [])
            .cast<String>(),
        relatedProductIds:
        (json['related_product_ids'] as List<dynamic>? ?? const [])
            .cast<String>(),
      );
}
