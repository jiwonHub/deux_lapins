import 'package:deux_lapins/app/app_routes.dart';
import 'package:deux_lapins/core/theme/app_theme.dart';
import 'package:deux_lapins/core/theme/app_typography.dart';
import 'package:deux_lapins/features/orders/presentation/widgets/account_orders_overview.dart';
import 'package:deux_lapins/features/auth/presentation/pages/login_page.dart';
import 'package:deux_lapins/features/account/presentation/viewmodels/account_view_model.dart';
import 'package:deux_lapins/features/auth/presentation/viewmodels/auth_view_model.dart';
import 'package:deux_lapins/features/products/presentation/viewmodels/catalog_view_model.dart';
import 'package:deux_lapins/features/products/presentation/viewmodels/recently_viewed_view_model.dart';
import 'package:deux_lapins/shared/utils/price_formatter.dart';
import 'package:deux_lapins/shared/widgets/app_image.dart';
import 'package:deux_lapins/features/wishlist/presentation/viewmodels/wishlist_view_model.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/widgets/storefront_scroll_view.dart';

class AccountPage extends ConsumerWidget {
  const AccountPage({super.key});

  Widget _sectionLabel(String label) {
    return Text(
      label,
      style: AppTypography.label(
        fontSize: 11,
        letterSpacing: 1.5,
        color: AppTheme.muted,
      ),
    );
  }

