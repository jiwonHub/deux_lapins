class StoreSettings {
  const StoreSettings({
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
}