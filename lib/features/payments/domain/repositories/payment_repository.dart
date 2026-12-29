class PaymentInProgressException implements Exception {
  const PaymentInProgressException();

  @override
  String toString() => '결제 결과를 확인 중입니다. 같은 결제를 다시 확인해주세요.';
}

abstract interface class PaymentRepository {
  Future<void> confirm({
    required String orderNumber,
    required String paymentKey,
    required int amount,
  });
}