  Widget _sectionAction(
      String label,
      VoidCallback onPressed,
      ) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: AppTheme.text,
        padding: const EdgeInsets.symmetric(
          horizontal: 4,
          vertical: 10,
        ),
        minimumSize: const Size(44, 44),
        textStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w400,
          letterSpacing: 0,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label),
          const SizedBox(width: 8),
          const Icon(
            Icons.arrow_forward,
            size: 15,
          ),
        ],
      ),
    );
  }

  Widget _accountMenuRow(
      BuildContext context, {
        required String title,
        required IconData icon,
        required AppSection section,
        required String description,
      }) {
    return Column(
      children: [
        InkWell(
          onTap: () => context.go(
            AppRoutePath.forSection(section),
          ),
          hoverColor: AppTheme.soft.withOpacity(0.45),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 8,
              vertical: 18,
            ),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: AppTheme.text,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AppTypography.body(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        description,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.body(
                          fontSize: 12,
                          height: 1.4,
                          color: AppTheme.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                const Icon(
                  Icons.chevron_right,
                  size: 19,
                  color: AppTheme.muted,
                ),
              ],
            ),
          ),
        ),
        const Divider(height: 1),
      ],
    );
  }

  Widget _recentlyViewed(
      BuildContext context,
      WidgetRef ref,
      ) {
    final history = ref.watch(
      recentlyViewedViewModelProvider,
    );

    final catalog = ref.watch(
      catalogViewModelProvider,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '최근 본 상품',
                style: AppTypography.serif(
                  fontSize: 26,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            _sectionAction(
              '전체보기',
                  () => context.go(
                AppRoutePath.recentlyViewed,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        history.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(
              vertical: 28,
            ),
            child: LinearProgressIndicator(
              minHeight: 2,
            ),
          ),
          error: (_, __) => Column(
            crossAxisAlignment:
            CrossAxisAlignment.start,
            children: [
              Text(
                '조회 기록을 불러오지 못했습니다.',
                style: AppTypography.body(
                  fontSize: 12,
                  color: AppTheme.muted,
                ),
              ),
              _sectionAction(
                '다시 시도',
                    () => ref.invalidate(
                  recentlyViewedViewModelProvider,
                ),
              ),
            ],
          ),
          data: (ids) {
            if (ids.isEmpty) {
              return _recentlyViewedEmpty(context);
            }

            if (catalog.loading) {
              return const Padding(
                padding: EdgeInsets.symmetric(
                  vertical: 28,
                ),
                child: LinearProgressIndicator(
                  minHeight: 2,
                ),
              );
            }

            if (catalog.errorMessage != null) {
              return Column(
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [
                  Text(
                    '상품 정보를 불러오지 못했습니다.',
                    style: AppTypography.body(
                      fontSize: 12,
                      color: AppTheme.muted,
                    ),
                  ),
                  _sectionAction(
                    '다시 시도',
                        () => ref
                        .read(
                      catalogViewModelProvider.notifier,
                    )
                        .refresh(),
                  ),
                ],
              );
            }

            final productsById = {
              for (final product in catalog.products)
                if (product.isVisible)
                  product.id: product,
            };

            final products = [
              for (final id in ids)
                if (productsById.containsKey(id))
                  productsById[id]!,
            ].take(4).toList(growable: false);

            if (products.isEmpty) {
              return _recentlyViewedEmpty(context);
            }

            return ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: 920,
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final columns =
                  constraints.maxWidth >= 680
                      ? 4
                      : constraints.maxWidth >= 280
                      ? 2
                      : 1;

                  final spacing =
                  columns == 4 ? 16.0 : 12.0;

                  final itemWidth =
                      (constraints.maxWidth -
                          spacing * (columns - 1)) /
                          columns;

                  return Wrap(
                    spacing: spacing,
                    runSpacing: 24,
                    children: [
                      for (final product in products)
                        SizedBox(
                          width: itemWidth,
                          child: InkWell(
                            key: ValueKey(product.id),
                            onTap: () => context.push(
                              AppRoutePath.product(
                                product.id,
                              ),
                            ),
                            hoverColor: Colors.transparent,
                            child: Column(
                              crossAxisAlignment:
                              CrossAxisAlignment.start,
                              children: [
                                AppImage(
                                  url: product.imageUrl,
                                  aspectRatio: 0.95,
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  product.name,
                                  maxLines: 2,
                                  overflow:
                                  TextOverflow.ellipsis,
                                  style: AppTypography.body(
                                    fontSize: 13,
                                    height: 1.35,
                                    fontWeight:
                                    FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  formatPrice(product.price),
                                  style: AppTypography.body(
                                    fontSize: 12,
                                    height: 1.3,
                                    color: AppTheme.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _recentlyViewedEmpty(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 28,
      ),
      color: AppTheme.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '최근 본 상품이 없습니다.',
            style: AppTypography.body(
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '살펴본 상품을 이곳에서 다시 확인할 수 있습니다.',
            style: AppTypography.body(
              fontSize: 12,
              color: AppTheme.muted,
            ),
          ),
          const SizedBox(height: 8),
          _sectionAction(
            '상품 둘러보기',
                () => context.go(AppRoutePath.allItems),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authViewModelProvider);
    final mobile = MediaQuery.sizeOf(context).width < 720;

    if (auth.initializing) {
      return const Center(
        child: CircularProgressIndicator(
          strokeWidth: 1.2,
        ),
      );
    }

    if (!auth.isLoggedIn) {
      return const LoginPage(
        embedded: true,
        showRecentlyViewed: true,
      );
    }

    final user = auth.user!;
    final account = ref.watch(accountViewModelProvider);

    final displayName = account.name.trim().isNotEmpty
        ? account.name
        : user.nickname;

    final displayEmail = account.email.trim().isNotEmpty
        ? account.email
        : (user.email ?? '');

    if (kDebugMode) {
      debugPrint('========== [ACCOUNT DEBUG] ==========');
      debugPrint('[KAKAO] id: ${user.id}');
      debugPrint('[KAKAO] nickname: ${user.nickname}');
      debugPrint('[KAKAO] email: ${user.email}');
      debugPrint('[KAKAO] profileImageUrl: ${user.profileImageUrl}');
      debugPrint('[AUTH] isLoggedIn: ${auth.isLoggedIn}');
      debugPrint('[PROFILE] memberId: ${account.memberId}');
      debugPrint('[PROFILE] name: ${account.name}');
      debugPrint('[PROFILE] email: ${account.email}');
      debugPrint('[PROFILE] phone: ${account.phone}');
      debugPrint('[PROFILE] loading: ${account.loading}');
      debugPrint('[PROFILE] error: ${account.errorMessage}');
      debugPrint('[DISPLAY] name: $displayName');
      debugPrint('[DISPLAY] email: $displayEmail');
      debugPrint('=====================================');
    }

    final wishlist = ref.watch(wishlistViewModelProvider);
    final catalog = ref.watch(catalogViewModelProvider);

    final selectedAddress = account.defaultAddress ??
        (account.addresses.isNotEmpty ? account.addresses.first : null);

    final wishlistNames = catalog.products
        .where(
          (product) =>
      product.isVisible && wishlist.ids.contains(product.id),
    )
        .take(2)
        .map((product) => product.name)
        .join(' · ');

    final items = <({
    String title,
    IconData icon,
    AppSection section,
    String primary,
    String secondary,
    String tertiary,
    })>[
      (
      title: 'WISHLIST',
      icon: Icons.favorite_border,
      section: AppSection.wishlist,
      primary: wishlist.loading
          ? '위시리스트 확인 중'
          : '저장한 상품 ${wishlist.ids.length}개',
      secondary: wishlist.loading
          ? '불러오는 중입니다.'
          : wishlist.ids.isEmpty
          ? '아직 저장한 상품이 없습니다.'
          : wishlistNames.isEmpty
          ? '저장된 상품 정보를 확인해보세요.'
          : wishlistNames,
      tertiary: '관심상품 전체 보기',
      ),
      (
      title: 'ADDRESSES',
      icon: Icons.location_on_outlined,
      section: AppSection.addresses,
      primary: account.loading
          ? '배송지 확인 중'
          : '등록 배송지 ${account.addresses.length}곳',
      secondary: selectedAddress == null
          ? '등록된 배송지가 없습니다.'
          : '${selectedAddress.isDefault ? "기본 배송지 · " : ""}'
          '${selectedAddress.recipientName}',
      tertiary: selectedAddress == null
          ? '배송지를 등록해주세요.'
          : '${selectedAddress.postcode} '
          '${selectedAddress.address} '
          '${selectedAddress.detailAddress}'.trim(),
      ),
      (
      title: 'PROFILE',
      icon: Icons.person_outline,
      section: AppSection.profile,
      primary: displayName.isEmpty ? '이름 미등록' : displayName,
      secondary: displayEmail.isEmpty
          ? '이메일 미등록'
          : displayEmail,
      tertiary: account.phone.trim().isEmpty
          ? '휴대폰 번호 미등록'
          : account.phone,
      ),
      (
      title: 'INQUIRIES',
      icon: Icons.chat_bubble_outline,
      section: AppSection.inquiries,
      primary: '1:1 · 상품 문의',
      secondary: '문의 접수 및 답변 확인',
      tertiary: '내 문의내역 보기',
      ),
      (
      title: 'SETTINGS',
      icon: Icons.tune,
      section: AppSection.settings,
      primary: '대한민국 · KRW ₩',
      secondary: '주문 상태 · 신상품 · 혜택 알림',
      tertiary: '알림 및 쇼핑 환경 설정',
      ),
    ];

    return StorefrontScrollView(
      padding: EdgeInsets.fromLTRB(
        mobile ? 20 : 40,
        mobile ? 26 : 36,
        mobile ? 20 : 40,
        76,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'PERSONAL  /  DEUX LAPINS',
            style: AppTypography.label(
              fontSize: 8.5,
              letterSpacing: 1.7,
              color: AppTheme.muted,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'My Account',
            style: AppTypography.serif(
              fontSize: mobile ? 42 : 58,
              height: 0.95,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 24),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName,
                      style: AppTypography.serif(
                        fontSize: mobile ? 27 : 34,
                        height: 1,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      displayEmail.isNotEmpty
                          ? displayEmail
                          : '이메일 미등록',
                      style: AppTypography.body(
                        fontSize: 11.5,
                        color: AppTheme.muted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      account.phone.trim().isNotEmpty
                          ? account.phone
                          : '휴대폰 번호 미등록',
                      style: AppTypography.body(
                        fontSize: 11.5,
                        color: AppTheme.muted,
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () => context.go(AppRoutePath.profile),
                      icon: const Icon(Icons.edit_outlined, size: 16),
                      label: const Text('회원정보 수정'),
                    ),
                    if (account.loading) ...[
                      const SizedBox(height: 8),
                      const LinearProgressIndicator(minHeight: 2),
                    ],
                    if (account.errorMessage != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        '회원정보 조회 실패: ${account.errorMessage}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.red,
                        ),
                      ),
                      TextButton(
                        onPressed: () => ref
                            .read(accountViewModelProvider.notifier)
                            .refresh(),
                        child: const Text('다시 조회'),
                      ),
                    ],
                  ],
                ),
              ),
              TextButton(
                onPressed: auth.loading
                    ? null
                    : () async {
                  final messenger = ScaffoldMessenger.of(context);

                  try {
                    await ref
                        .read(authViewModelProvider.notifier)
                        .signOut();
                  } catch (error) {
                    if (!messenger.mounted) return;

                    messenger.showSnackBar(
                      SnackBar(
                        content: Text('로그아웃 실패: $error'),
                      ),
                    );
                  }
                },
                child: const Text('로그아웃'),
              ),
            ],
          ),
          const SizedBox(height: 30),
          const Divider(height: 1),
          const SizedBox(height: 22),
          const AccountOrdersOverview(),

          const SizedBox(height: 44),
          const Divider(height: 1),
          const SizedBox(height: 24),

          _sectionLabel('MY SHOPPING'),
          const SizedBox(height: 12),

          _recentlyViewed(context, ref),

          const SizedBox(height: 26),
          const Divider(height: 1),

          for (final item in items)
            if (item.section == AppSection.wishlist)
              _accountMenuRow(
                context,
                title: item.title,
                icon: item.icon,
                section: item.section,
                description: item.primary,
              ),

          const SizedBox(height: 40),

          _sectionLabel('ACCOUNT & SERVICE'),

          const SizedBox(height: 16),
          const Divider(height: 1),

          LayoutBuilder(
            builder: (context, constraints) {
              const spacing = 32.0;

              final columns =
              constraints.maxWidth >= 740 ? 2 : 1;

              final itemWidth =
                  (constraints.maxWidth -
                      spacing * (columns - 1)) /
                      columns;

              return Wrap(
                spacing: spacing,
                runSpacing: 0,
                children: [
                  for (final section in const [
                    AppSection.profile,
                    AppSection.addresses,
                    AppSection.inquiries,
                    AppSection.settings,
                  ])
                    for (final item in items)
                      if (item.section == section)
                        SizedBox(
                          width: itemWidth,
                          child: _accountMenuRow(
                            context,
                            title: item.title,
                            icon: item.icon,
                            section: item.section,
                            description: item.primary,
                          ),
                        ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
