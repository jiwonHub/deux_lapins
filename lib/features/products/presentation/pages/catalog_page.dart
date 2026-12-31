import 'package:deux_lapins/app/di/providers.dart';
import 'package:deux_lapins/core/network/customer_error.dart';
import 'package:deux_lapins/shared/widgets/app_notice.dart';
import 'package:deux_lapins/core/theme/app_motion.dart';
import 'package:deux_lapins/core/theme/app_theme.dart';
import 'package:deux_lapins/core/theme/app_typography.dart';
import 'package:deux_lapins/shared/widgets/web_reveal.dart';
import 'package:deux_lapins/features/products/domain/models/product.dart';
import 'package:deux_lapins/features/products/presentation/viewmodels/catalog_view_model.dart';
import 'package:deux_lapins/features/products/presentation/widgets/product_card.dart';
import 'package:deux_lapins/app/widgets/storefront_scroll_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final sortedCatalogProductsProvider =
FutureProvider.family<List<Product>, ({String sort, String category})>(
      (ref, query) => ref.watch(catalogRepositoryProvider).getProducts(
    sort: query.sort == 'price_asc' || query.sort == 'price_desc'
        ? query.sort
        : 'newest',
    categoryCode: query.category == 'ALL' ? null : query.category,
  ),
);

class CatalogPage extends ConsumerStatefulWidget {
  const CatalogPage({super.key, required this.title, this.mode = 'ALL'});

  final String title;
  final String mode;

