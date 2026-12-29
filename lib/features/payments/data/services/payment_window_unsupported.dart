import 'package:deux_lapins/features/orders/domain/models/order.dart';
import 'package:deux_lapins/features/payments/domain/services/payment_window.dart';

class PaymentWindowImpl implements PaymentWindow {
  @override
  bool get isConfigured => false;

  @override
  PaymentAttempt? readAttempt(String userId, String orderNumber) => null;

  @override
  void saveAttempt(String userId, PaymentAttempt attempt) {
    throw UnsupportedError('현재 결제 연동은 웹에서만 지원합니다.');
  }

  @override
  void clearAttempt(String userId, String orderNumber) {}

  @override
  Future<void> prepare() async {
    throw UnsupportedError('현재 결제 연동은 웹에서만 지원합니다.');
  }

  @override
  Future<void> open({
    required String userId,
    required Order order,
  }) async {
    throw UnsupportedError('현재 결제 연동은 웹에서만 지원합니다.');
  }
}