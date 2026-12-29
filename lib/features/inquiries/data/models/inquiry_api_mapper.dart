import 'package:deux_lapins/features/inquiries/domain/models/customer_inquiry.dart';

class InquiryApiMapper {
  const InquiryApiMapper._();

  static CustomerInquiry fromJson(Map<String, dynamic> json) =>
      CustomerInquiry(
        id: '${json['id']}',
        type: switch (json['inquiryType']) {
          'product' => CustomerInquiryType.product,
          'order' => CustomerInquiryType.order,
          'delivery' => CustomerInquiryType.delivery,
          _ => CustomerInquiryType.oneToOne,
        },
        title: json['title'] as String,
        question: json['question'] as String,
        status: json['status'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
        productId: json['productId']?.toString(),
        productName: json['productName'] as String?,
        answer: json['answer'] as String? ?? '',
        answeredAt: json['answeredAt'] == null
            ? null
            : DateTime.parse(json['answeredAt'] as String),
        secret: (json['isSecret'] ?? json['secret']) != false,
      );
}
