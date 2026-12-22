class MemberProfile {
  const MemberProfile({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
  });

  final String id;
  final String name;
  final String email;
  final String phone;
}

class DeliveryAddress {
  const DeliveryAddress({
    required this.id,
    required this.userId,
    required this.recipientName,
    required this.phone,
    required this.postcode,
    required this.address,
    required this.detailAddress,
    required this.isDefault,
  });

  final String id;
  final String userId;
  final String recipientName;
  final String phone;
  final String postcode;
  final String address;
  final String detailAddress;
  final bool isDefault;
}