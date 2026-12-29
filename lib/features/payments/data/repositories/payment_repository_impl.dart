import 'package:deux_lapins/core/network/rest_api_client.dart';
import 'package:deux_lapins/features/payments/domain/repositories/payment_repository.dart';

class PaymentRepositoryImpl implements PaymentRepository {
  PaymentRepositoryImpl(this._client);

  final RestApiClient _client;

  @override
  Future<void> confirm({
    required String orderNumber,
    required String paymentKey,
    required int amount,
  }) async {
    try {
      final response = await _client.request(
        'POST',
        '/payments/confirm',
        authenticated: true,
        body: {
          'orderNumber': orderNumber,
          'paymentKey': paymentKey,
          'amount': amount,
        },
      );

      final data = response['data'];

      if (data is! Map ||
          data['orderNumber'] != orderNumber ||
          data['amount'] != amount ||
          data['status'] != 'approved') {
        throw const FormatException('결제 승인 결과를 확인할 수 없습니다.');
      }
    } on ApiHttpException catch (error) {
      if (error.code == 'PAYMENT_IN_PROGRESS') {
        throw const PaymentInProgressException();
      }
      rethrow;
    }
  }
}