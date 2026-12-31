import 'package:deux_lapins/app/di/providers.dart';
import 'package:deux_lapins/core/network/customer_error.dart';
import 'package:deux_lapins/features/auth/domain/models/auth_user.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AuthState {
  const AuthState({
    this.user,
    this.initializing = true,
    this.loading = false,
    this.errorMessage,
  });

  final AuthUser? user;
  final bool initializing;
  final bool loading;
  final String? errorMessage;

  bool get isLoggedIn => user != null;

  AuthState copyWith({
    AuthUser? user,
    bool clearUser = false,
    bool? initializing,
    bool? loading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AuthState(
      user: clearUser ? null : user ?? this.user,
      initializing: initializing ?? this.initializing,
      loading: loading ?? this.loading,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}

class AuthViewModel extends Notifier<AuthState> {
  int _authVersion = 0;

  @override
  AuthState build() {
    ref.onDispose(() {
      _authVersion++;
    });

    if (kIsWeb && Uri.base.path == '/auth/kakao/callback') {
      return const AuthState(initializing: false);
    }

    Future<void>.microtask(_restoreSession);
    return const AuthState();
  }

  Future<void> _restoreSession() async {
    final version = ++_authVersion;
    try {
      final user =
          await ref.read(emailAuthRepositoryProvider).restoreSession() ??
              await ref.read(authRepositoryProvider).restoreSession();
      if (version != _authVersion) return;

      state = state.copyWith(
        user: user,
        clearUser: user == null,
        initializing: false,
        clearError: true,
      );
    } catch (_) {
      if (version != _authVersion) return;
      state = state.copyWith(
        clearUser: true,
        initializing: false,
      );
    }
  }

  Future<bool> signInWithKakao() async {
    if (state.loading) {
      return false;
    }

    ++_authVersion;
    state = state.copyWith(
      loading: true,
      clearError: true,
    );

    try {
      final user = await ref.read(authRepositoryProvider).signInWithKakao();

      if (user == null) {
        state = state.copyWith(
          loading: false,
        );
        return false;
      }

      state = state.copyWith(
        user: user,
        initializing: false,
        loading: false,
        clearError: true,
      );

      return true;
    } catch (error) {
      state = state.copyWith(
        loading: false,
        errorMessage: _messageFor(error),
      );
      return false;
    }
  }

  Future<bool> completeWebKakaoLogin(String code) async {
    if (state.loading) return false;

    ++_authVersion;
    state = state.copyWith(
      loading: true,
      clearError: true,
    );

    try {
      final user = await ref
          .read(authRepositoryProvider)
          .completeWebKakaoLogin(code);

      if (user == null) {
        throw StateError('카카오 사용자 정보를 확인할 수 없습니다.');
      }

      state = state.copyWith(
        user: user,
        initializing: false,
        loading: false,
        clearError: true,
      );

      return true;
    } catch (error) {
      state = state.copyWith(
        loading: false,
        errorMessage: _messageFor(error),
      );
      return false;
    }
  }

  Future<String?> loadRememberedEmail() {
    return ref.read(rememberedEmailRepositoryProvider).load();
  }

  Future<void> clearRememberedEmail() {
    return ref.read(rememberedEmailRepositoryProvider).clear();
  }

  Future<bool> signInWithEmail(
      String email,
      String password, {
        bool rememberEmail = false,
      }) async {
    if (state.loading || state.initializing) return false;

    final version = ++_authVersion;

    state = state.copyWith(
      loading: true,
      clearError: true,
    );

    try {
      final user = await ref
          .read(emailAuthRepositoryProvider)
          .login(email, password);

      if (version != _authVersion) return false;

      try {
        final repository = ref.read(
          rememberedEmailRepositoryProvider,
        );

        if (rememberEmail) {
          await repository.save(email);
        } else {
          await repository.clear();
        }
      } catch (_) {
        debugPrint('[AUTH] 이메일 기억하기 저장 처리 실패');
      }

      if (version != _authVersion) return false;

      state = state.copyWith(
        user: user,
        initializing: false,
        loading: false,
        clearError: true,
      );

      return true;
    } catch (error) {
      if (version == _authVersion) {
        if (kDebugMode) {
          debugPrint('[AUTH] 이메일 로그인 실패: $error');
        }

        state = state.copyWith(
          loading: false,
          errorMessage: CustomerError.report(
            error,
            fallback: '로그인 중 오류가 발생했습니다. 다시 시도해주세요.',
          ),
        );
      }

      return false;
    }
  }

  Future<void> signOut() async {
    if (state.loading) {
      return;
    }

    final version = ++_authVersion;

    state = state.copyWith(
      loading: true,
      clearError: true,
    );

    try {
      if (ref.read(restApiClientProvider).hasSession) {
        await ref.read(emailAuthRepositoryProvider).logout();
      } else {
        await ref.read(authRepositoryProvider).signOut();
      }

      if (version != _authVersion) return;

      state = const AuthState(
        initializing: false,
      );
    } catch (error) {
      if (version != _authVersion) return;

      state = state.copyWith(
        loading: false,
        errorMessage: CustomerError.report(
          error,
          fallback: '로그아웃하지 못했습니다. 다시 시도해주세요.',
        ),
      );

      rethrow;
    }
  }

  void clearError() {
    state = state.copyWith(
      clearError: true,
    );
  }

  String _messageFor(Object error) {
    if (kDebugMode) {
      debugPrint('[AUTH] 카카오 로그인 실패: $error');
    }

    return '카카오 로그인 중 오류가 발생했습니다. 다시 시도해주세요.';
  }
}

final authViewModelProvider =
    NotifierProvider<AuthViewModel, AuthState>(AuthViewModel.new);
