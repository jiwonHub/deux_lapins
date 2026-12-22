enum OrderClaimType { cancel, exchange, returnItem }

extension OrderClaimTypeLabel on OrderClaimType {
  String get label => switch (this) {
    OrderClaimType.cancel => '주문 취소',
    OrderClaimType.exchange => '교환',
    OrderClaimType.returnItem => '반품',
  };
}

class OrderClaimRequest {
  const OrderClaimRequest({
    required this.orderId,
    required this.orderItemId,
    required this.type,
    required this.quantity,
    required this.reason,
    this.exchangeVariantId,
  });

  final String orderId;
  final String orderItemId;
  final OrderClaimType type;
  final int quantity;
  final String reason;
  final String? exchangeVariantId;
}

class OrderClaim {
  const OrderClaim({
    required this.id,
    required this.orderId,
    required this.orderItemId,
    required this.type,
    required this.quantity,
    required this.reason,
    required this.processStatus,
    required this.pickupStatus,
    required this.refundStatus,
    required this.requestedAt,
    this.exchangeVariantId,
    this.adminMemo = '',
  });

  final String id;
  final String orderId;
  final String orderItemId;
  final OrderClaimType type;
  final int quantity;
  final String reason;
  final String processStatus;
  final String pickupStatus;
  final String refundStatus;
  final DateTime requestedAt;
  final String? exchangeVariantId;
  final String adminMemo;

  String get processLabel => switch (processStatus) {
    'requested' => '신청 접수',
    'processing' => '처리 중',
    'approved' => '승인',
    'rejected' => '거절',
    'completed' => '처리 완료',
    _ => '상태 확인',
  };

  int get reservedQuantity => processStatus == 'rejected' ? 0 : quantity;
}