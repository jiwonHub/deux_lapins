import 'package:deux_lapins/features/account/domain/models/member_profile.dart';
import 'package:deux_lapins/features/account/domain/models/notification_preferences.dart';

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
    'default': address.isDefault,
  };

  static NotificationPreferences preferencesFromJson(Map<String, dynamic> json) =>
      NotificationPreferences(
        orderUpdates: json['order_updates'] == true,
        newArrivals: json['new_arrivals'] == true,
        promotions: json['promotions'] == true,
      );

  static Map<String, dynamic> preferencesToJson(NotificationPreferences preferences) => {
    'order_updates': preferences.orderUpdates,
    'new_arrivals': preferences.newArrivals,
    'promotions': preferences.promotions,
  };
}
