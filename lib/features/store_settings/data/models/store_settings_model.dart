import 'package:deux_lapins/features/store_settings/domain/models/store_settings.dart';

class StoreSettingsModel {
  const StoreSettingsModel({
    required this.shippingFee,
    required this.freeShippingThreshold,
    required this.jejuExtraFee,
    required this.islandExtraFee,
    this.carrier,
    this.originAddress,
    this.returnAddress,
    this.csPhone,
    this.csEmail,
    this.csHours,
    this.defaultGuide,
  });

  final int shippingFee;
  final int? freeShippingThreshold;
  final int jejuExtraFee;
  final int islandExtraFee;
  final String? carrier;
  final String? originAddress;
  final String? returnAddress;
  final String? csPhone;
  final String? csEmail;
  final String? csHours;
  final String? defaultGuide;

  factory StoreSettingsModel.fromJson(Map<String, dynamic> json) =>
      StoreSettingsModel(
        shippingFee: (json['shippingFee'] as num).toInt(),
        freeShippingThreshold:
        (json['freeShippingThreshold'] as num?)?.toInt(),
        jejuExtraFee: (json['jejuExtraFee'] as num).toInt(),
        islandExtraFee: (json['islandExtraFee'] as num).toInt(),
        carrier: json['carrier'] as String?,
        originAddress: json['originAddress'] as String?,
        returnAddress: json['returnAddress'] as String?,
        csPhone: json['csPhone'] as String?,
        csEmail: json['csEmail'] as String?,
        csHours: json['csHours'] as String?,
        defaultGuide: json['defaultGuide'] as String?,
      );

  StoreSettings toEntity() => StoreSettings(
    shippingFee: shippingFee,
    freeShippingThreshold: freeShippingThreshold,
    jejuExtraFee: jejuExtraFee,
    islandExtraFee: islandExtraFee,
    carrier: carrier,
    originAddress: originAddress,
    returnAddress: returnAddress,
    csPhone: csPhone,
    csEmail: csEmail,
    csHours: csHours,
    defaultGuide: defaultGuide,
  );
}