import 'package:deux_lapins/app/di/providers.dart';
import 'package:deux_lapins/core/network/customer_error.dart';
import 'package:deux_lapins/features/auth/domain/models/email_signup_details.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum EmailSignupStep { signup, verification, completed }

class EmailSignupState {
  const EmailSignupState({
    this.step = EmailSignupStep.signup,
    this.email = '',
    this.loading = false,
    this.errorMessage,
    this.infoMessage,
  });

  final EmailSignupStep step;
  final String email;
  final bool loading;
  final String? errorMessage;
  final String? infoMessage;
}

class EmailSignupViewModel extends Notifier<EmailSignupState> {
  @override
  EmailSignupState build() => const EmailSignupState();

  void startVerification(String email) {
    if (state.loading) return;
    state = EmailSignupState(
      step: EmailSignupStep.verification,
      email: email,
      infoMessage: '메일로 받은 6자리 인증 코드를 입력해주세요.',
    );
  }

  void backToSignup() {
    if (state.loading) return;
    state = const EmailSignupState();
  }

  Future<bool> signup(EmailSignupDetails details) async {
    if (state.loading) return false;
    state = const EmailSignupState(loading: true);
    try {
      final verificationRequired =
      await ref.read(emailAuthRepositoryProvider).signup(details);
      state = EmailSignupState(
        step: verificationRequired
            ? EmailSignupStep.verification
            : EmailSignupStep.completed,
        email: details.email,
        infoMessage: verificationRequired
            ? '회원가입 요청이 완료됐습니다. 이메일에서 인증 코드를 확인해주세요.'
            : '회원가입이 완료됐습니다. 이메일로 로그인해주세요.',
      );
      return true;
    } catch (error) {
      state = EmailSignupState(errorMessage: _errorMessage(error));
      return false;
    }
  }

  Future<bool> confirmCode(String code) async {
    if (state.loading || state.step != EmailSignupStep.verification) {
      return false;
    }
    final email = state.email;
    state = EmailSignupState(
      step: EmailSignupStep.verification,
      email: email,
      loading: true,
    );
    try {
      await ref.read(emailAuthRepositoryProvider).confirmEmail(email, code);
      state = EmailSignupState(
        step: EmailSignupStep.completed,
        email: email,
        infoMessage: '이메일 인증이 완료됐습니다. 이제 이메일로 로그인할 수 있습니다.',
      );
      return true;
    } catch (error) {
      state = EmailSignupState(
        step: EmailSignupStep.verification,
        email: email,
        errorMessage: _errorMessage(error),
      );
      return false;
    }
  }

  Future<void> resendCode() async {
    if (state.loading || state.step != EmailSignupStep.verification) return;
    final email = state.email;
    state = EmailSignupState(
      step: EmailSignupStep.verification,
      email: email,
      loading: true,
    );
    try {
      await ref.read(emailAuthRepositoryProvider).resendVerification(email);
      state = EmailSignupState(
        step: EmailSignupStep.verification,
        email: email,
        infoMessage: '인증 메일 재발송 요청이 처리됐습니다. '
            '60초 이내 재요청은 실제 메일이 발송되지 않을 수 있습니다.',
      );
    } catch (error) {
      state = EmailSignupState(
        step: EmailSignupStep.verification,
        email: email,
        errorMessage: _errorMessage(error),
      );
    }
  }

  String _errorMessage(Object error) {
    return CustomerError.report(
      error,
      fallback: '입력한 정보를 확인한 후 다시 시도해주세요.',
    );
  }
}

final emailSignupViewModelProvider =
NotifierProvider<EmailSignupViewModel, EmailSignupState>(
  EmailSignupViewModel.new,
);