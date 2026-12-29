import 'dart:async';
import 'dart:convert';
import 'package:deux_lapins/core/network/session_token_store.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class ApiHttpException extends StateError {
  ApiHttpException(this.statusCode, String message, {this.code}) : super(message);

  final int statusCode;
  final String? code;

  @override
  String toString() => message;
}

class ApiRequestException implements Exception {
  const ApiRequestException(this.message);

  final String message;

  @override
  String toString() => message;
}

class RestApiClient {
  RestApiClient(this._tokenStore);

  final SessionTokenStore _tokenStore;
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL', defaultValue: 'http://16.178.90.101/api/v1',
  );
  final http.Client _client = http.Client();
  String? _accessToken;
  String? _refreshToken;
  Future<void>? _refreshing;
  bool get hasSession => _accessToken != null;
  String? get refreshToken => _refreshToken;

  Future<void> setTokens(Map<String, dynamic> data) async {
    final access = data['accessToken'];
    final refresh = data['refreshToken'];

    if (access is! String || access.isEmpty ||
        refresh is! String || refresh.isEmpty) {
      throw const FormatException('인증 응답에 토큰이 없습니다.');
    }

    await _tokenStore.saveRefreshToken(refresh);
    _accessToken = access;
    _refreshToken = refresh;
  }

  Future<bool> restoreTokens() async {
    final storedToken = await _tokenStore.readRefreshToken();
    if (storedToken == null || storedToken.isEmpty) return false;

    _refreshToken = storedToken;

    try {
      await refreshSession();
      return hasSession;
    } catch (_) {
      return false;
    }
  }

  Future<void> clearTokens() async {
    _accessToken = null;
    _refreshToken = null;
    await _tokenStore.deleteRefreshToken();
  }

  static Object? _redact(Object? value) {
    if (value is Map) {
      return value.map((key, item) {
        final field = key.toString();
        final isInquirySecretFlag =
            (field == 'secret' || field == 'isSecret') && item is bool;

        final sensitive = !isInquirySecretFlag && RegExp(
          r'token|password|authorization|secret|api[_-]?key|paymentkey|cardnumber|email|phone|address|^code$|^state$',
          caseSensitive: false,
        ).hasMatch(field);

        return MapEntry(field, sensitive ? '***' : _redact(item));
      });
    }
    if (value is List) return value.map(_redact).toList();
    return value;
  }

  static void _log(String label, Object? data) {
    if (!kDebugMode) return;
    final content = data is String ? data : const JsonEncoder.withIndent('  ').convert(_redact(data));
    for (var i = 0; i < content.length; i += 900) {
      final end = i + 900 < content.length ? i + 900 : content.length;
      debugPrintSynchronously('$label ${content.substring(i, end)}');
    }
  }

  Future<Map<String, dynamic>> get(String path, {Map<String, String>? queryParameters}) =>
      request('GET', path, queryParameters: queryParameters);
  Future<Map<String, dynamic>> post(String path, Map<String, dynamic> body) =>
      request('POST', path, body: body);
  Future<Map<String, dynamic>> patch(String path, Map<String, dynamic> body) =>
      request('PATCH', path, body: body);
  Future<Map<String, dynamic>> delete(String path) => request('DELETE', path);

  Future<Map<String, dynamic>> request(String method, String path, {
    Map<String, String>? queryParameters,
    Map<String, dynamic>? body,
    Map<String, String>? additionalHeaders,
    bool authenticated = false,
    bool retry = true,
  }) async {
    final uri = Uri.parse('${baseUrl.replaceFirst(RegExp(r"/$"), "")}$path')
        .replace(queryParameters: queryParameters);
    if (authenticated && _accessToken == null) {
      _log('❌ [API AUTH ERROR] $method ${uri.path}', {
        'reason': 'Access Token 없음',
      });
      throw ApiHttpException(401, '로그인이 필요합니다.');
    }
    final headers = <String, String>{
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json',
      if (authenticated) 'Authorization': 'Bearer $_accessToken',
      if (additionalHeaders != null) ...additionalHeaders,
    };
    final watch = Stopwatch()..start();
    // 인증번호 및 OAuth 인가 코드는 디버그 로그에 남기지 않는다.
    final safeBody = body == null
        ? null
        : {...body, if (body.containsKey('code')) 'code': '***'};

    _log('🌐 [API REQUEST] $method ${uri.path}', {
      'url': '${uri.origin}${uri.path}',
      'query': uri.queryParameters,
      'body': safeBody,
      'authenticated': authenticated,
      if (additionalHeaders?['Idempotency-Key'] != null)
        'idempotencyKey': additionalHeaders?['Idempotency-Key'],
    });
    try {
      final req = http.Request(method, uri)..headers.addAll(headers);
      if (body != null) req.body = jsonEncode(body);
      final streamed = await _client.send(req).timeout(const Duration(seconds: 15));
      final response = await http.Response.fromStream(streamed);

      _log('🔎 [API RESPONSE ID] $method ${uri.path}', {
        'httpStatus': response.statusCode,
        'x-id': response.headers['x-id'],
        'x-request-id': response.headers['x-request-id'],
        'x-trace-id': response.headers['x-trace-id'],
        'receivedAt': DateTime.now().toIso8601String(),
      });

      Object? decoded;

      try {
        if (response.bodyBytes.isNotEmpty) {
          decoded = jsonDecode(utf8.decode(response.bodyBytes));
        }
      } catch (error) {
        _log('❌ [API JSON ERROR] $method ${uri.path}', {
          'httpStatus': response.statusCode,
          'contentType': response.headers['content-type'],
          'bodyLength': response.bodyBytes.length,
          'reason': error.toString(),
        });
        rethrow;
      }
      _log('📥 [API RESPONSE] $method HTTP ${response.statusCode} (${watch.elapsedMilliseconds}ms)', decoded);

      if (additionalHeaders?['Idempotency-Key'] != null) {
        final data = decoded is Map ? decoded['data'] : null;

        _log('🔑 [IDEMPOTENCY RESULT] $method ${uri.path}', {
          'idempotencyKey': additionalHeaders?['Idempotency-Key'],
          'httpStatus': response.statusCode,
          'responseId': data is Map
              ? data['id'] ?? data['orderNumber']
              : null,
        });
      }

      if (response.statusCode == 401 && authenticated && retry && _refreshToken != null) {
        _log('🔄 [API TOKEN REFRESH] $method ${uri.path}', {
          'reason': 'HTTP 401',
          'action': 'Refresh Token으로 재발급 요청',
        });
        await refreshSession();
        return request(method, path, queryParameters: queryParameters, body: body,
            additionalHeaders: additionalHeaders,
            authenticated: authenticated, retry: false);
      }
      if (decoded is! Map<String, dynamic>) {
        _log('❌ [API FORMAT ERROR] $method ${uri.path}', {
          'httpStatus': response.statusCode,
          'responseType': decoded.runtimeType.toString(),
          'reason': 'API 응답이 JSON 객체가 아닙니다.',
        });

        throw const FormatException('API 응답이 JSON 객체가 아닙니다.');
      }

      if (response.statusCode < 200 ||
          response.statusCode >= 300 ||
          decoded['success'] != true) {
        final error = decoded['error'];
        final errorMap = error is Map ? error : null;

        _log('❌ [API HTTP ERROR] $method ${uri.path}', {
          'httpStatus': response.statusCode,
          'errorCode': errorMap?['code'],
          'message': errorMap?['message'],
          'fieldErrors': errorMap?['fieldErrors'],
          'traceId': decoded['traceId'],
          'requestBody': safeBody,
          'elapsedMs': watch.elapsedMilliseconds,
        });

        final serverMessage = errorMap?['message'];
        final hasMessage = serverMessage is String &&
            serverMessage.trim().isNotEmpty &&
            !RegExp(
              r'\b(?:API|HTTP|HTTPS|JSON|Exception|SQL|CORS)\b|서버|토큰|Client Key',
              caseSensitive: false,
            ).hasMatch(serverMessage);

        final message = switch (response.statusCode) {
          400 => hasMessage
              ? serverMessage.toString()
              : '입력한 정보를 다시 확인해주세요.',
          401 => hasMessage
              ? serverMessage.toString()
              : '로그인 정보를 확인해주세요.',
          403 => '해당 기능에 접근할 권한이 없습니다.',
          404 => '요청하신 정보를 찾을 수 없습니다.',
          409 => hasMessage
              ? serverMessage.toString()
              : '이미 처리된 요청이거나 정보가 변경되었습니다.',
          422 => hasMessage
              ? serverMessage.toString()
              : '입력한 항목을 다시 확인해주세요.',
          423 => path == '/auth/login'
              ? '로그인 실패 횟수 초과로 계정이 일시적으로 잠겼습니다. 15분 후 다시 시도해주세요.'
              : '현재 이용이 제한되어 있습니다. 잠시 후 다시 시도해주세요.',
          429 => '요청이 너무 많습니다. 잠시 후 다시 시도해주세요.',
          >= 500 => '일시적인 오류가 발생했습니다. 잠시 후 다시 시도해주세요.',
          _ => '요청을 처리하지 못했습니다. 다시 시도해주세요.',
        };

        throw ApiHttpException(
          response.statusCode,
          message,
          code: errorMap?['code'] as String?,
        );
      }
      _log('✅ [API SUCCESS] $method', uri.path);
      return decoded;
    } catch (error, stack) {
      if (kDebugMode) {
        debugPrintSynchronously(
          '❌ [API ERROR TYPE] ${error.runtimeType}',
        );

        debugPrintSynchronously(
          '❌ [API ERROR MESSAGE] $error',
        );
      }

      _log('❌ [API ERROR] $method ${uri.path}', {
        'errorType': error.runtimeType.toString(),
        'message': error.toString(),
        'elapsedMs': watch.elapsedMilliseconds,
      });

      if (kDebugMode) {
        debugPrintStack(stackTrace: stack);
      }

      if (error is http.ClientException || error is TimeoutException) {
        Error.throwWithStackTrace(
          const ApiRequestException('연결이 원활하지 않습니다. 잠시 후 다시 시도해주세요.'),
          stack,
        );
      }

      if (error is FormatException) {
        Error.throwWithStackTrace(
          const ApiRequestException('요청한 정보를 확인할 수 없습니다. 다시 시도해주세요.'),
          stack,
        );
      }

      rethrow;
    } finally {
      watch.stop();
    }
  }

  Future<void> refreshSession() =>
      _refreshing ??= _doRefresh().whenComplete(() => _refreshing = null);

  Future<void> _doRefresh() async {
    final token = _refreshToken;
    if (token == null) throw const ApiRequestException('다시 로그인해주세요.');

    try {
      final result = await post('/auth/refresh', {'refreshToken': token});
      await setTokens(Map<String, dynamic>.from(result['data'] as Map));
    } on ApiHttpException catch (error) {
      if (error.statusCode == 400 ||
          error.statusCode == 401 ||
          error.statusCode == 403) {
        await clearTokens();
      }
      rethrow;
    }
  }
}
