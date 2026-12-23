import 'package:deux_lapins/features/account/domain/models/member_profile.dart';

class AccountApiMapper {
  const AccountApiMapper._();

  static MemberProfile profileFromJson(Map<String, dynamic> json) => MemberProfile(
    id: '${json['id']}',
    name: (json['name'] ?? json['nickname'] ?? '').toString(),
    email: (json['email'] ?? '').toString(),
    phone: (json['phone'] ?? '').toString(),
  );

  static Map<String, dynamic> profileToJson(MemberProfile profile) => {
    'name': profile.name,
    'phone': profile.phone.trim().isEmpty
        ? null
        : profile.phone.replaceAll(RegExp(r'[^0-9]'), ''),
  };

  static DeliveryAddress addressFromJson(
      Map<String, dynamic> json, String userId,
      ) => DeliveryAddress(
    id: '${json['id']}',
    userId: userId,
    recipientName: json['recipientName'] as String,
    phone: json['phone'] as String,
    postcode: json['postcode'] as String,
    address: json['address'] as String,
    detailAddress: json['detailAddress'] as String? ?? '',
    isDefault: json['isDefault'] == true,
  );

  static Map<String, dynamic> addressToJson(DeliveryAddress address) => {
    'recipientName': address.recipientName,
    'phone': address.phone.replaceAll(RegExp(r'[^0-9]'), ''),
    'postcode': address.postcode,
    'address': address.address,
    'detailAddress': address.detailAddress,
    'isDefault': address.isDefault,
  };
}
