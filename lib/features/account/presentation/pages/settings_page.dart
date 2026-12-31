import 'package:deux_lapins/app/di/providers.dart';
import 'package:deux_lapins/core/network/customer_error.dart';
import 'package:deux_lapins/shared/widgets/app_notice.dart';
import 'package:deux_lapins/features/auth/domain/models/email_signup_payload_mapper.dart';
import 'package:deux_lapins/features/auth/presentation/viewmodels/auth_view_model.dart';
import 'package:deux_lapins/core/theme/app_theme.dart';
import 'package:deux_lapins/core/theme/app_typography.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

final marketingAgreementsProvider =
FutureProvider.autoDispose<List<Map<String, dynamic>>>(
      (ref) async {
    final userId = ref.watch(
      authViewModelProvider.select(
            (auth) => auth.user?.id,
      ),
    );

    if (userId == null) {
      throw StateError('로그인이 필요합니다.');
    }

    final response = await ref.watch(restApiClientProvider).request(
      'GET', '/users/me/agreements', authenticated: true,
    );

    final data = response['data'] as List<dynamic>? ?? [];

    if (kDebugMode) {
      debugPrint('📋 [AGREEMENTS GET DATA] $data');

      for (final row in data) {
        if (row is Map) {
          debugPrint(
            '📋 [AGREEMENT ITEM] '
                'type=${row['agreementType']}, '
                'version=${row['version']}, '
                'isAgreed=${row['isAgreed']}, '
                'withdrawnAt=${row['withdrawnAt']}',
          );
        }
      }

      debugPrint(
        '📋 [AGREEMENT FALLBACK VERSION] '
            '${EmailSignupPayloadMapper.agreementVersion}',
      );
    }

    return data.map((row) {
      final agreement = Map<String, dynamic>.from(row as Map);
      agreement['agreed'] = agreement['isAgreed'] ?? agreement['agreed'];
      return agreement;
    }).toList(growable: false);
  },
);

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mobile = MediaQuery.sizeOf(context).width < 720;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        mobile ? 16 : 40,
        mobile ? 26 : 36,
        mobile ? 16 : 40,
        76,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'ACCOUNT  /  PREFERENCES',
              style: AppTypography.label(
                fontSize: 8.5,
                letterSpacing: 1.7,
                color: AppTheme.muted,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Settings',
              style: AppTypography.serif(
                fontSize: mobile ? 42 : 58,
                height: 0.95,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 28),
            const Divider(height: 1),
            const SizedBox(height: 24),
            const _MarketingAgreementSection(),
            const Divider(height: 42),
            Text(
              '지역 설정',
              style: AppTypography.label(
                fontSize: 9,
                letterSpacing: 1.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 18),
            const Row(
              children: [
                Expanded(child: Text('국가 / 지역')),
                Text(
                  '대한민국',
                  style: TextStyle(color: AppTheme.muted),
                ),
              ],
            ),
            const SizedBox(height: 18),
            const Row(
              children: [
                Expanded(child: Text('통화')),
                Text(
                  'KRW ₩',
                  style: TextStyle(color: AppTheme.muted),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MarketingAgreementSection extends ConsumerStatefulWidget {
  const _MarketingAgreementSection();

  @override
  ConsumerState<_MarketingAgreementSection> createState() =>
      _MarketingAgreementSectionState();
}

class _MarketingAgreementSectionState
    extends ConsumerState<_MarketingAgreementSection> {
  bool _saving = false;
  final Map<String, bool> _pendingChanges = {};
  String? _saveError;

  Future<void> _change(String type, bool agreed, String version) async {
    if (_saving) return;

    setState(() {
      _saving = true;
      _pendingChanges[type] = agreed;
      _saveError = null;
    });

    try {
      final response = await ref.read(restApiClientProvider).request(
        'POST', '/users/me/agreements',
        authenticated: true,
        body: {
          'agreementType': type,
          'version': version,
          'isAgreed': agreed,
        },
      );

      if (!mounted) return;

      final saved = response['data'];
      if (saved is Map) {
        final savedAgreed = saved['isAgreed'] ?? saved['agreed'];
        if (savedAgreed is bool && savedAgreed != agreed) {
          throw StateError('마케팅 수신 동의 변경 결과를 확인하지 못했습니다.');
        }
      }

      final updated = await ref.refresh(marketingAgreementsProvider.future);

      if (!mounted) return;

      Map<String, dynamic>? savedAgreement;
      for (final row in updated) {
        if (row['agreementType'] == type) {
          savedAgreement = row;
          break;
        }
      }

      if (savedAgreement?['agreed'] != agreed) {
        throw StateError('마케팅 수신 동의가 저장되지 않았습니다. 다시 시도해주세요.');
      }

      AppNotice.success('마케팅 수신 동의를 저장했습니다.');
    } catch (error) {
      if (!mounted) return;

      setState(() => _saveError = CustomerError.report(
        error,
        fallback: '수신 동의를 저장하지 못했습니다. 다시 시도해주세요.',
      ));

      AppNotice.failure(_saveError!);
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
          _pendingChanges.remove(type);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final result = ref.watch(marketingAgreementsProvider);
    final entries = <String, Map<String, dynamic>>{
      for (final row in result.asData?.value ?? <Map<String, dynamic>>[])
        '${row['agreementType']}': row,
    };

    Widget agreementStatus(String type, String label) {
      final entry = entries[type];

      final status = result.isLoading
          ? '조회 중'
          : result.hasError
          ? '확인 불가'
          : entry == null
          ? '동의 이력 없음'
          : entry['agreed'] == true
          ? '동의 완료'
          : '미동의 또는 철회';

      return ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(label),
        trailing: Text(
          status,
          style: const TextStyle(
            fontSize: 12,
            color: AppTheme.muted,
          ),
        ),
      );
    }

    Widget consentTile(String type, String label) {
      final entry = entries[type];
      final version = entry?['version']?.toString() ??
          EmailSignupPayloadMapper.agreementVersion;

      return SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(label),
        subtitle: const Text('선택 동의 · 언제든 철회할 수 있습니다.'),
        value: _pendingChanges[type] ?? (entry?['agreed'] == true),
        onChanged: _saving || result.isLoading || result.hasError
            ? null
            : (agreed) => _change(type, agreed, version),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('약관 동의 현황', style: AppTypography.label(
          fontSize: 9, letterSpacing: 1.5, fontWeight: FontWeight.w600,
        )),
        const SizedBox(height: 8),
        if (result.isLoading || _saving)
          const LinearProgressIndicator(minHeight: 2),
        if (result.hasError)
          Row(
            children: [
              Expanded(
                child: Text(
                  CustomerError.message(
                    result.error,
                    fallback: '약관을 불러오지 못했습니다.',
                  ),
                  style: const TextStyle(color: Colors.red),
                ),
              ),
              TextButton(
                onPressed: () => ref.invalidate(marketingAgreementsProvider),
                child: const Text('재시도'),
              ),
            ],
          ),
        if (_saveError != null)
          Text(
            _saveError!,
            style: const TextStyle(color: Colors.red),
          ),
        agreementStatus('terms', '이용약관'),
        agreementStatus('privacy', '개인정보 처리 동의'),
        agreementStatus('age_14_over', '만 14세 이상 확인'),
        const Divider(height: 36),
        Text('마케팅 수신 동의', style: AppTypography.label(
          fontSize: 9, letterSpacing: 1.5, fontWeight: FontWeight.w600,
        )),
        const SizedBox(height: 8),
        consentTile('marketing_sms', '문자(SMS) 수신 동의'),
        consentTile('marketing_email', '이메일 수신 동의'),
      ],
    );
  }
}