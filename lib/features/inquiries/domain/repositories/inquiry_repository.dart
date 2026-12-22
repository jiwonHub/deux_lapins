import 'package:deux_lapins/features/inquiries/domain/models/customer_inquiry.dart';
import 'package:deux_lapins/features/inquiries/domain/models/product_inquiry.dart';

abstract class InquiryRepository {
  Future<List<CustomerInquiry>> getInquiries(String userId);
  Future<CustomerInquiry> getInquiry(String inquiryId);

  Future<ProductInquiryPage> getProductInquiries(
      String productId, {
        required int page,
        required int size,
      });

  Future<void> createProductInquiry({
    required String productId,
    required String title,
    required String question,
    required bool secret,
  });

  Future<CustomerInquiry> createInquiry({
    required String userId,
    required String requestId,
    required String customerName,
    required CustomerInquiryType type,
    required String title,
    required String question,
    required bool secret,
    String? productId,
  });
}