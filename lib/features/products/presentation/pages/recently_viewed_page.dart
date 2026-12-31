import 'package:deux_lapins/app/app_routes.dart';
import 'package:deux_lapins/shared/widgets/app_notice.dart';
import 'package:deux_lapins/core/theme/app_theme.dart';
import 'package:deux_lapins/core/theme/app_typography.dart';
import 'package:deux_lapins/features/products/domain/models/product.dart';
import 'package:deux_lapins/features/products/presentation/viewmodels/catalog_view_model.dart';
import 'package:deux_lapins/features/products/presentation/viewmodels/recently_viewed_view_model.dart';
import 'package:deux_lapins/features/products/presentation/widgets/product_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/widgets/storefront_scroll_view.dart';

class RecentlyViewedPage extends ConsumerWidget {
  const RecentlyViewedPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(
      recentlyViewedViewModelProvider,
    );

    final catalog = ref.watch(catalogViewModelProvider);

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final mobile = width < 600;

        final columns = width >= 1100
            ? 4
            : width >= 760
            ? 3
            : width >= 340
            ? 2
            : 1;

        return StorefrontScrollView(
          padding: EdgeInsets.fromLTRB(
            mobile ? 16 : 34,
            mobile ? 24 : 34,
            mobile ? 16 : 34,
            70,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextButton.icon(
                onPressed: () => context.go(
                  AppRoutePath.account,
                ),
                style: TextButton.styleFrom(
                  foregroundColor: AppTheme.muted,
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(44, 44),
                  textStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                    letterSpacing: 0,
                  ),
                ),
                icon: const Icon(
                  Icons.arrow_back,
                  size: 16,
                ),
                label: const Text('My Account'),
              ),
              const SizedBox(height: 16),
              Text(
                'MY SHOPPING',
                style: AppTypography.label(
                  fontSize: 10,
                  letterSpacing: 1.5,
                  color: AppTheme.muted,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Recently Viewed',
                style: AppTypography.serif(
                  fontSize: mobile ? 34 : 46,
                  height: 1.05,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '이 브라우저에서 최근에 살펴본 상품입니다.',
                style: AppTypography.body(
                  fontSize: 13,
                  color: AppTheme.muted,
                ),
              ),
              const SizedBox(height: 28),
              const Divider(height: 1),
              history.when(
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: LinearProgressIndicator(
                    minHeight: 2,
                  ),
                ),
                error: (error, stackTrace) => Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 24,
                  ),
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '최근 본 상품을 불러오지 못했습니다.',
                      ),
                      TextButton(
                        onPressed: () => ref.invalidate(
                          recentlyViewedViewModelProvider,
                        ),
                        child: const Text('다시 시도'),
                      ),
                    ],
                  ),
                ),
                data: (ids) {
                  if (ids.isEmpty) {
                    return _empty(context);
                  }

                  final productsById = <String, Product>{
                    for (final product in catalog.products)
                      if (product.isVisible)
                        product.id: product,
                  };

                  final products = ids
                      .map((id) => productsById[id])
                      .whereType<Product>()
                      .toList(growable: false);

                  return Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            catalog.loading ||
                                catalog.errorMessage != null
                                ? '— ITEMS'
                                : '${products.length} ITEMS',
                            style: AppTypography.label(
                              fontSize: 10,
                              color: AppTheme.muted,
                            ),
                          ),
                          const Spacer(),
                          TextButton(
                            onPressed: () => _delete(
                              context,
                              ref,
                            ),
                            style: TextButton.styleFrom(
                              foregroundColor: AppTheme.muted,
                              textStyle: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w400,
                                letterSpacing: 0,
                              ),
                            ),
                            child: const Text('전체 삭제'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      if (catalog.loading)
                        const LinearProgressIndicator(
                          minHeight: 2,
                        )
                      else if (catalog.errorMessage != null)
                        Column(
                          crossAxisAlignment:
                          CrossAxisAlignment.start,
                          children: [
                            const Text(
                              '상품 정보를 불러오지 못했습니다.',
                            ),
                            TextButton(
                              onPressed: () => ref
                                  .read(
                                catalogViewModelProvider
                                    .notifier,
                              )
                                  .refresh(),
                              child: const Text('다시 시도'),
                            ),
                          ],
                        )
                      else if (products.isEmpty)
                          _empty(context)
                        else ...[
                            if (products.length < ids.length)
                              Padding(
                                padding: const EdgeInsets.only(
                                  bottom: 16,
                                ),
                                child: Text(
                                  '현재 표시할 수 없는 상품은 제외됩니다.',
                                  style: AppTypography.body(
                                    fontSize: 11,
                                    color: AppTheme.muted,
                                  ),
                                ),
                              ),
                            GridView.builder(
                              shrinkWrap: true,
                              physics:
                              const NeverScrollableScrollPhysics(),
                              itemCount: products.length,
                              gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: columns,
                                crossAxisSpacing: mobile ? 12 : 18,
                                mainAxisSpacing: 26,
                                childAspectRatio: 0.52,
                              ),
                              itemBuilder: (context, index) {
                                final product = products[index];

                                return Column(
                                  key: ValueKey(product.id),
                                  crossAxisAlignment:
                                  CrossAxisAlignment.stretch,
                                  children: [
                                    Expanded(
                                      child: ProductCard(
                                        product: product,
                                      ),
                                    ),
                                    Align(
                                      alignment:
                                      Alignment.centerRight,
                                      child: TextButton(
                                        onPressed: () => _delete(
                                          context,
                                          ref,
                                          productId: product.id,
                                        ),
                                        style:
                                        TextButton.styleFrom(
                                          foregroundColor:
                                          AppTheme.muted,
                                          minimumSize:
                                          const Size(0, 32),
                                          padding:
                                          const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 6,
                                          ),
                                          tapTargetSize:
                                          MaterialTapTargetSize
                                              .shrinkWrap,
                                          textStyle: const TextStyle(
                                            fontSize: 11,
                                            fontWeight:
                                            FontWeight.w400,
                                            letterSpacing: 0,
                                          ),
                                        ),
                                        child: const Text('삭제'),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ],
                    ],
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _delete(
      BuildContext context,
      WidgetRef ref, {
        String? productId,
      }) async {
    if (productId == null) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: AppTheme.background,
          elevation: 0,
          shape: const RoundedRectangleBorder(),
          title: Text(
            '조회 기록 삭제',
            style: AppTypography.serif(
              fontSize: 26,
              fontWeight: FontWeight.w500,
            ),
          ),
          content: Text(
            '최근 본 상품을 모두 삭제하시겠습니까?',
            style: AppTypography.body(
              fontSize: 13,
              color: AppTheme.muted,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.of(dialogContext).pop(false),
              child: const Text('취소'),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.of(dialogContext).pop(true),
              child: const Text('전체 삭제'),
            ),
          ],
        ),
      );

      if (confirmed != true || !context.mounted) {
        return;
      }
    }

    try {
      final notifier = ref.read(
        recentlyViewedViewModelProvider.notifier,
      );

      if (productId == null) {
        await notifier.clear();
      } else {
        await notifier.remove(productId);
      }
    } catch (_) {
      if (!context.mounted) return;

      AppNotice.failure('조회 기록을 삭제하지 못했습니다.');
    }
  }

  Widget _empty(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 88),
      child: Center(
        child: Column(
          children: [
            Text(
              '최근 본 상품이 없습니다.',
              textAlign: TextAlign.center,
              style: AppTypography.serif(
                fontSize: 28,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              '상품을 둘러보면 이곳에 기록됩니다.',
              style: AppTypography.body(
                fontSize: 12,
                color: AppTheme.muted,
              ),
            ),
            const SizedBox(height: 20),
            OutlinedButton(
              onPressed: () => context.go(
                AppRoutePath.allItems,
              ),
              child: const Text('상품 둘러보기  →'),
            ),
          ],
        ),
      ),
    );
  }
}