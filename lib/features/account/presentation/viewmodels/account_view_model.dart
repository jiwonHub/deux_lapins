import 'package:deux_lapins/app/di/providers.dart';
import 'package:deux_lapins/core/network/customer_error.dart';
import 'package:deux_lapins/features/account/domain/models/member_profile.dart';
import 'package:deux_lapins/features/orders/domain/models/order.dart';
import 'package:deux_lapins/features/auth/presentation/viewmodels/auth_view_model.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AccountState {
  const AccountState({
    this.orders = const [],
    this.addresses = const [],
    this.loading = true,
    this.saving = false,
    this.memberId,
    this.name = '',
    this.email = '',
    this.phone = '',
    this.errorMessage,
  });

  final List<Order> orders;
  final List<DeliveryAddress> addresses;
  final bool loading;
  final bool saving;
  final String? memberId;
  final String name;
  final String email;
  final String phone;
  final String? errorMessage;

  DeliveryAddress? get defaultAddress {
    for (final address in addresses) {
      if (address.isDefault) return address;
    }
    return null;
  }

  AccountState copyWith({
    List<Order>? orders,
    List<DeliveryAddress>? addresses,
    bool? loading,
    bool? saving,
    String? memberId,
    String? name,
    String? email,
    String? phone,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AccountState(
      orders: orders ?? this.orders,
      addresses: addresses ?? this.addresses,
      loading: loading ?? this.loading,
      saving: saving ?? this.saving,
      memberId: memberId ?? this.memberId,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}

class AccountViewModel extends Notifier<AccountState> {
  int _requestVersion = 0;

  @override
  AccountState build() {
    _requestVersion++;

    final user = ref.watch(authViewModelProvider.select((value) => value.user));
    if (user != null) {
      Future<void>.microtask(_load);
    }
    return AccountState(loading: user != null);
  }

  Future<void> _load() async {
    final user = ref.read(authViewModelProvider).user;
    if (user == null) return;

    final requestVersion = ++_requestVersion;

    bool isCurrent() {
      return requestVersion == _requestVersion &&
          ref.read(authViewModelProvider).user?.id == user.id;
    }

    try {
      final repository = ref.read(accountRepositoryProvider);
      final profile = await repository.getProfile(user);

      if (kDebugMode) {
        debugPrint('========== [PROFILE API RESULT] ==========');
        debugPrint('kakaoUserId: ${user.id}');
        debugPrint('kakaoEmail: ${user.email}');
        debugPrint('memberId: ${profile.id}');
        debugPrint('name: ${profile.name}');
        debugPrint('email: ${profile.email}');
        debugPrint('phone: ${profile.phone}');
        debugPrint('==========================================');
      }

      final addresses = await repository.getAddresses(profile.id);
      final orders = await repository.getOrders(user.id);
      if (!isCurrent()) return;
      state = state.copyWith(
        orders: orders,
        addresses: addresses,
        memberId: profile.id,
        name: profile.name,
        email: profile.email,
        phone: profile.phone,
        loading: false,
        clearError: true,
      );
    } catch (error, stackTrace) {
      if (kDebugMode) {
        debugPrint('[PROFILE API ERROR] $error');
        debugPrintStack(stackTrace: stackTrace);
      }

      if (!isCurrent()) return;
      state = state.copyWith(
        loading: false,
        errorMessage: CustomerError.report(
          error,
          fallback: '회원정보를 불러오지 못했습니다. 다시 시도해주세요.',
        ),
      );
    }
  }

  Future<void> refresh() async {
    if (state.saving) return;
    state = state.copyWith(loading: true, clearError: true);
    await _load();
  }

  Future<void> _mutate(
      Future<void> Function(String memberId, bool Function() isCurrent) action,
      ) async {
    if (state.loading || state.saving || state.memberId == null) {
      throw StateError('회원정보를 불러오는 중이거나 요청이 진행 중입니다.');
    }

    final userId = ref.read(authViewModelProvider).user?.id;
    final memberId = state.memberId!;
    final requestVersion = ++_requestVersion;

    if (userId == null) {
      throw StateError('로그인 정보가 없습니다.');
    }

    bool isCurrent() {
      return requestVersion == _requestVersion &&
          ref.read(authViewModelProvider).user?.id == userId &&
          state.memberId == memberId;
    }

    state = state.copyWith(saving: true, clearError: true);

    try {
      await action(memberId, isCurrent);

      if (!isCurrent()) {
        return;
      }

      state = state.copyWith(saving: false);
    } catch (error) {
      if (!isCurrent()) {
        return;
      }

      state = state.copyWith(
        saving: false,
        errorMessage: CustomerError.report(
          error,
          fallback: '회원정보를 변경하지 못했습니다. 다시 시도해주세요.',
        ),
      );
      rethrow;
    }
  }

  Future<void> updateProfile(String name, String email, String phone) =>
      _mutate((memberId, isCurrent) async {
        final profile = await ref.read(accountRepositoryProvider).updateProfile(
          MemberProfile(
            id: memberId,
            name: name.trim(),
            email: email.trim(),
            phone: phone.trim(),
          ),
        );

        if (!isCurrent()) return;

        state = state.copyWith(
          name: profile.name,
          email: profile.email,
          phone: profile.phone,
        );
      });

  Future<void> saveAddress(DeliveryAddress address) =>
      _mutate((memberId, isCurrent) async {
        if (address.userId != memberId) {
          throw StateError('현재 회원의 배송지만 저장할 수 있습니다.');
        }

        if (!isCurrent()) return;

        final repository = ref.read(accountRepositoryProvider);

        await repository.saveAddress(address);

        if (!isCurrent()) return;

        final addresses = await repository.getAddresses(memberId);

        if (!isCurrent()) return;

        state = state.copyWith(addresses: addresses);
      });

  Future<void> deleteAddress(String addressId) =>
      _mutate((memberId, isCurrent) async {
        final repository = ref.read(accountRepositoryProvider);

        await repository.deleteAddress(memberId, addressId);

        if (!isCurrent()) return;

        final addresses = await repository.getAddresses(memberId);

        if (!isCurrent()) return;

        state = state.copyWith(addresses: addresses);
      });

  Future<void> setDefaultAddress(String addressId) =>
      _mutate((memberId, isCurrent) async {
        final repository = ref.read(accountRepositoryProvider);

        await repository.setDefaultAddress(memberId, addressId);

        if (!isCurrent()) return;

        final addresses = await repository.getAddresses(memberId);

        if (!isCurrent()) return;

        state = state.copyWith(addresses: addresses);
      });
}

final accountViewModelProvider =
    NotifierProvider<AccountViewModel, AccountState>(AccountViewModel.new);
