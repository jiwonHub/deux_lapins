import 'package:deux_lapins/app/di/providers.dart';
import 'package:deux_lapins/features/auth/presentation/viewmodels/auth_view_model.dart';
import 'package:deux_lapins/features/inquiries/domain/models/product_inquiry.dart';
import 'package:deux_lapins/features/inquiries/domain/repositories/inquiry_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

typedef ProductInquiryQuery = ({
  String productId,
  String? userId,
  int page,
  int size,
});

final productInquiriesProvider =
FutureProvider.autoDispose.family<
    ProductInquiryPage, ProductInquiryQuery>((ref, query) {
  final userId = ref.watch(
    authViewModelProvider.select((auth) => auth.user?.id),
  );

  if (userId != query.userId) {
    throw StateError('문의 조회 회원 정보가 변경되었습니다.');
  }

  return ref.watch(inquiryRepositoryProvider).getProductInquiries(
    query.productId,
    page: query.page,
    size: query.size,
  );
});

final productInquiryActionsProvider = Provider<ProductInquiryActions>(
      (ref) => ProductInquiryActions(
    ref.watch(inquiryRepositoryProvider),
  ),
);

class ProductInquiryActions {
  const ProductInquiryActions(this._repository);

  final InquiryRepository _repository;

  Future<void> create({
    required String productId,
    required String title,
    required String question,
    required bool secret,
  }) {
    final normalizedTitle = title.trim();
    final normalizedQuestion = question.trim();

    if (normalizedTitle.isEmpty || normalizedQuestion.isEmpty) {
      throw StateError('문의 제목과 내용을 입력해주세요.');
    }

    return _repository.createProductInquiry(
      productId: productId,
      title: normalizedTitle,
      question: normalizedQuestion,
      secret: secret,
    );
  }
}