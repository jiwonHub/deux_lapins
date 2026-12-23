import 'package:deux_lapins/core/network/rest_api_client.dart';
import 'package:deux_lapins/features/account/data/models/account_api_mapper.dart';
import 'package:deux_lapins/features/auth/domain/models/auth_user.dart';
import 'package:deux_lapins/features/account/domain/models/member_profile.dart';
import 'package:deux_lapins/features/orders/domain/models/order.dart';
import 'package:deux_lapins/features/account/domain/repositories/account_repository.dart';
import 'package:deux_lapins/features/orders/domain/repositories/order_repository.dart';

class AccountRepositoryImpl implements AccountRepository {
  AccountRepositoryImpl(this._client, this._orderRepository);

  final RestApiClient _client;
  final OrderRepository _orderRepository;

  @override
  Future<MemberProfile> getProfile(AuthUser user) async {
    final response = await _client.request('GET', '/users/me', authenticated: true);
    return AccountApiMapper.profileFromJson(
      Map<String, dynamic>.from(response['data'] as Map),
    );
  }

  @override
  Future<MemberProfile> updateProfile(MemberProfile profile) async {
    final response = await _client.request(
      'PATCH', '/users/me',
      body: AccountApiMapper.profileToJson(profile),
      authenticated: true,
    );
    return AccountApiMapper.profileFromJson(
      Map<String, dynamic>.from(response['data'] as Map),
    );
  }

  @override
  Future<List<DeliveryAddress>> getAddresses(String userId) async {
    final response = await _client.request(
      'GET', '/users/me/addresses', authenticated: true,
    );
    final rows = response['data'] as List<dynamic>;
    return rows.map((row) => AccountApiMapper.addressFromJson(
      Map<String, dynamic>.from(row as Map), userId,
    )).toList(growable: false);
  }

  @override
  Future<DeliveryAddress> saveAddress(DeliveryAddress address) async {
    const base = '/users/me/addresses';
    final response = await _client.request(
      address.id.isEmpty ? 'POST' : 'PUT',
      address.id.isEmpty ? base : '$base/${Uri.encodeComponent(address.id)}',
      body: AccountApiMapper.addressToJson(address),
      authenticated: true,
    );
    return AccountApiMapper.addressFromJson(
      Map<String, dynamic>.from(response['data'] as Map), address.userId,
    );
  }

  @override
  Future<void> deleteAddress(String userId, String addressId) async {
    await _client.request(
      'DELETE', '/users/me/addresses/${Uri.encodeComponent(addressId)}',
      authenticated: true,
    );
  }

  @override
  Future<void> setDefaultAddress(String userId, String addressId) async {
    final addresses = await getAddresses(userId);
    final index = addresses.indexWhere((row) => row.id == addressId);
    if (index < 0) throw StateError('배송지를 찾을 수 없습니다.');
    final address = addresses[index];
    await _client.request(
      'PUT', '/users/me/addresses/${Uri.encodeComponent(addressId)}',
      body: {...AccountApiMapper.addressToJson(address), 'isDefault': true},
      authenticated: true,
    );
  }

  @override
  Future<List<Order>> getOrders(String userId) {
    return _orderRepository.getOrders(userId);
  }
}
