import 'package:deux_lapins/features/home/domain/models/home_content.dart';
import 'package:deux_lapins/features/products/data/models/product_model.dart';

class HomeApiMapper {
  const HomeApiMapper._();

  static PublicHomeContent homeFromSections(List<dynamic> rows) {
    final sections = <String, Map<String, dynamic>>{};
    final parsedSections = <PublicHomeSection>[];

    for (final row in rows) {
      final section = Map<String, dynamic>.from(row as Map);
      final key = section['contentKey'] as String;

      sections[key] = section;

      final products = (section['products'] as List<dynamic>? ?? const [])
          .map((item) => ProductModel.fromApiSummaryJson(
        Map<String, dynamic>.from(item as Map),
      ).toEntity())
          .toList(growable: false);

      parsedSections.add(
        PublicHomeSection(
          contentKey: key,
          mainText: section['mainText'] as String? ?? '',
          subText: section['subText'] as String? ?? '',
          buttonText: section['buttonText'] as String? ?? '',
          buttonRoute: section['buttonRoute'] as String? ?? '',
          mediaUrl: section['mediaUrl'] as String?,
          mediaType: section['mediaType'] as String?,
          products: products,
        ),
      );
    }

    final banner = sections['main_banner'];
    final classic = sections['classic'];
    final work = sections['work'];
    final arrivals = sections['new_arrivals'];
    final arrivalProducts =
        arrivals?['products'] as List<dynamic>? ?? const [];

    return PublicHomeContent(
      sections: parsedSections,
      hero: PublicHeroContent(
        mainText: banner?['mainText'] as String? ?? '',
        subText: banner?['subText'] as String? ?? '',
        buttonText: banner?['buttonText'] as String? ?? '',
        buttonRoute: banner?['buttonRoute'] as String? ?? '/new',
        visible: banner != null,
        isVideo: banner?['mediaType'] == 'video',
        mediaUrl: banner?['mediaUrl'] as String?,
      ),
      classicVisible: classic != null,
      workVisible: work != null,
      classicImageUrl: classic?['mediaUrl'] as String?,
      workImageUrl: work?['mediaUrl'] as String?,
      newArrivalProductIds: arrivalProducts
          .map((row) => (row as Map)['id'].toString())
          .toList(growable: false),
    );
  }

  static PublicHeroContent heroFromLegacyJson(Map<String, dynamic> json) =>
      PublicHeroContent(
        mainText: json['main_text'] as String? ?? '',
        subText: json['sub_text'] as String? ?? '',
        buttonText: json['button_text'] as String? ?? '',
        buttonRoute: json['button_route'] as String? ?? '/new',
        visible: json['is_visible'] == true,
        isVideo: json['is_video'] == true,
        mediaBase64: json['media_base64'] as String?,
        mediaName: json['media_name'] as String? ?? '',
      );

  static PublicHomeContent homeFromLegacyJson(Map<String, dynamic> json) =>
      PublicHomeContent(
        hero: heroFromLegacyJson(
          Map<String, dynamic>.from(json['hero'] as Map),
        ),
        classicVisible: json['classic_visible'] == true,
        workVisible: json['work_visible'] == true,
        newArrivalProductIds:
        (json['new_arrival_product_ids'] as List<dynamic>? ?? const [])
            .map((id) => id.toString())
            .toList(growable: false),
        classicImageBase64: json['classic_image_base64'] as String?,
        workImageBase64: json['work_image_base64'] as String?,
      );
}
