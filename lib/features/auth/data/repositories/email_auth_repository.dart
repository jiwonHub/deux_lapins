import 'package:deux_lapins/core/network/rest_api_client.dart';
import 'package:deux_lapins/features/auth/domain/models/auth_user.dart';
import 'package:deux_lapins/features/auth/domain/models/email_signup_details.dart';

import '../../domain/models/email_signup_payload_mapper.dart';

class EmailAuthRepository {
  const EmailAuthRepository(this._client);
  final RestApiClient _client;

  Future<bool> signup(EmailSignupDetails details) async {
    final response = await _client.post(
      '/auth/signup',
      EmailSignupPayloadMapper.toJson(details),
    );
    final data = response['data'];
    if (data is! Map) {
      throw const FormatException('회원가입 응답에 가입 정보가 없습니다.');
    }
    // Swagger: emailVerificationRequired. 인증이 필요한 가입은 다음 단계에서 확인한다.
    final verificationRequired = data['emailVerificationRequired'];
    if (verificationRequired is! bool) {
      throw const FormatException('회원가입 응답에 인증 필요 여부가 없습니다.');
    }
    return verificationRequired;
  }

  Future<void> confirmEmail(String email, String code) async {
    await _client.post('/auth/email-verifications/confirm', {
      'email': email,
      'code': code,
    });
  }

  Future<void> resendVerification(String email) async {
    await _client.post('/auth/email-verifications', {'email': email});
  }

  Future<void> requestPasswordReset(String email) async {
    await _client.post('/auth/password-reset', {'email': email.trim()});
  }

  Future<void> confirmPasswordReset(
      String email, String code, String newPassword,
      ) async {
    await _client.post('/auth/password-reset/confirm', {
      'email': email.trim(),
      'code': code.trim(),
      'newPassword': newPassword,
    });
  }

  Future<AuthUser?> restoreSession() async {
    try {
      if (!await _client.restoreTokens()) return null;

      final response = await _client.request(
        'GET', '/users/me', authenticated: true,
      );
      return _toAuthUser(
        Map<String, dynamic>.from(response['data'] as Map),
      );
    } catch (_) {
      return null;
    }
  }

  Future<AuthUser> login(String email, String password) async {
    final response = await _client.post('/auth/login', {
      'email': email,
      'password': password,
    });

    await _client.setTokens(
      Map<String, dynamic>.from(response['data'] as Map),
    );

    try {
      final me = await _client.request(
        'GET', '/users/me', authenticated: true,
      );

      return _toAuthUser(
        Map<String, dynamic>.from(me['data'] as Map),
        fallback: email,
      );
    } catch (_) {
      await _client.clearTokens();
      rethrow;
    }
  }

  AuthUser _toAuthUser(
      Map<String, dynamic> user, {
        String fallback = '',
      }) {
    return AuthUser(
      id: '${user['id']}',
      nickname:
      (user['nickname'] ?? user['name'] ?? fallback).toString(),
      email: user['email'] as String?,
      profileImageUrl: user['profileImageUrl'] as String?,
    );
  }

  Future<void> refresh() => _client.refreshSession();

  Future<void> logout() async {
    try {
      if (_client.hasSession) {
        await _client.request('POST', '/auth/logout', authenticated: true,
            body: {'refreshToken': _client.refreshToken});
      }
    } finally {
      await _client.clearTokens();
    }
  }
}
