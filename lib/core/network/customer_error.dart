import 'package:deux_lapins/core/network/rest_api_client.dart';
import 'package:flutter/foundation.dart';

abstract final class CustomerError {
  static const defaultMessage =
      '일시적인 문제가 발생했습니다. 잠시 후 다시 시도해주세요.';

  static final _technical = RegExp(
    r'[A-Za-z_{}\[\]<>\\]|서버|토큰|응답|예외|스택|파라미터|식별자|'
    r'중복 방지 키|클레임|오류 코드|상태 코드|개발 환경|설정값|'
    r'\(\s*[45]\d{2}\s*\)',
    caseSensitive: false,
  );

  static const _knownStateMessages = <String>{
    '로그인이 필요합니다.',
    '로그인 정보가 없습니다.',
    '로그인 상태가 변경되었습니다.',
    '주문하려면 로그인이 필요합니다.',
    '주문 약관에 동의해주세요.',
    '주문 처리 중입니다.',
    '구매할 옵션과 재고를 확인해주세요.',
    '구매할 상품을 확인해주세요.',
    '선택한 장바구니 상품을 확인해주세요.',
    '선택한 상품 옵션의 재고가 부족합니다.',
    '배송 메모는 200자 이내로 입력해주세요.',
    '수령인 이름과 주소를 입력해주세요.',
    '휴대폰 번호를 확인해주세요.',
    '우편번호를 확인해주세요.',
    '현재 결제를 이용할 수 없습니다. 잠시 후 다시 시도해주세요.',
    '앱에서는 현재 결제를 이용할 수 없습니다. 웹에서 결제해주세요.',
    '결제 가능한 주문이 아닙니다.',
    '결제 대기 상태의 주문이 아닙니다.',
    '기존 결제 결과를 먼저 확인해주세요.',
    '결제 결과 확인 중입니다. 새로 결제하지 마세요.',
    '결제 요청이 진행 중입니다.',
    '결제 결과 확인이 진행 중입니다.',
    '결제를 승인할 수 없는 주문입니다.',
    '옵션을 선택해주세요.',
    '선택한 상품 옵션이 없습니다.',
    '수량은 1~999개여야 합니다.',
    '수량은 999개 이하여야 합니다.',
    '장바구니는 최대 50개 옵션, 옵션당 999개까지 담을 수 있습니다.',
    '옵션당 최대 999개까지 담을 수 있습니다.',
    '선택한 옵션은 구매할 수 없습니다.',
    '구매 가능한 재고 수량을 초과했습니다.',
    '품절되었거나 수량이 잘못된 옵션입니다.',
    '장바구니 수량 제한을 초과했습니다.',
    '현재 판매 중인 상품이 아닙니다.',
    '상품 정보를 찾을 수 없습니다.',
    '장바구니 상품을 찾을 수 없습니다.',
    '장바구니 상태가 변경되었습니다.',
    '다른 장바구니 요청이 진행 중입니다.',
    '위시리스트 요청이 진행 중입니다.',
    '다른 신청 또는 조회가 진행 중입니다.',
    '배송지를 찾을 수 없습니다.',
    '문의할 상품을 선택해주세요.',
    '문의 조회 또는 등록 요청이 진행 중입니다.',
  };

  static String message(
      Object? error, {
        String fallback = defaultMessage,
      }) {
    if (error is StateError &&
        error is! ApiHttpException &&
        _knownStateMessages.contains(error.message)) {
      return error.message;
    }

    final candidate = switch (error) {
      ApiHttpException(:final message) => message,
      ApiRequestException(:final message) => message,
      _ => null,
    };

    if (candidate != null) {
      final text = candidate.trim();
      if (text.isNotEmpty &&
          text.length <= 180 &&
          RegExp(r'[가-힣]').hasMatch(text) &&
          !_technical.hasMatch(text)) {
        return text;
      }
    }

    return fallback;
  }

  static String report(
      Object? error, {
        String fallback = defaultMessage,
      }) {
    if (kDebugMode && error != null) {
      debugPrint('[CUSTOMER ERROR] ${error.runtimeType}: $error');
    }

    return message(error, fallback: fallback);
  }
}