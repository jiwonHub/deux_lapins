import 'package:deux_lapins/features/orders/data/models/order_api_mapper.dart';
import 'package:deux_lapins/features/orders/data/models/order_claim_api_mapper.dart';
import 'package:deux_lapins/core/network/rest_api_client.dart';
import 'package:deux_lapins/features/orders/domain/models/order.dart';
import 'package:deux_lapins/features/orders/domain/models/order_claim.dart';
import 'package:deux_lapins/features/orders/domain/repositories/order_repository.dart';

class OrderRepositoryImpl implements OrderRepository {
  OrderRepositoryImpl(this._client);

  final RestApiClient _client;

  @override
  Future<List<Order>> getOrders(String userId) async {
    final orders = <Order>[];
    var page = 0;

    while (true) {
      final response = await _client.request(
        'GET',
        '/orders',
        authenticated: true,
        queryParameters: {'page': '$page', 'size': '100'},
      );

      final rows = response['data'] as List<dynamic>;
      orders.addAll(rows.map((row) => OrderApiMapper.summaryFromJson(
        Map<String, dynamic>.from(row as Map),
      )));

      final meta = response['meta'];
      final totalPages = meta is Map ? meta['totalPages'] as int? : null;

      if (totalPages != null
          ? page + 1 >= totalPages
          : rows.length < 100) {
        break;
      }
      page++;
    }

    return orders;
  }

  @override
  Future<Order?> getOrder(String userId, String orderId) async {
    final response = await _client.request(
      'GET',
      '/orders/${Uri.encodeComponent(orderId)}',
      authenticated: true,
    );

    final data = response['data'];
    if (data == null) return null;

    return OrderApiMapper.orderFromJson(
      Map<String, dynamic>.from(data as Map),
    );
  }

  @override
  Future<Order> cancelPendingOrder(String orderId) async {
    final response = await _client.request(
      'POST', '/orders/${Uri.encodeComponent(orderId)}/cancel',
      authenticated: true,
    );
    return OrderApiMapper.orderFromJson(
      Map<String, dynamic>.from(response['data'] as Map),
    );
  }

  @override
  Future<Order> confirmDeliveredOrder(String orderId) async {
    final response = await _client.request(
      'POST', '/orders/${Uri.encodeComponent(orderId)}/confirm',
      authenticated: true,
    );
    return OrderApiMapper.orderFromJson(
      Map<String, dynamic>.from(response['data'] as Map),
    );
  }

  @override
  Future<Map<String, dynamic>> getItemTracking(
      String userId,
      String orderId,
      String orderItemId,
      ) async {
    throw UnsupportedError(
      '현재 Swagger에는 고객용 상품별 운송장 조회 API가 없습니다.',
    );
  }

  @override
  Future<List<OrderClaim>> getClaims(String userId, String orderId) async {
    final response = await _client.request(
      'GET',
      '/orders/${Uri.encodeComponent(orderId)}/claims',
      authenticated: true,
    );

    final rows = response['data'] as List<dynamic>;

    return rows.expand((row) => OrderClaimApiMapper.fromJson(
      Map<String, dynamic>.from(row as Map),
      orderId,
    )).toList(growable: false);
  }

  @override
  Future<OrderClaim> submitClaim(
      String userId, String requestId, OrderClaimRequest request,
      ) async {
    if (requestId.isEmpty || requestId.length > 100) {
      throw StateError('올바르지 않은 클레임 중복 방지 키입니다.');
    }

    final response = await _client.request(
      'POST',
      '/orders/${Uri.encodeComponent(request.orderId)}/claims',
      authenticated: true,
      additionalHeaders: {'Idempotency-Key': requestId},
      body: OrderClaimApiMapper.toJson(request),
    );

    final claims = OrderClaimApiMapper.fromJson(
      Map<String, dynamic>.from(response['data'] as Map),
      request.orderId,
    );

    if (claims.isEmpty) {
      throw const FormatException('클레임 응답에 신청 상품이 없습니다.');
    }

    final claim = claims.first;

    if (claims.length != 1 ||
        claim.orderItemId != request.orderItemId ||
        claim.type != request.type ||
        claim.quantity != request.quantity ||
        claim.exchangeVariantId != request.exchangeVariantId) {
      throw const FormatException('클레임 응답이 신청 내용과 일치하지 않습니다.');
    }

    return claim;
  }

  @override
  Future<Order> placeOrder(Map<String, dynamic> request) async {
    final key = request['idempotencyKey'];

    if (key is! String || key.isEmpty) {
      throw StateError('주문 중복 방지 키가 없습니다.');
    }

    final body = Map<String, dynamic>.from(request)
      ..remove('idempotencyKey');

    final response = await _client.request(
      'POST',
      '/orders',
      authenticated: true,
      additionalHeaders: {'Idempotency-Key': key},
      body: body,
    );

    return OrderApiMapper.orderFromJson(
      Map<String, dynamic>.from(response['data'] as Map),
    );
  }
}