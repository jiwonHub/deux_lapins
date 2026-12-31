import 'dart:async';
import 'package:deux_lapins/core/network/customer_error.dart';

import 'package:deux_lapins/core/theme/app_motion.dart';
import 'package:deux_lapins/core/theme/app_theme.dart';
import 'package:deux_lapins/features/products/presentation/viewmodels/search_history_view_model.dart';
import 'package:deux_lapins/features/products/presentation/widgets/recent_searches_section.dart';
import 'package:deux_lapins/shared/utils/price_formatter.dart';
import 'package:deux_lapins/core/theme/app_typography.dart';
import 'package:deux_lapins/features/products/presentation/viewmodels/catalog_view_model.dart';
import 'package:deux_lapins/features/products/presentation/widgets/product_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/widgets/storefront_scroll_view.dart';

class SearchPage extends ConsumerWidget {
  const SearchPage({super.key});

  static const _popularKeywords = [
    'WOOL',
    'JACKET',
    'SHIRT',
    'TROUSERS',
    'LEATHER',
    'KNIT',
  ];

  void _submitKeyword(WidgetRef ref, String keyword) {
    final value = keyword.trim().replaceAll(
      RegExp(r'\s+'),
      ' ',
    );

    if (value.isEmpty) return;

    final viewModel = ref.read(
      catalogViewModelProvider.notifier,
    );

    viewModel.selectCategory('ALL');
    viewModel.selectLine('ALL');
    viewModel.search(value);

    unawaited(
      ref.read(searchHistoryViewModelProvider.notifier)
          .record(value),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(catalogViewModelProvider);
    final viewModel = ref.read(catalogViewModelProvider.notifier);
    final categories = ref.watch(catalogCategoriesProvider);

    final width = MediaQuery.sizeOf(context).width;
    final mobile = width < 720;

    final hasSearch =
        state.query.trim().isNotEmpty || state.category != 'ALL';

    final popularProducts = state.products
        .where(
          (product) => product.isVisible && product.isBest,
    )
        .take(mobile ? 4 : 8)
        .toList(growable: false);

    return StorefrontScrollView(
      padding: EdgeInsets.fromLTRB(
        mobile ? 16 : 34,
        mobile ? 24 : 36,
        mobile ? 16 : 34,
        70,
      ),
      child: hasSearch
          ? _SearchResult(
        mobile: mobile,
        query: state.query,
        category: state.category,
        catalog: state,
        categories: categories.asData?.value
            .map((item) => item.code)
            .toList(growable: false) ??
            const <String>[],
        onReset: () {
          viewModel.search('');
          viewModel.selectCategory('ALL');
          viewModel.selectLine('ALL');
        },
      )
          : Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'SEARCH',
            style: AppTypography.label(
              fontSize: 9,
              letterSpacing: 1.9,
              color: AppTheme.muted,
            ),
          ),
          SizedBox(height: mobile ? 18 : 22),
          Text(
            '상품을 찾아보세요.',
            style: AppTypography.serif(
              fontSize: mobile ? 34 : 46,
              height: 1,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '상단 검색창을 이용하거나 아래 검색어와 카테고리에서 빠르게 찾아볼 수 있습니다.',
            style: AppTypography.body(
              fontSize: mobile ? 11 : 11.5,
              height: 1.65,
              color: AppTheme.muted,
            ),
          ),
          SizedBox(height: mobile ? 34 : 46),

          RecentSearchesSection(
            onKeyword: (keyword) => _submitKeyword(
              ref,
              keyword,
            ),
          ),

          _SectionTitle(
            index: '01',
            title: '추천 검색어',
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _popularKeywords.map((keyword) {
              return _SearchChip(
                text: keyword,
                onTap: () => _submitKeyword(
                  ref,
                  keyword,
                ),
              );
            }).toList(),
          ),
          SizedBox(height: mobile ? 38 : 52),
          _SectionTitle(
            index: '02',
            title: '카테고리',
          ),
          const SizedBox(height: 16),
          categories.when(
            loading: () => const Center(
              child: CircularProgressIndicator(strokeWidth: 1.2),
            ),
            error: (error, _) => Row(
              children: [
                Expanded(
                  child: Text(
                    CustomerError.message(
                      error,
                      fallback: '카테고리를 불러오지 못했습니다.',
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () =>
                      ref.invalidate(catalogCategoriesProvider),
                  child: const Text('재시도'),
                ),
              ],
            ),
            data: (items) => items.isEmpty
                ? const Text('등록된 카테고리가 없습니다.')
                : GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: items.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: mobile ? 2 : 3,
                crossAxisSpacing: mobile ? 8 : 12,
                mainAxisSpacing: mobile ? 8 : 12,
                childAspectRatio: mobile ? 3.3 : 4.5,
              ),
              itemBuilder: (context, index) {
                final category = items[index];

                return _CategoryCard(
                  category: category.name,
                  onTap: () {
                    viewModel.search('');
                    viewModel.selectLine('ALL');
                    viewModel.selectCategory(category.code);
                  },
                );
              },
            ),
          ),
          SizedBox(height: mobile ? 42 : 58),
          _SectionTitle(
            index: '03',
            title: 'BEST 상품',
          ),
          const SizedBox(height: 18),
          const Divider(height: 1),
          const SizedBox(height: 24),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: popularProducts.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: mobile ? 2 : 4,
              crossAxisSpacing: mobile ? 10 : 18,
              mainAxisSpacing: 34,
              childAspectRatio: mobile ? 0.59 : 0.60,
            ),
            itemBuilder: (_, index) {
              return ProductCard(
                product: popularProducts[index],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _SearchResult extends ConsumerStatefulWidget {
  const _SearchResult({
    required this.mobile,
    required this.query,
    required this.category,
    required this.catalog,
    required this.categories,
    required this.onReset,
  });

  final bool mobile;
  final String query;
  final String category;
  final CatalogState catalog;
  final List<String> categories;
  final VoidCallback onReset;

  @override
  ConsumerState<_SearchResult> createState() =>
      _SearchResultState();
}

class _SearchResultState
    extends ConsumerState<_SearchResult> {
  late String _category;

  String _sort = 'newest';
  int? _minPrice;
  int? _maxPrice;
  bool _excludeSoldOut = false;

  @override
  void initState() {
    super.initState();
    _category = widget.category;
  }

  @override
  void didUpdateWidget(covariant _SearchResult oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.query != widget.query ||
        oldWidget.category != widget.category) {
      _category = widget.category;
      _sort = 'newest';
      _minPrice = null;
      _maxPrice = null;
      _excludeSoldOut = false;
    }
  }

  bool get _hasActiveFilters =>
      _category != widget.category ||
          _sort != 'newest' ||
          _minPrice != null ||
          _maxPrice != null ||
          _excludeSoldOut;

  void _resetFilters() {
    setState(() {
      _category = widget.category;
      _sort = 'newest';
      _minPrice = null;
      _maxPrice = null;
      _excludeSoldOut = false;
    });
  }

  String get _priceLabel {
    if (_minPrice == null && _maxPrice == null) {
      return '가격 범위';
    }

    if (_minPrice == null) {
      return '${formatPrice(_maxPrice!)} 이하';
    }

    if (_maxPrice == null) {
      return '${formatPrice(_minPrice!)} 이상';
    }

    return '${formatPrice(_minPrice!)} ~ '
        '${formatPrice(_maxPrice!)}';
  }

  Widget _filters() {
    final categories = <String>{
      'ALL',
      ...widget.categories,
      _category,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final category in categories)
              ChoiceChip(
                label: Text(category),
                selected: _category == category,
                showCheckmark: false,
                selectedColor: AppTheme.darkBrown,
                backgroundColor: AppTheme.background,
                labelStyle: AppTypography.label(
                  fontSize: 11,
                  letterSpacing: 0.8,
                  color: _category == category
                      ? AppTheme.background
                      : AppTheme.text,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(3),
                ),
                side: BorderSide(
                  color: _category == category
                      ? AppTheme.darkBrown
                      : AppTheme.line,
                  width: 0.8,
                ),
                onSelected: (_) {
                  setState(() {
                    _category = category;
                  });
                },
              ),
          ],
        ),

        const SizedBox(height: 18),

        Wrap(
          spacing: 16,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            OutlinedButton.icon(
              onPressed: _showPriceDialog,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.text,
                minimumSize: const Size(0, 40),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(3),
                ),
                side: BorderSide(
                  color: _minPrice != null ||
                      _maxPrice != null
                      ? AppTheme.darkBrown
                      : AppTheme.line,
                ),
                textStyle: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                  letterSpacing: 0,
                ),
              ),
              icon: const Icon(
                Icons.tune,
                size: 16,
              ),
              label: Text(_priceLabel),
            ),

            FilterChip(
              selected: _excludeSoldOut,
              selectedColor: AppTheme.soft,
              backgroundColor: AppTheme.background,
              checkmarkColor: AppTheme.darkBrown,
              label: Text(
                '품절 제외',
                style: AppTypography.body(
                  fontSize: 12,
                ),
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(3),
              ),
              side: const BorderSide(
                color: AppTheme.line,
                width: 0.8,
              ),
              onSelected: (value) {
                setState(() {
                  _excludeSoldOut = value;
                });
              },
            ),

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
                ),
                style: AppTypography.body(
                  fontSize: 12,
                  color: AppTheme.text,
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'newest',
                    child: Text('최신순'),
                  ),
                  DropdownMenuItem(
                    value: 'price_asc',
                    child: Text('가격 낮은순'),
                  ),
                  DropdownMenuItem(
                    value: 'price_desc',
                    child: Text('가격 높은순'),
                  ),
                ],
                onChanged: (value) {
                  if (value == null) return;

                  setState(() {
                    _sort = value;
                  });
                },
              ),
            ),
          ],
        ),

        if (_hasActiveFilters) ...[
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: _resetFilters,
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.muted,
                textStyle: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w400,
                  letterSpacing: 0,
                ),
              ),
              icon: const Icon(
                Icons.refresh,
                size: 15,
              ),
              label: const Text('필터 초기화'),
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _showPriceDialog() async {
    final formKey = GlobalKey<FormState>();

    var minText = _minPrice?.toString() ?? '';
    var maxText = _maxPrice?.toString() ?? '';

    String? validatePrice(String? value) {
      final text = value?.trim() ?? '';

      if (text.isEmpty) return null;

      final price = int.tryParse(text);

      if (price == null || price < 0) {
        return '올바른 금액을 입력해주세요.';
      }

      return null;
    }

    final result = await showDialog<({int? min, int? max})>(
      context: context,
      barrierColor: const Color(0x66000000),
      animationStyle: AppMotion.dialogStyle(context),
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppTheme.background,
          elevation: 0,
          scrollable: true,
          shape: const RoundedRectangleBorder(),
          title: Text(
            'Price Range',
            style: AppTypography.serif(
              fontSize: 30,
              fontWeight: FontWeight.w500,
            ),
          ),
          content: SizedBox(
            width: 360,
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [
                  Text(
                    '원하는 상품 가격 범위를 설정해주세요.',
                    style: AppTypography.body(
                      fontSize: 13,
                      color: AppTheme.muted,
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    initialValue: minText,
                    style: const TextStyle(fontFamily: 'NotoSansKR'),
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: '최소 가격',
                      hintText: '제한 없음',
                      suffixText: '원',
                    ),
                    onChanged: (value) => minText = value,
                    validator: validatePrice,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    initialValue: maxText,
                    style: const TextStyle(fontFamily: 'NotoSansKR'),
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: '최대 가격',
                      hintText: '제한 없음',
                      suffixText: '원',
                    ),
                    onChanged: (value) => maxText = value,
                    validator: (value) {
                      final error = validatePrice(value);

                      if (error != null) return error;

                      final min = int.tryParse(minText.trim());
                      final max = int.tryParse(maxText.trim());

                      if (min != null &&
                          max != null &&
                          min > max) {
                        return '최소 가격보다 높아야 합니다.';
                      }

                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '금액을 입력하지 않으면 제한 없이 검색합니다.',
                    style: AppTypography.body(
                      fontSize: 11,
                      color: AppTheme.muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.of(dialogContext).pop(),
              child: const Text('취소'),
            ),
            TextButton(
              onPressed: () =>
                  Navigator.of(dialogContext).pop(
                    (min: null, max: null),
                  ),
              child: const Text('초기화'),
            ),
            FilledButton(
              onPressed: () {
                if (formKey.currentState?.validate() != true) {
                  return;
                }

                Navigator.of(dialogContext).pop(
                  (
                  min: int.tryParse(minText.trim()),
                  max: int.tryParse(maxText.trim()),
                  ),
                );
              },
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.darkBrown,
                foregroundColor: AppTheme.background,
                shape: const RoundedRectangleBorder(),
              ),
              child: const Text('적용'),
            ),
          ],
        );
      },
    );

    if (!mounted || result == null) return;

    setState(() {
      _minPrice = result.min;
      _maxPrice = result.max;
    });
  }

  @override
  Widget build(BuildContext context) {
    final mobile = widget.mobile;
    final query = widget.query;
    final category = _category;
    final catalog = widget.catalog;
    final onReset = widget.onReset;

    final products = catalog.searchProducts(
      keyword: query,
      category: _category,
      minPrice: _minPrice,
      maxPrice: _maxPrice,
      excludeSoldOut: _excludeSoldOut,
      sort: _sort,
    );
    final title = query.trim().isNotEmpty
        ? '"${query.trim()}"'
        : category;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '검색 결과',
          style: AppTypography.label(
            fontSize: 9,
            letterSpacing: 1.9,
            color: AppTheme.muted,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.serif(
                  fontSize: mobile ? 34 : 46,
                  height: 1,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(width: 16),
            TextButton(
              onPressed: onReset,
              child: const Text('검색 초기화'),
            ),
          ],
        ),
        const SizedBox(height: 24),
        const Divider(height: 1),
        const SizedBox(height: 16),

        _filters(),

        const SizedBox(height: 18),
        const Divider(height: 1),
        const SizedBox(height: 18),

        Text(
          catalog.loading || catalog.errorMessage != null
              ? '— ITEMS'
              : '${products.length}개의 상품',
          style: AppTypography.body(
            fontSize: 12,
            color: AppTheme.muted,
          ),
        ),

        const SizedBox(height: 24),

        if (catalog.loading)
          const LinearProgressIndicator(
            minHeight: 2,
          )
        else if (catalog.errorMessage != null)
          Padding(
            padding: const EdgeInsets.symmetric(
              vertical: 48,
            ),
            child: Center(
              child: Column(
                children: [
                  Text(
                    '상품 정보를 불러오지 못했습니다.',
                    style: AppTypography.body(
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: () => ref
                        .read(
                      catalogViewModelProvider.notifier,
                    )
                        .refresh(),
                    child: const Text('다시 시도'),
                  ),
                ],
              ),
            ),
          )
        else if (products.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(
                vertical: 64,
              ),
              child: Center(
                child: Column(
                  children: [
                    const Icon(
                      Icons.search_off,
                      size: 32,
                      color: AppTheme.muted,
                    ),
                    const SizedBox(height: 18),
                    Text(
                      '검색 결과가 없습니다.',
                      style: AppTypography.serif(
                        fontSize: 26,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _hasActiveFilters
                          ? '가격 범위나 상품 필터를 변경해보세요.'
                          : '다른 검색어로 다시 검색해보세요.',
                      textAlign: TextAlign.center,
                      style: AppTypography.body(
                        fontSize: 13,
                        color: AppTheme.muted,
                      ),
                    ),
                    const SizedBox(height: 20),
                    OutlinedButton(
                      onPressed: _hasActiveFilters
                          ? _resetFilters
                          : onReset,
                      child: Text(
                        _hasActiveFilters
                            ? '필터 초기화'
                            : '다시 검색하기',
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: products.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: mobile ? 2 : 4,
              crossAxisSpacing: mobile ? 10 : 18,
              mainAxisSpacing: 34,
              childAspectRatio: mobile ? 0.59 : 0.60,
            ),
            itemBuilder: (_, index) {
              return ProductCard(
                product: products[index],
              );
            },
          ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.index,
    required this.title,
  });

  final String index;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          '$index.',
          style: AppTypography.label(
            fontSize: 8,
            letterSpacing: 1.5,
            color: AppTheme.muted,
          ),
        ),
        const SizedBox(width: 10),
        Text(
          title,
          style: AppTypography.label(
            fontSize: 10,
            letterSpacing: 1.4,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _SearchChip extends StatelessWidget {
  const _SearchChip({
    required this.text,
    required this.onTap,
  });

  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 11,
        ),
        decoration: BoxDecoration(
          border: Border.all(
            color: AppTheme.line,
          ),
        ),
        child: Text(
          text,
          style: AppTypography.label(
            fontSize: 9,
            letterSpacing: 1.25,
          ),
        ),
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    required this.category,
    required this.onTap,
  });

  final String category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 18,
        ),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          border: Border.all(
            color: AppTheme.line,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                category,
                style: AppTypography.serif(
                  fontSize: 20,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const Icon(
              Icons.arrow_forward,
              size: 15,
            ),
          ],
        ),
      ),
    );
  }
}