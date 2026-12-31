import 'package:deux_lapins/app/app_routes.dart';
import 'package:deux_lapins/core/network/customer_error.dart';
import 'package:deux_lapins/shared/widgets/app_notice.dart';
import 'package:deux_lapins/app/di/providers.dart';
import 'package:deux_lapins/core/theme/app_theme.dart';
import 'package:deux_lapins/core/theme/app_typography.dart';
import 'package:deux_lapins/features/auth/presentation/viewmodels/auth_view_model.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class LoginPage extends ConsumerWidget {
  const LoginPage({
    super.key,
    this.embedded = false,
    this.eyebrow = 'ACCOUNT  /  DEUX LAPINS',
    this.title = 'Welcome Back',
    this.description =
    '로그인하고 주문 내역, 위시리스트, 배송지와\n회원 정보를 한곳에서 관리해보세요.',
    this.actionLabel = '카카오로 계속하기',
    this.showRecentlyViewed = false,
  });

  final bool showRecentlyViewed;
  final bool embedded;
  final String eyebrow;
  final String title;
  final String description;
  final String actionLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authViewModelProvider);
    final config = ref.watch(kakaoConfigProvider);
    final mobile = MediaQuery.sizeOf(context).width < 720;
    final configured = kIsWeb
        ? config.canStartWebLogin
        : config.hasNativeKey;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        mobile ? 20 : 40,
        mobile ? 36 : 64,
        mobile ? 20 : 40,
        80,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: 520,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                eyebrow,
                textAlign: TextAlign.center,
                style: AppTypography.label(
                  fontSize: 8.5,
                  letterSpacing: 1.8,
                  color: AppTheme.muted,
                ),
              ),
              const SizedBox(height: 15),
              Text(
                title,
                textAlign: TextAlign.center,
                style: AppTypography.serif(
                  fontSize: mobile ? 46 : 64,
                  height: 0.92,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                description,
                textAlign: TextAlign.center,
                style: AppTypography.body(
                  fontSize: 12,
                  height: 1.7,
                  color: AppTheme.muted,
                ),
              ),
              if (showRecentlyViewed) ...[
                const SizedBox(height: 16),
                Center(
                  child: TextButton.icon(
                    onPressed: () => context.go(
                      AppRoutePath.recentlyViewed,
                    ),
                    style: TextButton.styleFrom(
                      foregroundColor: AppTheme.muted,
                      minimumSize: const Size(44, 44),
                      textStyle: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        letterSpacing: 0,
                      ),
                    ),
                    icon: const Icon(
                      Icons.history,
                      size: 17,
                    ),
                    label: const Text(
                      '로그인 없이 최근 본 상품 보기',
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 34),
              const Divider(height: 1),
              const SizedBox(height: 34),
              SizedBox(
                height: 54,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFFEE500),
                    foregroundColor: const Color(0xFF191919),
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.zero,
                    ),
                    elevation: 0,
                  ),
                  onPressed: !configured || auth.loading
                      ? null
                      : () async {
                          final success = await ref
                              .read(authViewModelProvider.notifier)
                              .signInWithKakao();

                          if (success && context.mounted) {
                            context.go(AppRoutePath.account);
                          }
                        },
                  child: auth.loading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 1.6,
                            color: Color(0xFF191919),
                          ),
                        )
                      : Text(
                    actionLabel,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              const _EmailLoginForm(),
              const SizedBox(height: 14),
              Center(
                child: TextButton(
                  onPressed: auth.loading
                      ? null
                      : () => context.go(AppRoutePath.join),
                  child: const Text('계정이 없으신가요?  이메일 회원가입'),
                ),
              ),
              if (!configured) ...[
                const SizedBox(height: 16),
                Text(
                  '카카오 로그인 설정 파일을 확인해주세요.',
                  textAlign: TextAlign.center,
                  style: AppTypography.body(
                    fontSize: 11,
                    color: AppTheme.muted,
                  ),
                ),
              ],
              if (auth.errorMessage != null) ...[
                const SizedBox(height: 16),
                Text(
                  auth.errorMessage!,
                  textAlign: TextAlign.center,
                  style: AppTypography.body(
                    fontSize: 11,
                    color: const Color(0xFF8E2F24),
                  ),
                ),
              ],
              const SizedBox(height: 30),
              Text(
                '이메일 회원가입 시 필수 약관 동의를 진행합니다.',
                textAlign: TextAlign.center,
                style: AppTypography.body(
                  fontSize: 10,
                  height: 1.5,
                  color: AppTheme.muted,
                ),
              ),
              if (!embedded) ...[
                const SizedBox(height: 28),
                Center(
                  child: TextButton(
                    onPressed: () => context.go(AppRoutePath.home),
                    child: const Text('쇼핑 계속하기  →'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _EmailLoginForm extends ConsumerStatefulWidget {
  const _EmailLoginForm();
  @override
  ConsumerState<_EmailLoginForm> createState() => _EmailLoginFormState();
}

class _EmailLoginFormState extends ConsumerState<_EmailLoginForm> {
  final _email = TextEditingController();
  final _password = TextEditingController();

  bool _rememberEmail = false;
  bool _rememberLoading = true;

  @override
  void initState() {
    super.initState();
    _restoreRememberedEmail();
  }

  Future<void> _restoreRememberedEmail() async {
    try {
      final email = await ref
          .read(authViewModelProvider.notifier)
          .loadRememberedEmail();

      if (!mounted) return;

      setState(() {
        if (email != null && email.isNotEmpty) {
          if (_email.text.isEmpty) {
            _email.text = email;
          }

          _rememberEmail = true;
        }
      });
    } catch (_) {
      debugPrint('[AUTH] 저장된 이메일 불러오기 실패');
    } finally {
      if (mounted) {
        setState(() {
          _rememberLoading = false;
        });
      }
    }
  }

  Future<void> _changeRememberEmail(bool? value) async {
    if (value == null ||
        _rememberLoading ||
        ref.read(authViewModelProvider).loading) {
      return;
    }

    if (value) {
      setState(() {
        _rememberEmail = true;
      });

      return;
    }

    setState(() {
      _rememberLoading = true;
    });

    try {
      await ref
          .read(authViewModelProvider.notifier)
          .clearRememberedEmail();

      if (!mounted) return;

      setState(() {
        _rememberEmail = false;
      });
    } catch (_) {
      if (!mounted) return;

      AppNotice.failure('저장된 이메일을 삭제하지 못했습니다.');
    } finally {
      if (mounted) {
        setState(() {
          _rememberLoading = false;
        });
      }
    }
  }

  Future<void> _resetPassword() async {
    final email = TextEditingController(text: _email.text.trim());
    final code = TextEditingController();
    final password = TextEditingController();

    var codeRequested = false;
    var requesting = false;
    String? errorMessage;
    String? infoMessage;

    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, update) => AlertDialog(
            title: const Text('비밀번호 재설정'),
            content: SizedBox(
              width: 390,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: email,
                      style: const TextStyle(fontFamily: 'NotoSansKR'),
                      readOnly: codeRequested,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(labelText: '가입 이메일'),
                    ),
                    if (codeRequested) ...[
                      const SizedBox(height: 12),
                      TextField(
                        controller: code,
                        style: const TextStyle(fontFamily: 'NotoSansKR'),
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: '6자리 인증번호'),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: password,
                        style: const TextStyle(fontFamily: 'NotoSansKR'),
                        obscureText: true,
                        decoration: const InputDecoration(labelText: '새 비밀번호 (8~72자)'),
                      ),
                    ],
                    if (infoMessage != null) ...[
                      const SizedBox(height: 12),
                      Text(infoMessage!, style: const TextStyle(fontSize: 12)),
                    ],
                    if (errorMessage != null) ...[
                      const SizedBox(height: 12),
                      Text(errorMessage!,
                          style: const TextStyle(color: Colors.red, fontSize: 12)),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: requesting ? null : () => Navigator.pop(dialogContext),
                child: const Text('닫기'),
              ),
              FilledButton(
                onPressed: requesting ? null : () async {
                  final address = email.text.trim();

                  if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(address)) {
                    update(() => errorMessage = '올바른 이메일 주소를 입력해주세요.');
                    return;
                  }

                  if (codeRequested &&
                      (!RegExp(r'^[0-9]{6}$').hasMatch(code.text.trim()) ||
                          !RegExp(r'^[\x20-\x7E]{8,72}$').hasMatch(password.text))) {
                    update(() => errorMessage = '인증번호 6자리와 새 비밀번호 8~72자를 확인해주세요.');
                    return;
                  }

                  update(() {
                    requesting = true;
                    errorMessage = null;
                  });

                  try {
                    final repository = ref.read(emailAuthRepositoryProvider);

                    if (!codeRequested) {
                      await repository.requestPasswordReset(address);
                      if (!dialogContext.mounted) return;

                      update(() {
                        codeRequested = true;
                        requesting = false;
                        infoMessage = '계정이 존재하면 인증번호가 발송됩니다. 메일함을 확인해주세요.';
                      });
                    } else {
                      await repository.confirmPasswordReset(
                        address, code.text.trim(), password.text,
                      );

                      if (!dialogContext.mounted) return;
                      Navigator.pop(dialogContext);

                      if (mounted) {
                        AppNotice.success('비밀번호가 변경되었습니다. 다시 로그인해주세요.');
                      }
                    }
                  } catch (error) {
                    if (dialogContext.mounted) {
                      update(() {
                        requesting = false;
                        errorMessage = CustomerError.report(
                          error,
                          fallback: '비밀번호를 변경하지 못했습니다. 다시 시도해주세요.',
                        );
                      });
                    }
                  }
                },
                child: Text(codeRequested ? '비밀번호 변경' : '인증번호 요청'),
              ),
            ],
          ),
        ),
      );
    } finally {
      email.dispose();
      code.dispose();
      password.dispose();
    }
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authViewModelProvider);

    final loading =
        auth.loading || auth.initializing || _rememberLoading;

    return AutofillGroup(
      onDisposeAction: AutofillContextAction.cancel,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _email,
            style: const TextStyle(fontFamily: 'NotoSansKR'),
            readOnly: loading,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autocorrect: false,
            enableSuggestions: false,
            autofillHints: const [
              AutofillHints.username,
              AutofillHints.email,
            ],
            decoration: const InputDecoration(
              labelText: '이메일',
            ),
          ),

          const SizedBox(height: 12),

          TextField(
            controller: _password,
            style: const TextStyle(fontFamily: 'NotoSansKR'),
            readOnly: loading,
            obscureText: true,
            autocorrect: false,
            enableSuggestions: false,
            textInputAction: TextInputAction.done,
            autofillHints: const [
              AutofillHints.password,
            ],
            decoration: const InputDecoration(
              labelText: '비밀번호',
            ),
            onSubmitted: (_) => _login(),
          ),

          const SizedBox(height: 10),

          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 36,
                    height: 44,
                    child: Checkbox(
                      value: _rememberEmail,
                      activeColor: AppTheme.darkBrown,
                      checkColor: AppTheme.background,
                      side: const BorderSide(
                        color: AppTheme.muted,
                        width: 1,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius:
                        BorderRadius.circular(2),
                      ),
                      visualDensity: VisualDensity.compact,
                      onChanged: loading
                          ? null
                          : _changeRememberEmail,
                    ),
                  ),
                  TextButton(
                    onPressed: loading
                        ? null
                        : () => _changeRememberEmail(
                      !_rememberEmail,
                    ),
                    style: TextButton.styleFrom(
                      foregroundColor: AppTheme.text,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                      ),
                      minimumSize: const Size(0, 44),
                      textStyle: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        letterSpacing: 0,
                      ),
                    ),
                    child: const Text('이메일 기억하기'),
                  ),
                ],
              ),

              TextButton(
                onPressed: loading ? null : _resetPassword,
                style: TextButton.styleFrom(
                  foregroundColor: AppTheme.muted,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                  ),
                  minimumSize: const Size(0, 44),
                  textStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                    letterSpacing: 0,
                  ),
                ),
                child: const Text('비밀번호를 잊으셨나요?'),
              ),
            ],
          ),

          const SizedBox(height: 14),

          OutlinedButton(
            onPressed: loading ? null : _login,
            child: const Text('이메일로 로그인'),
          ),
        ],
      ),
    );
  }

  Future<void> _login() async {
    final auth = ref.read(authViewModelProvider);

    if (auth.loading ||
        auth.initializing ||
        _rememberLoading) {
      return;
    }

    final ok = await ref
        .read(authViewModelProvider.notifier)
        .signInWithEmail(
      _email.text.trim(),
      _password.text,
      rememberEmail: _rememberEmail,
    );

    if (!ok || !mounted) return;

    TextInput.finishAutofillContext(
      shouldSave: true,
    );

    context.go(AppRoutePath.account);
  }
}
