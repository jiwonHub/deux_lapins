import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:math';

import 'package:deux_lapins/app/app_routes.dart';
import 'package:deux_lapins/features/orders/domain/models/order.dart';
import 'package:deux_lapins/features/payments/domain/services/payment_window.dart';
import 'package:flutter/foundation.dart';
import 'package:web/web.dart' as web;

@JS('TossPayments')
external _TossPayments _tossPayments(String clientKey);

extension type _TossPayments(JSObject _) implements JSObject {
  external _TossPayment payment(_CustomerOptions options);
}

extension type _CustomerOptions._(JSObject _) implements JSObject {
  external _CustomerOptions({required String customerKey});
}

extension type _TossPayment(JSObject _) implements JSObject {
  external JSPromise<JSAny?> requestPayment(_PaymentOptions options);
}

extension type _PaymentOptions._(JSObject _) implements JSObject {
  external _PaymentOptions({
    required String method,
    required _PaymentAmount amount,
    required String orderId,
    required String orderName,
    required String windowTarget,
    required String successUrl,
    required String failUrl,
    required _CardOptions card,
  });
}

extension type _PaymentAmount._(JSObject _) implements JSObject {
  external _PaymentAmount({required String currency, required int value});
}

extension type _CardOptions._(JSObject _) implements JSObject {
  external _CardOptions({required String flowMode});
}

class PaymentWindowImpl implements PaymentWindow {
  static const _clientKey = String.fromEnvironment('TOSS_CLIENT_KEY');

  static Future<void>? _scriptFuture;

  @override
  bool get isConfigured => _clientKey.startsWith('test_ck_') &&
      _clientKey.length > 'test_ck_'.length;

  String _attemptKey(String userId, String orderNumber) =>
      'deux_lapins.payment.${Uri.encodeComponent(userId)}.${Uri.encodeComponent(orderNumber)}';

  @override
  PaymentAttempt? readAttempt(String userId, String orderNumber) {
    final stored = web.window.sessionStorage.getItem(
      _attemptKey(userId, orderNumber),
    );
    if (stored == null) return null;

    final json = jsonDecode(stored);

    if (json is! Map || json['amount'] is! int) {
      throw const FormatException('저장된 결제 정보가 올바르지 않습니다.');
    }

    return PaymentAttempt(
      orderNumber: orderNumber,
      amount: json['amount'] as int,
      paymentKey: json['paymentKey'] as String?,
    );
  }

  @override
  void saveAttempt(String userId, PaymentAttempt attempt) {
    web.window.sessionStorage.setItem(
      _attemptKey(userId, attempt.orderNumber),
      jsonEncode({
        'amount': attempt.amount,
        'paymentKey': attempt.paymentKey,
      }),
    );
  }

  @override
  void clearAttempt(String userId, String orderNumber) {
    web.window.sessionStorage.removeItem(_attemptKey(userId, orderNumber));
  }

  String _customerKey(String userId) {
    final key = 'deux_lapins.toss.customer.${Uri.encodeComponent(userId)}';
    final storage = web.window.sessionStorage;
    final saved = storage.getItem(key);

    if (saved != null && saved.isNotEmpty) return saved;

    final random = Random.secure();
    final value = base64UrlEncode(
      List<int>.generate(24, (_) => random.nextInt(256)),
    );
    storage.setItem(key, value);
    return value;
  }

  @override
  Future<void> prepare() async {
    if (!isConfigured) {
      throw StateError('토스 테스트 Client Key 설정을 확인해주세요.');
    }

    final future = _scriptFuture ??= _loadScript();

    try {
      await future;
    } catch (_) {
      if (identical(_scriptFuture, future)) _scriptFuture = null;
      rethrow;
    }
  }

  Future<void> _loadScript() async {
    final completer = Completer<void>();
    final script = web.HTMLScriptElement()
      ..src = 'https://js.tosspayments.com/v2/standard'
      ..async = true;

    script.onload = ((web.Event event) {
      if (!completer.isCompleted) completer.complete();
    }).toJS;

    script.onerror = ((web.Event event) {
      if (!completer.isCompleted) {
        completer.completeError(StateError('토스 결제 SDK를 불러오지 못했습니다.'));
      }
    }).toJS;

    web.document.head!.appendChild(script);

    try {
      await completer.future.timeout(const Duration(seconds: 15));
    } catch (_) {
      script.remove();
      rethrow;
    }
  }

  @override
  Future<void> open({
    required String userId,
    required Order order,
  }) async {
    if (!isConfigured) {
      throw StateError('토스 테스트 Client Key 설정을 확인해주세요.');
    }
    if (!order.canStartPayment || order.total <= 0) {
      throw StateError('결제 가능한 주문이 아닙니다.');
    }
    if (!RegExp(r'^[A-Za-z0-9_=\-]{10,64}$').hasMatch(order.id)) {
      throw StateError('토스 결제창에서 지원하는 주문번호 형식이 아닙니다.');
    }

    if (readAttempt(userId, order.id)?.paymentKey != null) {
      throw StateError('기존 결제 결과를 먼저 확인해주세요.');
    }

    final customerKey = _customerKey(userId);
    final origin = Uri.base.origin;
    final successUrl = '$origin${AppRoutePath.paymentSuccess}';
    final failUrl = Uri.parse('$origin${AppRoutePath.paymentFail}')
        .replace(queryParameters: {'orderNumber': order.id})
        .toString();
    final label = order.itemName.trim().isEmpty ? order.id : order.itemName;
    final orderName = String.fromCharCodes(label.runes.take(50));

    saveAttempt(
      userId,
      PaymentAttempt(orderNumber: order.id, amount: order.total),
    );

    if (kDebugMode) {
      debugPrint('[TOSS WINDOW] START order=${order.id} amount=${order.total}');
    }

    try {
      await _tossPayments(_clientKey)
          .payment(_CustomerOptions(customerKey: customerKey))
          .requestPayment(_PaymentOptions(
        method: 'CARD',
        amount: _PaymentAmount(currency: 'KRW', value: order.total),
        orderId: order.id,
        orderName: orderName,
        windowTarget: 'self',
        successUrl: successUrl,
        failUrl: failUrl,
        card: _CardOptions(flowMode: 'DEFAULT'),
      ))
          .toDart;
    } catch (error) {
      if (kDebugMode) {
        debugPrint('[TOSS WINDOW] FAILED: ${error.runtimeType}');
      }
      throw StateError('토스 결제창 요청에 실패했습니다.');
    }
  }
}