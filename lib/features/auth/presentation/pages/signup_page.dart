import 'package:deux_lapins/app/app_routes.dart';
import 'package:deux_lapins/core/theme/app_theme.dart';
import 'package:deux_lapins/core/theme/app_typography.dart';
import 'package:deux_lapins/features/auth/domain/models/email_signup_details.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/models/email_signup_view_model.dart';

class SignupPage extends ConsumerStatefulWidget {
  const SignupPage({super.key});

  @override
  ConsumerState<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends ConsumerState<SignupPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  final _name = TextEditingController();
  final _nickname = TextEditingController();
  final _phone = TextEditingController();
  final _code = TextEditingController();

  bool _terms = false;
  bool _privacy = false;
  bool _age = false;
  bool _marketingSms = false;
  bool _marketingEmail = false;
  bool _showConsentError = false;
  String? _codeError;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    _name.dispose();
    _nickname.dispose();
    _phone.dispose();
    _code.dispose();
    super.dispose();
  }

  bool _emailIsValid(String email) =>
      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email) &&
          email.length <= 255;

  String? _passwordValidation(String? value) {
    final password = value ?? '';
    if (!RegExp(r'^[\x20-\x7E]{8,72}$').hasMatch(password)) {
      return '비밀번호는 영문·숫자·특수문자로 된 8~72자여야 합니다.';
    }
    if (!RegExp(r'[A-Za-z]').hasMatch(password) ||
        !RegExp(r'[0-9]').hasMatch(password) ||
        !RegExp(r'[^A-Za-z0-9\s]').hasMatch(password)) {
      return '영문, 숫자, 특수문자를 각각 하나 이상 포함해주세요.';
    }
    return null;
  }

  Future<void> _signup() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    if (!_terms || !_privacy || !_age) {
      setState(() => _showConsentError = true);
      return;
    }
    setState(() => _showConsentError = false);

    final details = EmailSignupDetails(
      email: _email.text.trim(),
      password: _password.text,
      name: _name.text.trim().isEmpty ? null : _name.text.trim(),
      nickname: _nickname.text.trim().isEmpty ? null : _nickname.text.trim(),
      phone: _phone.text.trim().isEmpty ? null : _phone.text.trim(),
      marketingSms: _marketingSms,
      marketingEmail: _marketingEmail,
    );
    final success = await ref.read(emailSignupViewModelProvider.notifier)
        .signup(details);
    if (success && mounted) {
      _password.clear();
      _confirmPassword.clear();
      setState(() => _codeError = null);
    }
  }

  Future<void> _verify() async {
    final code = _code.text.trim();
    if (!RegExp(r'^[0-9]{6}$').hasMatch(code)) {
      setState(() => _codeError = '인증 코드는 숫자 6자리입니다.');
      return;
    }
    setState(() => _codeError = null);
    final success = await ref.read(emailSignupViewModelProvider.notifier)
        .confirmCode(code);
    if (success && mounted) _code.clear();
  }

  void _verifyExisting() {
    final email = _email.text.trim();
    if (!_emailIsValid(email)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('인증할 이메일 주소를 먼저 정확히 입력해주세요.')),
      );
      return;
    }
    setState(() => _codeError = null);
    ref.read(emailSignupViewModelProvider.notifier).startVerification(email);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(emailSignupViewModelProvider);
    final mobile = MediaQuery.sizeOf(context).width < 720;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        mobile ? 20 : 40,
        mobile ? 36 : 64,
        mobile ? 20 : 40,
        80,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'ACCOUNT  /  DEUX LAPINS',
                textAlign: TextAlign.center,
                style: AppTypography.label(
                  fontSize: 8.5,
                  letterSpacing: 1.8,
                  color: AppTheme.muted,
                ),
              ),
              const SizedBox(height: 15),
              Text(
                state.step == EmailSignupStep.signup
                    ? 'Create Account'
                    : state.step == EmailSignupStep.verification
                    ? 'Verify Email'
                    : 'Welcome',
                textAlign: TextAlign.center,
                style: AppTypography.serif(
                  fontSize: mobile ? 46 : 64,
                  height: 0.92,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                state.step == EmailSignupStep.signup
                    ? '이메일로 가입하고 주문 및 위시리스트 서비스를 이용하세요.'
                    : state.step == EmailSignupStep.verification
                    ? '${state.email}\n메일로 받은 인증 코드를 입력해주세요.'
                    : '이메일 계정 설정을 완료했습니다.',
                textAlign: TextAlign.center,
                style: AppTypography.body(
                  fontSize: 12,
                  height: 1.7,
                  color: AppTheme.muted,
                ),
              ),
              const SizedBox(height: 34),
              const Divider(height: 1),
              const SizedBox(height: 28),
              if (state.step == EmailSignupStep.signup) _signupForm(state),
              if (state.step == EmailSignupStep.verification)
                _verificationForm(state),
              if (state.step == EmailSignupStep.completed)
                _completeForm(),
              if (state.errorMessage != null) ...[
                const SizedBox(height: 16),
                Text(
                  state.errorMessage!,
                  textAlign: TextAlign.center,
                  style: AppTypography.body(
                    fontSize: 12,
                    color: const Color(0xFF8E2F24),
                  ),
                ),
              ],
              if (state.infoMessage != null) ...[
                const SizedBox(height: 16),
                Text(
                  state.infoMessage!,
                  textAlign: TextAlign.center,
                  style: AppTypography.body(fontSize: 12),
                ),
              ],
              const SizedBox(height: 22),
              Center(
                child: TextButton(
                  onPressed: state.loading
                      ? null
                      : () => context.go(AppRoutePath.login),
                  child: const Text('이미 계정이 있으신가요?  로그인'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _signupForm(EmailSignupState state) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _email,
            style: const TextStyle(fontFamily: 'NotoSansKR'),
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            maxLength: 255,
            decoration: const InputDecoration(labelText: '이메일 *'),
            validator: (value) => _emailIsValid(value?.trim() ?? '')
                ? null
                : '올바른 이메일 주소를 입력해주세요.',
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: _password,
            style: const TextStyle(fontFamily: 'NotoSansKR'),
            obscureText: true,
            autofillHints: const [AutofillHints.newPassword],
            decoration: const InputDecoration(
              labelText: '비밀번호 *',
              helperText: '영문·숫자·특수문자 포함 8~72자',
            ),
            validator: _passwordValidation,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _confirmPassword,
            style: const TextStyle(fontFamily: 'NotoSansKR'),
            obscureText: true,
            decoration: const InputDecoration(labelText: '비밀번호 확인 *'),
            validator: (value) => value == _password.text
                ? null
                : '비밀번호가 일치하지 않습니다.',
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _name,
            style: const TextStyle(fontFamily: 'NotoSansKR'),
            maxLength: 50,
            decoration: const InputDecoration(labelText: '이름 (선택)'),
          ),
          TextFormField(
            controller: _nickname,
            style: const TextStyle(fontFamily: 'NotoSansKR'),
            maxLength: 50,
            decoration: const InputDecoration(labelText: '닉네임 (선택)'),
          ),
          TextFormField(
            controller: _phone,
            style: const TextStyle(fontFamily: 'NotoSansKR'),
            keyboardType: TextInputType.phone,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            maxLength: 20,
            decoration: const InputDecoration(
              labelText: '전화번호 (선택)',
              helperText: '하이픈 없이 숫자만',
            ),
            validator: (value) {
              if (value == null || value.isEmpty) return null;
              return RegExp(r'^[0-9]{9,20}$').hasMatch(value)
                  ? null
                  : '전화번호는 숫자 9~20자리여야 합니다.';
            },
          ),
          const SizedBox(height: 14),
          const Text('약관 동의', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: _terms,
            title: const Text('[필수] 서비스 이용약관 동의'),
            onChanged: state.loading
                ? null
                : (value) => setState(() => _terms = value ?? false),
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: _privacy,
            title: const Text('[필수] 개인정보 수집·이용 동의'),
            onChanged: state.loading
                ? null
                : (value) => setState(() => _privacy = value ?? false),
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: _age,
            title: const Text('[필수] 만 14세 이상입니다'),
            onChanged: state.loading
                ? null
                : (value) => setState(() => _age = value ?? false),
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: _marketingSms,
            title: const Text('[선택] 마케팅 SMS 수신 동의'),
            onChanged: state.loading
                ? null
                : (value) => setState(() => _marketingSms = value ?? false),
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: _marketingEmail,
            title: const Text('[선택] 마케팅 이메일 수신 동의'),
            onChanged: state.loading
                ? null
                : (value) => setState(() => _marketingEmail = value ?? false),
          ),
          if (_showConsentError)
            const Text(
              '필수 약관 3개에 동의해야 가입할 수 있습니다.',
              style: TextStyle(color: Color(0xFF8E2F24), fontSize: 12),
            ),
          const SizedBox(height: 18),
          SizedBox(
            height: 50,
            child: FilledButton(
              onPressed: state.loading ? null : _signup,
              child: state.loading
                  ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 1.6),
              )
                  : const Text('이메일로 회원가입'),
            ),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: state.loading ? null : _verifyExisting,
            child: const Text('가입했지만 인증하지 못했나요? 이메일 인증하기'),
          ),
        ],
      ),
    );
  }

  Widget _verificationForm(EmailSignupState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _code,
          style: const TextStyle(fontFamily: 'NotoSansKR'),
          enabled: !state.loading,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(6),
          ],
          decoration: InputDecoration(
            labelText: '이메일 인증 코드 (6자리)',
            errorText: _codeError,
          ),
          onSubmitted: (_) => _verify(),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 50,
          child: FilledButton(
            onPressed: state.loading ? null : _verify,
            child: state.loading
                ? const SizedBox(
              height: 18,
              width: 18,
              child: CircularProgressIndicator(strokeWidth: 1.6),
            )
                : const Text('인증 완료하기'),
          ),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: state.loading
              ? null
              : () => ref.read(emailSignupViewModelProvider.notifier)
              .resendCode(),
          child: const Text('인증 메일 재발송'),
        ),
        TextButton(
          onPressed: state.loading
              ? null
              : () => ref.read(emailSignupViewModelProvider.notifier)
              .backToSignup(),
          child: const Text('이메일 주소 다시 입력'),
        ),
      ],
    );
  }

  Widget _completeForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Icon(Icons.check_circle_outline, size: 48),
        const SizedBox(height: 20),
        SizedBox(
          height: 50,
          child: FilledButton(
            onPressed: () => context.go(AppRoutePath.login),
            child: const Text('이메일로 로그인하기'),
          ),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => ref.read(emailSignupViewModelProvider.notifier)
              .backToSignup(),
          child: const Text('다른 이메일로 회원가입'),
        ),
      ],
    );
  }
}