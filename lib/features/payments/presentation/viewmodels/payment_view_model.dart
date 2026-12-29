import 'package:deux_lapins/app/di/providers.dart';
import 'package:deux_lapins/features/account/presentation/viewmodels/account_view_model.dart';
import 'package:deux_lapins/features/auth/presentation/viewmodels/auth_view_model.dart';
import 'package:deux_lapins/features/orders/presentation/viewmodels/orders_view_model.dart';
import 'package:deux_lapins/features/payments/domain/repositories/payment_repository.dart';
import 'package:deux_lapins/features/payments/domain/services/payment_window.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final paymentViewModelProvider = NotifierProvider<PaymentViewModel, bool>(
  PaymentViewModel.new,
);

class PaymentViewModel extends Notifier<bool> {
  int _version = 0;

  @override
  bool build() {
    ref.watch(authViewModelProvider.select((value) => value.user?.id));
    _version++;
    ref.onDispose(() {
      _version++;
    });
    return false;
  }

  String _userId() {
    final id = ref.read(authViewModelProvider).user?.id;
    if (id == null) throw StateError('로그인이 필요합니다.');
    return id;
  }

  void _checkVersion(int version) {
    if (version != _version) throw StateError('로그인 상태가 변경되었습니다.');
  }

  bool hasPendingConfirmation(String orderNumber) {
    try {
      return ref.read(paymentWindowProvider)
          .readAttempt(_userId(), orderNumber)?.paymentKey != null;
    } catch (_) {
      return true;
    }
  }

  Future<PaymentAttempt?> openOrResume(String orderNumber) async {
    if (state) throw StateError('결제 요청이 진행 중입니다.');

    final userId = _userId();
    final version = _version;
    state = true;

    try {
      final window = ref.read(paymentWindowProvider);
      if (window.readAttempt(userId, orderNumber)?.paymentKey == null) {
        await window.prepare();
        _checkVersion(version);
      }

      final order = await ref.read(orderRepositoryProvider)
          .getOrder(userId, orderNumber);
      _checkVersion(version);

      if (order == null || order.id != orderNumber) {
        throw StateError('주문을 확인할 수 없습니다.');
      }

      if (order.paymentStatus != 'pending' || order.status == 'cancelled') {
        ref.invalidate(orderDetailProvider(orderNumber));
        throw StateError('결제 대기 상태의 주문이 아닙니다.');
      }

      final attempt = window.readAttempt(userId, orderNumber);

      if (attempt?.paymentKey != null) return attempt;

      if (order.paymentConfirming) {
        throw StateError('결제 결과 확인 중입니다. 새로 결제하지 마세요.');
      }

      await window.open(userId: userId, order: order);
      return null;
    } finally {
      if (version == _version) state = false;
    }
  }

  Future<void> confirm({
    required String orderNumber,
    required String paymentKey,
    required int amount,
  }) async {
    if (state) throw StateError('결제 결과 확인이 진행 중입니다.');
    if (orderNumber.isEmpty || paymentKey.isEmpty || amount <= 0) {
      throw StateError('결제 인증 응답이 올바르지 않습니다.');
    }

    final userId = _userId();
    final version = _version;
    state = true;

    try {
      final orders = ref.read(orderRepositoryProvider);
      final window = ref.read(paymentWindowProvider);
      final attempt = window.readAttempt(userId, orderNumber);

      if (attempt != null) {
        if (attempt.amount != amount ||
            (attempt.paymentKey != null && attempt.paymentKey != paymentKey)) {
          throw StateError('최초 결제 요청 정보와 인증 결과가 일치하지 않습니다.');
        }

        window.saveAttempt(
          userId,
          PaymentAttempt(
            orderNumber: orderNumber,
            amount: amount,
            paymentKey: paymentKey,
          ),
        );
      }

      final order = await orders.getOrder(userId, orderNumber);
      _checkVersion(version);

      if (order == null || order.id != orderNumber || order.total != amount) {
        throw StateError('서버 주문 정보와 결제 인증 결과가 일치하지 않습니다.');
      }

      if (order.paymentStatus == 'paid') {
        _finish(window, userId, orderNumber);
        return;
      }

      if (order.paymentStatus != 'pending' || order.status == 'cancelled') {
        throw StateError('결제를 승인할 수 없는 주문입니다.');
      }

      if (attempt == null) {
        throw StateError('최초 결제 요청 정보를 확인할 수 없습니다.');
      }

      final repository = ref.read(paymentRepositoryProvider);

      for (var i = 0; i < 3; i++) {
        _checkVersion(version);

        try {
          if (kDebugMode) {
            debugPrint('[PAYMENT CONFIRM] order=$orderNumber attempt=${i + 1}');
          }

          await repository.confirm(
            orderNumber: orderNumber,
            paymentKey: paymentKey,
            amount: amount,
          );

          break;
        } on PaymentInProgressException {
          if (kDebugMode) debugPrint('[PAYMENT CONFIRM] IN_PROGRESS');
          if (i == 2) rethrow;
          await Future<void>.delayed(const Duration(seconds: 3));
        }
      }

      _checkVersion(version);
      final updated = await orders.getOrder(userId, orderNumber);
      _checkVersion(version);

      if (updated?.paymentStatus != 'paid') {
        throw StateError('서버 결제 상태를 아직 확인하지 못했습니다. 다시 확인해주세요.');
      }

      _finish(window, userId, orderNumber);

      if (kDebugMode) debugPrint('[PAYMENT CONFIRM] SUCCESS order=$orderNumber');
    } finally {
      if (version == _version) state = false;
    }
  }

  void _finish(PaymentWindow window, String userId, String orderNumber) {
    try {
      window.clearAttempt(userId, orderNumber);
    } catch (_) {
      if (kDebugMode) debugPrint('[PAYMENT] ATTEMPT CLEAR FAILED');
    }
    ref.invalidate(orderDetailProvider(orderNumber));
    ref.invalidate(ordersViewModelProvider);
    ref.invalidate(accountViewModelProvider);
  }
}