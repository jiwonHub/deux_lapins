import 'package:deux_lapins/app/di/providers.dart';
import 'package:deux_lapins/features/orders/domain/models/order_claim.dart';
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
  int _requestCounter = 0;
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
        errorMessage: '$error',
      );
    }
  }

  Future<void> submit(OrderClaimRequest request) async {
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

    final signature = [userId, request.orderId, request.orderItemId,
      request.type.name, request.quantity, request.reason.trim(),
      request.exchangeVariantId ?? ''].join('|');

    final requestId = _retryIds.putIfAbsent(signature,
            () => 'claim-${DateTime.now().microsecondsSinceEpoch}-${++_requestCounter}');

    state = OrderClaimsState(
      orderId: request.orderId,
      claims: state.orderId == request.orderId ? state.claims : const [],
      saving: true,
    );

    try {
      await ref.read(orderRepositoryProvider).submitClaim(
        userId,
        requestId,
        request,
      );

      if (_retryIds[signature] == requestId) {
        _retryIds.remove(signature);
      }

      if (!isCurrent()) return;

      state = OrderClaimsState(
        orderId: request.orderId,
        claims: state.claims,
      );

      await load(request.orderId);
    } catch (error) {
      if (!isCurrent()) {
        rethrow;
      }

      state = OrderClaimsState(
        orderId: request.orderId,
        claims: state.claims,
        errorMessage: '$error',
      );

      rethrow;
    }
  }
}