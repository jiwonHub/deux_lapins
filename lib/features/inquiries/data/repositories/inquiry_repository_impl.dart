import 'package:flutter/foundation.dart';
import 'package:deux_lapins/features/inquiries/data/models/inquiry_api_mapper.dart';
import 'package:deux_lapins/features/inquiries/data/models/product_inquiry_model.dart';
import 'package:deux_lapins/core/network/rest_api_client.dart';
import 'package:deux_lapins/features/inquiries/domain/models/customer_inquiry.dart';
import 'package:deux_lapins/features/inquiries/domain/models/product_inquiry.dart';
import 'package:deux_lapins/features/inquiries/domain/repositories/inquiry_repository.dart';

class InquiryRepositoryImpl implements InquiryRepository {
  InquiryRepositoryImpl(this._client);

  final RestApiClient _client;

  void _verifySecretSaved(
      Map<String, dynamic> response,
      bool requestedSecret,
      ) {
    final data = response['data'];

    final storedSecret = data is Map
        ? (data['isSecret'] ?? data['secret'])
        : null;

    if (storedSecret != requestedSecret) {
      final id = data is Map ? data['id'] : null;

      throw StateError(
        '문의 공개 설정을 확인하지 못했습니다.'
            '${id == null ? '' : ' 문의 번호: $id.'}'
            ' 이미 등록됐을 수 있으므로 다시 등록하지 말고 저장 상태를 확인해주세요.',
      );
    }
  }

  @override
  Future<List<CustomerInquiry>> getInquiries(String userId) async {
    final inquiries = <CustomerInquiry>[];
    var page = 0;
    while (true) {
      final response = await _client.request(
        'GET', '/inquiries',
        queryParameters: {'page': '$page', 'size': '100'},
        authenticated: true,
      );
      final rows = response['data'] as List<dynamic>? ?? [];
      inquiries.addAll(rows.map((row) => InquiryApiMapper.fromJson(
        Map<String, dynamic>.from(row as Map),
      )));
      final meta = response['meta'];
      final totalPages = meta is Map ? meta['totalPages'] as int? : null;
      if (totalPages != null ? page + 1 >= totalPages : rows.length < 100) {
        break;
      }
      page++;
    }
    return inquiries;
  }

  @override
  Future<CustomerInquiry> getInquiry(String inquiryId) async {
    final response = await _client.request(
      'GET', '/inquiries/${Uri.encodeComponent(inquiryId)}',
      authenticated: true,
    );

    return InquiryApiMapper.fromJson(
      Map<String, dynamic>.from(response['data'] as Map),
    );
  }

  @override
  Future<ProductInquiryPage> getProductInquiries(
      String productId, {
        required int page,
        required int size,
      }) async {
    if (page < 0 || size < 1 || size > 100) {
      throw ArgumentError('올바르지 않은 문의 페이지 요청입니다.');
    }

    final response = await _client.request(
      'GET',
      '/products/${Uri.encodeComponent(productId)}/inquiries',
      authenticated: _client.hasSession,
      queryParameters: {
        'page': '$page',
        'size': '$size',
      },
    );

    final rows = response['data'];
    final meta = response['meta'];

    if (rows is! List || meta is! Map) {
      throw const FormatException(
        '상품 문의 목록 응답 형식이 올바르지 않습니다.',
      );
    }

    final totalElements = meta['totalElements'];
    final totalPages = meta['totalPages'];

    if (totalElements is! int ||
        totalPages is! int ||
        totalElements < 0 ||
        totalPages < 0) {
      throw const FormatException(
        '상품 문의 페이지 정보가 올바르지 않습니다.',
      );
    }

    final inquiries = <ProductInquiry>[];

    for (final row in rows) {
      final data = Map<String, dynamic>.from(row as Map);

      if (kDebugMode) {
        debugPrint(
          '[INQUIRY LIST] id=${data['id']} '
              'isSecret=${data['isSecret']} '
              'secret=${data['secret']} '
              'mine=${data['mine']}',
        );
      }

      inquiries.add(ProductInquiryModel.fromApiJson(data));
    }

    if (kDebugMode) {
      debugPrint(
        '[INQUIRY PAGE] productId=$productId '
            'page=$page size=$size '
            'totalElements=$totalElements '
            'totalPages=$totalPages',
      );
    }

    return (
    inquiries: List<ProductInquiry>.unmodifiable(inquiries),
    totalElements: totalElements,
    totalPages: totalPages,
    );
  }

  @override
  Future<void> createProductInquiry({
    required String productId,
    required String title,
    required String question,
    required bool secret,
  }) async {
    if (kDebugMode) {
      debugPrint('[INQUIRY CREATE] requestedSecret=$secret');
    }

    final response = await _client.request(
      'POST',
      '/products/${Uri.encodeComponent(productId)}/inquiries',
      authenticated: true,
      body: {
        'title': title.trim(),
        'question': question.trim(),
        'isSecret': secret,
      },
    );

    if (kDebugMode) {
      final data = response['data'];
      if (data is Map) {
        debugPrint(
          '[INQUIRY CREATE] id=${data['id']} '
              'isSecret=${data['isSecret']} '
              'secret=${data['secret']}',
        );
      }
    }

    _verifySecretSaved(response, secret);
  }

  @override
  Future<CustomerInquiry> createInquiry({
    required String userId,
    required String requestId,
    required String customerName,
    required CustomerInquiryType type,
    required String title,
    required String question,
    required bool secret,
    String? productId,
  }) async {
    if (type == CustomerInquiryType.product && productId == null) {
      throw StateError('문의할 상품을 선택해주세요.');
    }
    final response = await _client.request(
      'POST', '/inquiries',
      body: {
        'inquiryType': switch (type) {
          CustomerInquiryType.product => 'product',
          CustomerInquiryType.order => 'order',
          CustomerInquiryType.delivery => 'delivery',
          CustomerInquiryType.oneToOne => 'etc',
        },
        'title': title.trim(),
        'question': question.trim(),
        'isSecret': secret,
        if (type == CustomerInquiryType.product)
          'productId': int.parse(productId!),
      },
      authenticated: true,
    );
    _verifySecretSaved(response, secret);

    return InquiryApiMapper.fromJson(
      Map<String, dynamic>.from(response['data'] as Map),
    );
  }
}