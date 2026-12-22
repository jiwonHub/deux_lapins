import 'package:deux_lapins/shared/utils/editorial_image_data_url.dart';
import 'package:deux_lapins/features/products/domain/models/product.dart';

class PublicHomeSection {
  const PublicHomeSection({
    required this.contentKey,
    required this.mainText,
    required this.subText,
    required this.buttonText,
    required this.buttonRoute,
    required this.mediaUrl,
    required this.mediaType,
    required this.products,
  });

  final String contentKey;
  final String mainText;
  final String subText;
  final String buttonText;
  final String buttonRoute;
  final String? mediaUrl;
  final String? mediaType;
  final List<Product> products;
}

class PublicHeroContent {
  const PublicHeroContent({
    required this.mainText,
    required this.subText,
    required this.buttonText,
    required this.buttonRoute,
    required this.visible,
    required this.isVideo,
    this.mediaBase64,
    this.mediaName = '',
    this.mediaUrl,
  });

  final String mainText;
  final String subText;
  final String buttonText;
  final String buttonRoute;
  final bool visible;
  final bool isVideo;
  final String? mediaBase64;
  final String mediaName;
  final String? mediaUrl;

  String? get imageDataUrl =>
      isVideo ? null
          : (mediaUrl?.isNotEmpty == true
          ? mediaUrl
          : editorialImageDataUrl(mediaBase64));

  String? get videoDataUrl {
    if (isVideo && mediaUrl?.isNotEmpty == true) {
      return mediaUrl;
    }
    if (!isVideo || mediaBase64 == null || mediaBase64!.isEmpty) return null;
    final name = mediaName.toLowerCase();
    final mime = name.endsWith('.mp4') ? 'video/mp4'
        : name.endsWith('.webm') ? 'video/webm'
        : name.endsWith('.mov') ? 'video/quicktime' : null;
    return mime == null ? null : 'data:$mime;base64,$mediaBase64';
  }
}

class PublicHomeContent {
  const PublicHomeContent({
    required this.hero,
    required this.classicVisible,
    required this.workVisible,
    required this.newArrivalProductIds,
    this.classicImageBase64,
    this.workImageBase64,
    this.classicImageUrl,
    this.workImageUrl,
    this.sections = const [],
  });

  final List<PublicHomeSection> sections;

  PublicHomeSection? sectionFor(String key) {
    for (final section in sections) {
      if (section.contentKey == key) return section;
    }
    return null;
  }

  final PublicHeroContent hero;
  final bool classicVisible;
  final bool workVisible;
  final List<String> newArrivalProductIds;
  final String? classicImageBase64;
  final String? workImageBase64;
  final String? classicImageUrl;
  final String? workImageUrl;

  String? get classicImageDataUrl =>
      classicImageUrl?.isNotEmpty == true
          ? classicImageUrl
          : editorialImageDataUrl(classicImageBase64);

  String? get workImageDataUrl =>
      workImageUrl?.isNotEmpty == true
          ? workImageUrl
          : editorialImageDataUrl(workImageBase64);
}