  @override
  ConsumerState<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends ConsumerState<CatalogPage> {
  String _sort = 'recommended';
  bool _saleOnly = false;

  @override
  Widget build(BuildContext context) {
    final title = widget.title;
    final mode = widget.mode;
    final state = ref.watch(catalogViewModelProvider);
    final needsServerQuery = state.category != 'ALL' ||
        _sort == 'price_asc' ||
        _sort == 'price_desc';

    final sortedResult = needsServerQuery
        ? ref.watch(sortedCatalogProductsProvider((
    sort: _sort,
    category: state.category,
    )))
        : null;

    final width = MediaQuery.sizeOf(context).width;
    final mobile = width < 720;
    var products = state.visibleProducts;

    if (mode == 'NEW') products = products.where((e) => e.isNew).toList();
    if (mode == 'BEST') products = products.where((e) => e.isBest).toList();
    if (mode == 'PREMIUM') {
      products = products.where((e) => e.isPremium).toList();
    }

    products = [...products];

    final sortedProducts = sortedResult?.asData?.value;

    if (sortedProducts != null) {
      final visibleIds = products.map((product) => product.id).toSet();

      products = sortedProducts
          .where((product) => visibleIds.contains(product.id))
          .toList(growable: false);
    }

    if (_sort == 'name') {
      products.sort((a, b) => a.name.compareTo(b.name));
    }

    if (_saleOnly) {
      products = products.where((product) =>
      product.originalPrice != null &&
          product.originalPrice! > product.price
      ).toList(growable: false);
    }

    return StorefrontScrollView(
      padding: EdgeInsets.fromLTRB(
        mobile ? 16 : 34,
        mobile ? 22 : 34,
        mobile ? 16 : 34,
        70,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          WebReveal(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'COLLECTION  /  2026',
                        style: AppTypography.label(
                          fontSize: 8.5,
                          letterSpacing: 1.75,
                          color: AppTheme.muted,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _titleCase(title),
                        style: AppTypography.serif(
                          fontSize: mobile ? 40 : 58,
                          height: 0.94,
                          letterSpacing: 0.15,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!mobile)
                  Text(
                    'MODERN HERITAGE  ×  REFINED UTILITY',
                    style: AppTypography.label(
                      fontSize: 8,
                      letterSpacing: 1.45,
                      color: AppTheme.muted,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 30),
          const Divider(height: 1),
          const SizedBox(height: 14),
          Row(
            children: [
              Text(
                '상품 ${products.length}개',
                style: AppTypography.label(
                  fontSize: 9,
                  letterSpacing: 1.25,
                  color: AppTheme.muted,
                ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: () => _showFilters(context, ref),
                icon: const Icon(Icons.tune, size: 15),
                label: const Text('필터'),
              ),
              const SizedBox(width: 12),
              Theme(
                data: Theme.of(context).copyWith(
                  hoverColor: AppTheme.soft,
                  focusColor: AppTheme.soft,
                  highlightColor: AppTheme.line,
                ),
                child: DropdownButton<String>(
                  value: _sort,
                  underline: const SizedBox.shrink(),
                  dropdownColor: AppTheme.surface,
                  borderRadius: BorderRadius.zero,
                  elevation: 2,
                  icon: const Icon(
                    Icons.keyboard_arrow_down,
                    size: 18,
                    color: AppTheme.text,
                  ),
                  style: AppTypography.label(fontSize: 10),
                  items: const [
                    DropdownMenuItem(
                      value: 'recommended',
                      child: Text('추천순'),
                    ),
                    DropdownMenuItem(
                      value: 'price_asc',
                      child: Text('낮은 가격순'),
                    ),
                    DropdownMenuItem(
                      value: 'price_desc',
                      child: Text('높은 가격순'),
                    ),
                    DropdownMenuItem(
                      value: 'name',
                      child: Text('상품명순'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _sort = value);
                    }
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: FilterChip(
              label: const Text('할인 상품만 보기'),
              selected: _saleOnly,
              onSelected: (selected) {
                setState(() => _saleOnly = selected);
              },
            ),
          ),
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 24),
          if (state.loading || sortedResult?.isLoading == true)
            const Center(child: CircularProgressIndicator(strokeWidth: 1.2))
          else if (state.errorMessage != null || sortedResult?.hasError == true)
            Text(
              state.errorMessage ?? CustomerError.message(
                sortedResult?.error,
                fallback: '상품을 불러오지 못했습니다.',
              ),
            )
          else if (products.isEmpty)
              const Center(child: Text('조건에 맞는 상품이 없습니다.'))
            else
              GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: products.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: mobile ? 2 : width > 1500 ? 4 : 3,
                crossAxisSpacing: mobile ? 10 : 18,
                mainAxisSpacing: mobile ? 30 : 42,
                childAspectRatio: mobile ? 0.59 : 0.60,
              ),
                findChildIndexCallback: (key) {
                  if (key is! ValueKey<String>) {
                    return null;
                  }

                  final index = products.indexWhere(
                        (product) => product.id == key.value,
                  );

                  return index < 0 ? null : index;
                },
                itemBuilder: (_, index) => WebReveal(
                  key: ValueKey(products[index].id),
                  delay: Duration(milliseconds: (index % 4) * 50),
                  duration: const Duration(milliseconds: 760),
                  offset: 30,
                  scaleFrom: 0.995,
                  child: ProductCard(
                    product: products[index],
                  ),
                ),
            ),
        ],
      ),
    );
  }

  String _titleCase(String value) {
    return value
        .toLowerCase()
        .split(' ')
        .map((word) {
          if (word.isEmpty) {
            return word;
          }

          return '${word[0].toUpperCase()}${word.substring(1)}';
        })
        .join(' ');
  }

  Future<void> _showFilters(
      BuildContext context,
      WidgetRef ref,
      ) async {
    late final List<({String code, String name})> categories;

    try {
      categories = [
        (code: 'ALL', name: 'ALL'),
        for (final category in await ref.read(catalogCategoriesProvider.future))
          (code: category.code, name: category.name),
      ];
    } catch (error) {
      if (!context.mounted) return;

      AppNotice.error(
        error,
        fallback: '카테고리를 불러오지 못했습니다. 다시 시도해주세요.',
      );
      return;
    }

    if (!context.mounted) return;

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: false,
      barrierColor: const Color(0x66000000),
      sheetAnimationStyle: AppMotion.sheetStyle(context),
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 26, 24, 34),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  '필터',
                  style: AppTypography.serif(
                    fontSize: 32,
                    height: 1,
                  ),
                ),
                const Spacer(),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, size: 19),
                ),
              ],
            ),
            const SizedBox(height: 18),
            const Divider(height: 1),
            const SizedBox(height: 18),
            Text(
              '카테고리',
              style: AppTypography.label(
                fontSize: 9,
                letterSpacing: 1.55,
              ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: categories.map((category) {
                final selected =
                    ref.read(catalogViewModelProvider).category == category.code;

                return ChoiceChip(
                  label: Text(category.name),
                  selected: selected,
                  onSelected: (_) {
                    ref
                        .read(catalogViewModelProvider.notifier)
                        .selectCategory(category.code);
                    Navigator.pop(context);
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
            Text('라인', style: AppTypography.label(fontSize: 9, letterSpacing: 1.55)),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ['ALL', 'CLASSIC', 'WORK'].map((line) {
                final selected = ref.read(catalogViewModelProvider).line == line;
                return ChoiceChip(
                  label: Text(line),
                  selected: selected,
                  onSelected: (_) {
                    ref.read(catalogViewModelProvider.notifier).selectLine(line);
                    Navigator.pop(context);
                  },
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}
