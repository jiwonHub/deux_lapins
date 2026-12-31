import 'dart:convert';
import 'package:deux_lapins/core/network/customer_error.dart';
import 'dart:math';

import 'package:deux_lapins/app/di/providers.dart';
import 'package:deux_lapins/features/orders/domain/models/order.dart';
import 'package:deux_lapins/features/orders/domain/models/order_claim.dart';
import 'package:deux_lapins/features/products/domain/models/product.dart';
import 'package:deux_lapins/features/auth/presentation/viewmodels/auth_view_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class OrderClaimsState {
  const OrderClaimsState({
    this.orderId,
    this.claims = const [],
    this.loading = false,
    this.saving = false,
    this.errorMessage,
  });

  final String? orderId;
  final List<OrderClaim> claims;
  final bool loading;
  final bool saving;
  final String? errorMessage;
}

final orderClaimsViewModelProvider =
NotifierProvider<OrderClaimsViewModel, OrderClaimsState>(
  OrderClaimsViewModel.new,
);

class OrderClaimsViewModel extends Notifier<OrderClaimsState> {
  final Map<String, String> _retryIds = {};
  int _requestVersion = 0;

  @override
  OrderClaimsState build() {
    _requestVersion++;

    ref.onDispose(() {
      _requestVersion++;
    });

    ref.watch(authViewModelProvider.select((value) => value.user?.id));
    _retryIds.clear();
    return const OrderClaimsState();
  }

  Future<void> load(String orderId) async {
    final userId = ref.read(authViewModelProvider).user?.id;
    if (userId == null || state.saving) return;

    final requestVersion = ++_requestVersion;

    bool isCurrent() {
      return requestVersion == _requestVersion &&
          ref.read(authViewModelProvider).user?.id == userId &&
          state.orderId == orderId;
    }

    state = OrderClaimsState(
      orderId: orderId,
      claims: state.orderId == orderId ? state.claims : const [],
      loading: true,
    );

    try {
      final claims = await ref.read(orderRepositoryProvider).getClaims(
        userId,
        orderId,
      );

      if (!isCurrent()) return;

      state = OrderClaimsState(
        orderId: orderId,
        claims: claims.where((claim) => claim.orderId == orderId).toList(),
      );
    } catch (error) {
      if (!isCurrent()) return;

      state = OrderClaimsState(
        orderId: orderId,
        claims: state.claims,
        errorMessage: CustomerError.report(
          error,
          fallback: '취소·교환·반품 내역을 불러오지 못했습니다. 다시 시도해주세요.',
        ),
      );
    }
  }

  String createRequestId() {
    final random = Random.secure();

    final value = List.generate(
      16,
          (_) => random.nextInt(256)
          .toRadixString(16)
          .padLeft(2, '0'),
    ).join();

    return 'claim-$value';
  }

  Future<List<ProductVariant>> getExchangeOptions(OrderItem item) async {
    if (item.productId.isEmpty) return const [];

    try {
      final product = await ref
          .read(catalogRepositoryProvider)
          .getProduct(item.productId);

      return product?.variants.where((variant) =>
      variant.isActive &&
          !variant.isSoldOut &&
          variant.id != item.variantId,
      ).toList(growable: false) ?? const [];
    } catch (_) {
      return const [];
    }
  }

  Future<OrderClaim> submit(
      OrderClaimRequest request, {
        required String screenRequestId,
      }) async {
    if (state.saving || state.loading) {
      throw StateError('다른 신청 또는 조회가 진행 중입니다.');
    }

    final userId = ref.read(authViewModelProvider).user?.id;
    if (userId == null) throw StateError('로그인이 필요합니다.');

    final requestVersion = ++_requestVersion;

    bool isCurrent() {
      return requestVersion == _requestVersion &&
          ref.read(authViewModelProvider).user?.id == userId &&
          state.orderId == request.orderId;
    }

    final signature = jsonEncode([
      userId,
      request.orderId,
      request.orderItemId,
      request.type.name,
      request.quantity,
      request.reason.trim(),
      request.exchangeVariantId,
    ]);

    final requestId = _retryIds.putIfAbsent(
      signature,
          () => screenRequestId,
    );

    state = OrderClaimsState(
      orderId: request.orderId,
      claims: state.orderId == request.orderId ? state.claims : const [],
      saving: true,
    );

    try {
      final claim = await ref.read(orderRepositoryProvider).submitClaim(
        userId,
        requestId,
        request,
      );

      if (!isCurrent()) return claim;

      if (_retryIds[signature] == requestId) {
        _retryIds.remove(signature);
      }

      state = OrderClaimsState(
        orderId: request.orderId,
        claims: [
          ...state.claims.where(
                (existing) =>
            existing.id != claim.id ||
                existing.orderItemId != claim.orderItemId,
          ),
          claim,
        ],
      );

      await load(request.orderId);

      return claim;
    } catch (error) {
      if (!isCurrent()) {
        rethrow;
      }

      state = OrderClaimsState(
        orderId: request.orderId,
        claims: state.claims,
        errorMessage: CustomerError.report(
          error,
          fallback: '신청을 접수하지 못했습니다. 다시 시도해주세요.',
        ),
      );

      rethrow;
    }
  }
}