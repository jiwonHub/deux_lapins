import 'package:deux_lapins/core/theme/app_motion.dart';
import 'package:deux_lapins/core/theme/app_theme.dart';
import 'package:deux_lapins/core/theme/app_typography.dart';
import 'package:deux_lapins/features/products/domain/models/product.dart';
import 'package:deux_lapins/shared/widgets/app_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:deux_lapins/features/products/presentation/viewmodels/catalog_view_model.dart';
import 'package:deux_lapins/features/products/presentation/widgets/recent_searches_section.dart';

class DesktopSearchPanel extends ConsumerWidget {
  const DesktopSearchPanel({
    required this.controller,
    required this.showProducts,
    required this.onKeyword,
    required this.onCategory,
    required this.onProduct,
  });

  final TextEditingController controller;
  final bool showProducts;

  static const _keywords = [
    'WOOL',
    'JACKET',
    'SHIRT',
    'TROUSERS',
    'LEATHER',
    'KNIT',
  ];

  static const _categories = [
    'TOP',
    'SHIRTS',
    'PANTS',
    'OUTER',
    'SET',
    'ACC',
  ];

  final ValueChanged<String> onKeyword;
  final ValueChanged<String> onCategory;
  final ValueChanged<Product> onProduct;

  Widget _suggestions(
      CatalogState catalog,
      String keyword,
      ) {
    final suggestions = catalog.searchSuggestions(keyword);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '검색어 추천',
          style: AppTypography.body(
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 10),

        if (catalog.loading)
          const LinearProgressIndicator(minHeight: 2)
        else if (catalog.errorMessage != null)
          Text(
            '상품 정보를 불러오지 못했습니다.',
            style: AppTypography.body(
              fontSize: 12,
              color: AppTheme.muted,
            ),
          )
        else if (suggestions.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                '일치하는 추천 검색어가 없습니다.',
                style: AppTypography.body(
                  fontSize: 12,
                  color: AppTheme.muted,
                ),
              ),
            )
          else
            for (final suggestion in suggestions)
              ListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                leading: const Icon(
                  Icons.search,
                  size: 17,
                  color: AppTheme.muted,
                ),
                title: Text(
                  suggestion,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.body(
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
                trailing: const Icon(
                  Icons.north_west,
                  size: 14,
                  color: AppTheme.muted,
                ),
                onTap: () => onKeyword(suggestion),
              ),

        const SizedBox(height: 10),
        const Divider(height: 1),
        const SizedBox(height: 4),

        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(
            '"${keyword.trim()}" 검색하기',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.body(
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          trailing: const Icon(
            Icons.arrow_forward,
            size: 17,
          ),
          onTap: () => onKeyword(keyword.trim()),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalog = ref.watch(catalogViewModelProvider);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(
        begin: 0.0,
        end: 1.0,
      ),
      duration: AppMotion.resolve(
        context,
        AppMotion.standard,
      ),
      curve: AppMotion.emphasizedCurve,
      builder: (context, value, child) {
        if (AppMotion.reduceMotion(context)) {
          return child!;
        }

        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, -5 * (1 - value)),
            child: child,
          ),
        );
      },
      child: ValueListenableBuilder<TextEditingValue>(
        valueListenable: controller,
        builder: (context, value, _) {
          return ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.5,
            ),
            child: SingleChildScrollView(
              child: _buildPanel(
                catalog,
                value.text,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildPanel(
      CatalogState catalog,
      String keyword,
      ) {
    final visible = catalog.products
        .where((product) => product.isVisible)
        .toList(growable: false);

    final best = visible
        .where((product) => product.isBest)
        .take(3)
        .toList(growable: false);

    final products = best.isNotEmpty
        ? best
        : visible.take(3).toList(growable: false);

    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppTheme.background,
        border: Border.all(
          color: AppTheme.line,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: keyword.trim().isNotEmpty
          ? _suggestions(catalog, keyword)
          : Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RecentSearchesSection(
                  onKeyword: onKeyword,
                ),
                Text(
                  '추천 검색어',
                  style: AppTypography.label(
                    fontSize: 9,
                    letterSpacing: 1.4,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 13),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _keywords.map((keyword) {
                    return TextButton(
                      onPressed: () => onKeyword(keyword),
                      style: TextButton.styleFrom(
                        foregroundColor: AppTheme.text,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        minimumSize: const Size(0, 32),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: const RoundedRectangleBorder(),
                        side: const BorderSide(
                          color: AppTheme.line,
                        ),
                      ).copyWith(
                        overlayColor:
                        WidgetStateProperty.resolveWith<Color?>(
                              (states) {
                            if (states.contains(WidgetState.pressed)) {
                              return AppTheme.line;
                            }

                            if (states.contains(WidgetState.hovered) ||
                                states.contains(WidgetState.focused)) {
                              return AppTheme.soft;
                            }

                            return Colors.transparent;
                          },
                        ),
                      ),
                      child: Text(
                        keyword,
                        style: AppTypography.label(
                          fontSize: 10,
                          letterSpacing: 1.1,
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 23),
                Text(
                  '카테고리',
                  style: AppTypography.label(
                    fontSize: 9,
                    letterSpacing: 1.4,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 13),
                Wrap(
                  spacing: 18,
                  runSpacing: 12,
                  children: _categories.map((category) {
                    return InkWell(
                      onTap: () => onCategory(category),
                      child: Text(
                        category,
                        style: AppTypography.label(
                          fontSize: 9,
                          letterSpacing: 1.2,
                          color: AppTheme.muted,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          if (showProducts && products.isNotEmpty) ...[
            const SizedBox(width: 22),
            Container(
              width: 1,
              height: 220,
              color: AppTheme.line,
            ),
            const SizedBox(width: 22),
            Expanded(
              flex: 2,
              child: Column(
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [
                  Text(
                    '추천 상품',
                    style: AppTypography.label(
                      fontSize: 9,
                      letterSpacing: 1.4,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...products.map(
                        (product) => Padding(
                      padding:
                      const EdgeInsets.only(
                        bottom: 10,
                      ),
                      child: InkWell(
                        onTap: () =>
                            onProduct(product),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 42,
                              height: 54,
                              child: AppImage(
                                url:
                                product.imageUrl,
                              ),
                            ),
                            const SizedBox(
                              width: 11,
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                CrossAxisAlignment
                                    .start,
                                children: [
                                  Text(
                                    product.name
                                        .toUpperCase(),
                                    maxLines: 1,
                                    overflow:
                                    TextOverflow
                                        .ellipsis,
                                    style:
                                    AppTypography
                                        .serif(
                                      fontSize: 14,
                                      height: 1,
                                      fontWeight:
                                      FontWeight
                                          .w500,
                                    ),
                                  ),
                                  const SizedBox(
                                    height: 5,
                                  ),
                                  Text(
                                    product.category,
                                    style:
                                    AppTypography
                                        .label(
                                      fontSize: 7.5,
                                      letterSpacing:
                                      1.05,
                                      color:
                                      AppTheme
                                          .muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons
                                  .arrow_forward,
                              size: 13,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
