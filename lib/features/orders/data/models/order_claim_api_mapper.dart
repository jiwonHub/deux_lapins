import 'package:deux_lapins/features/orders/domain/models/order_claim.dart';

class OrderClaimApiMapper {
  const OrderClaimApiMapper._();

  static Map<String, dynamic> toJson(OrderClaimRequest request) => {
    'claimType': switch (request.type) {
      OrderClaimType.cancel => 'cancel',
      OrderClaimType.exchange => 'exchange',
      OrderClaimType.returnItem => 'return',
    },
    'reason': request.reason.trim(),
    'items': [
      {
        'orderItemId': int.parse(request.orderItemId),
        'quantity': request.quantity,
        if (request.exchangeVariantId != null)
          'exchangeVariantId': int.parse(request.exchangeVariantId!),
      },
    ],
  };

  static List<OrderClaim> fromJson(
      Map<String, dynamic> json,
      String orderId,
      ) {
    final type = switch (json['claimType']) {
      'cancel' => OrderClaimType.cancel,
      'exchange' => OrderClaimType.exchange,
      'return' => OrderClaimType.returnItem,
      _ => throw const FormatException('지원하지 않는 클레임 유형입니다.'),
    };

    final items = json['items'] as List<dynamic>;

    return items.map((raw) {
      final item = Map<String, dynamic>.from(raw as Map);

      return OrderClaim(
        id: (json['id'] as int).toString(),
        orderId: orderId,
        orderItemId: '${item['orderItemId']}',
        type: type,
        quantity: (item['quantity'] as num).toInt(),
        reason: json['reason'] as String,
        processStatus: json['processStatus'] as String,
        pickupStatus: json['pickupStatus'] as String? ?? '',
        refundStatus: json['refundStatus'] as String? ?? '',
        requestedAt: DateTime.parse(json['requestedAt'] as String),
        exchangeVariantId: item['exchangeVariantId']?.toString(),
      );
    }).toList(growable: false);
  }
}
