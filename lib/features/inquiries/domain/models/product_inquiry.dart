class ProductInquiry {
  const ProductInquiry({
    required this.id,
    required this.title,
    required this.status,
    required this.createdAt,
    required this.secret,
    required this.mine,
    this.question,
    this.answer,
  });

  final String id;
  final String title;
  final String status;
  final DateTime createdAt;
  final bool secret;
  final bool mine;
  final String? question;
  final String? answer;
}

typedef ProductInquiryPage = ({
  List<ProductInquiry> inquiries,
  int totalElements,
  int totalPages,
});