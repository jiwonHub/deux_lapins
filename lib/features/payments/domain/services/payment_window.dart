import 'package:deux_lapins/features/orders/domain/models/order.dart';

class PaymentAttempt {
  const PaymentAttempt({
    required this.orderNumber,
    required this.amount,
    this.paymentKey,
  });

  final String orderNumber;
  final int amount;
  final String? paymentKey;
}

abstract interface class PaymentWindow {
  bool get isConfigured;

  PaymentAttempt? readAttempt(String userId, String orderNumber);

  void saveAttempt(String userId, PaymentAttempt attempt);

  void clearAttempt(String userId, String orderNumber);

  Future<void> prepare();

  Future<void> open({
    required String userId,
    required Order order,
  });
}