enum CustomerInquiryType { order, delivery, oneToOne, product }

extension CustomerInquiryTypeLabel on CustomerInquiryType {
  String get label => switch (this) {
    CustomerInquiryType.order => '주문 문의',
    CustomerInquiryType.delivery => '배송 문의',
    CustomerInquiryType.oneToOne => '기타 문의',
    CustomerInquiryType.product => '상품 문의',
  };
}

class CustomerInquiry {
  const CustomerInquiry({
    required this.id,
    required this.type,
    required this.title,
    required this.question,
    required this.status,
    required this.createdAt,
    this.productId,
    this.productName,
    this.answer = '',
    this.answeredAt,
    this.secret = false,
  });

  final String id;
  final CustomerInquiryType type;
  final String title;
  final String question;
  final String status;
  final DateTime createdAt;
  final String? productId;
  final String? productName;
  final String answer;
  final DateTime? answeredAt;
  final bool secret;

  bool get isAnswered => status == 'answered';
}