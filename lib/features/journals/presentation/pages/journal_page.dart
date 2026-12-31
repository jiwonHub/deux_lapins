import 'package:deux_lapins/app/app_routes.dart';
import 'package:deux_lapins/core/network/customer_error.dart';
import 'package:deux_lapins/core/theme/app_motion.dart';
import 'package:deux_lapins/core/responsive/app_breakpoints.dart';
import 'package:deux_lapins/features/journals/presentation/viewmodels/journal_view_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:deux_lapins/core/theme/app_theme.dart';
import 'package:deux_lapins/core/theme/app_typography.dart';
import 'package:deux_lapins/shared/widgets/web_media_reveal.dart';
import 'package:deux_lapins/shared/widgets/web_reveal.dart';
import 'package:flutter/material.dart';

import 'package:deux_lapins/shared/widgets/web_parallax_media.dart';

import '../../../../app/widgets/storefront_scroll_view.dart';

class JournalPage extends ConsumerWidget {
  const JournalPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final width = MediaQuery.sizeOf(context).width;
    final mobile = width < AppBreakpoints.mobile;
    final desktop = width >= AppBreakpoints.desktop;

    final result = ref.watch(publicJournalsProvider);

    if (result.isLoading) {
      return const Center(
        child: CircularProgressIndicator(strokeWidth: 1.2),
      );
    }

    if (result.hasError) {
      return Center(
        child: TextButton(
          onPressed: () => ref.invalidate(publicJournalsProvider),
          child: Text(
            CustomerError.message(
              result.error,
              fallback: '저널을 불러오지 못했습니다. 다시 시도해주세요.',
            ),
          ),
        ),
      );
    }

    final journals = result.asData!.value;

    if (journals.isEmpty) {
      return const Center(
        child: Text('게시된 저널이 없습니다.'),
      );
    }

    final categories = journals.map((journal) => journal.category.trim())
        .where((category) => category.isNotEmpty)
        .toSet()
        .toList()
      ..sort();

    final selectedCategory = ref.watch(journalCategoryProvider);
    final activeCategory = selectedCategory == 'ALL' ||
        categories.contains(selectedCategory)
        ? selectedCategory
        : 'ALL';

    final visibleJournals = activeCategory == 'ALL'
        ? journals
        : journals
        .where((journal) => journal.category.trim() == activeCategory)
        .toList(growable: false);

    final entries = visibleJournals.map((journal) => (
    journal.title,
    journal.preview,
    journal.coverImageDataUrl ?? '',
    )).toList(growable: false);

    return StorefrontScrollView(
      padding: EdgeInsets.fromLTRB(
        mobile ? 16 : 34,
        30,
        mobile ? 16 : 34,
        84,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          WebReveal(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'JOURNAL  /  VOLUME 01',
                  style: AppTypography.label(
                    fontSize: 8.5,
                    letterSpacing: 1.75,
                    color: AppTheme.muted,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Stories in Form',
                  style: AppTypography.serif(
                    fontSize: mobile ? 42 : 60,
                    height: 0.95,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Wrap(
            spacing: 18,
            runSpacing: 8,
            children: [
              for (final category in ['ALL', ...categories])
                TextButton(
                  onPressed: () => ref
                      .read(journalCategoryProvider.notifier)
                      .selectCategory(category),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Semantics(
                    selected: activeCategory == category,
                    child: Stack(
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: AnimatedDefaultTextStyle(
                            duration: AppMotion.resolve(
                              context,
                              AppMotion.fast,
                            ),
                            curve: AppMotion.standardCurve,
                            style: AppTypography.label(
                              fontSize: 9,
                              letterSpacing: 1.35,
                              color: activeCategory == category
                                  ? AppTheme.text
                                  : AppTheme.muted,
                            ),
                            child: Text(category.toUpperCase()),
                          ),
                        ),
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          child: TweenAnimationBuilder<double>(
                            tween: Tween<double>(
                              begin: 0,
                              end: activeCategory == category
                                  ? 1.0
                                  : 0.0,
                            ),
                            duration: AppMotion.resolve(
                              context,
                              AppMotion.standard,
                            ),
                            curve: AppMotion.emphasizedCurve,
                            builder: (context, value, child) {
                              return FractionallySizedBox(
                                alignment: Alignment.centerLeft,
                                widthFactor: value,
                                child: child,
                              );
                            },
                            child: const SizedBox(
                              height: 1,
                              child: ColoredBox(
                                color: AppTheme.text,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(height: desktop ? 44 : 28),
          WebMediaReveal(
            key: ValueKey(visibleJournals.first.id),
            child: InkWell(
              mouseCursor: SystemMouseCursors.click,
                onTap: () => context.go(
                  AppRoutePath.journalDetail(visibleJournals.first.id),
                ),
                child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  flex: 7,
                  child: WebParallaxMedia(
                    url: entries.first.$3,
                    aspectRatio: desktop ? 1.38 : 0.92,
                    strength: 18,
                    scale: 1.045,
                  ),
                ),
                if (desktop) ...[
                  const SizedBox(width: 48),
                  Expanded(
                    flex: 4,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          WebReveal(
                            delay: const Duration(milliseconds: 120),
                            duration: const Duration(milliseconds: 600),
                            offset: 10,
                            scaleFrom: 1.0,
                            child: Text(
                              'FEATURED STORY  /  01',
                              style: AppTypography.label(
                                fontSize: 8.5,
                                letterSpacing: 1.7,
                                color: AppTheme.muted,
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          WebReveal(
                            delay: const Duration(milliseconds: 200),
                            duration: const Duration(milliseconds: 700),
                            offset: 22,
                            scaleFrom: 1.0,
                            child: Text(
                              entries.first.$1,
                              style: AppTypography.serif(
                                fontSize: 46,
                                height: 0.94,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          WebReveal(
                            delay: const Duration(milliseconds: 280),
                            duration: const Duration(milliseconds: 650),
                            offset: 16,
                            scaleFrom: 1.0,
                            child: Text(
                              entries.first.$2,
                              style: AppTypography.body(
                                fontSize: 13,
                                height: 1.7,
                                color: AppTheme.muted,
                              ),
                            ),
                          ),
                          const SizedBox(height: 26),
                          WebReveal(
                            delay: const Duration(milliseconds: 360),
                            duration: const Duration(milliseconds: 550),
                            offset: 10,
                            scaleFrom: 1.0,
                            child: Text(
                              '스토리 읽기  →',
                              style: AppTypography.label(
                                fontSize: 9,
                                letterSpacing: 1.35,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
                ),
              ),
          ),
          if (!desktop) ...[
            const SizedBox(height: 18),
            WebReveal(
              key: ValueKey('title-${visibleJournals.first.id}'),
              duration: const Duration(milliseconds: 600),
              offset: 18,
              scaleFrom: 1.0,
              child: Text(
                entries.first.$1,
                style: AppTypography.serif(
                  fontSize: 30,
                  height: 1,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(height: 7),
            WebReveal(
              key: ValueKey('preview-${visibleJournals.first.id}'),
              delay: const Duration(milliseconds: 80),
              duration: const Duration(milliseconds: 600),
              offset: 12,
              scaleFrom: 1.0,
              child: Text(
                entries.first.$2,
                style: AppTypography.body(
                  fontSize: 12.5,
                  color: AppTheme.muted,
                ),
              ),
            ),
          ],
          SizedBox(height: desktop ? 92 : 56),
          const Divider(height: 1),
          const SizedBox(height: 24),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: entries.length - 1,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: mobile ? 1 : 2,
              crossAxisSpacing: 24,
              mainAxisSpacing: 38,
              childAspectRatio: mobile ? 0.82 : 0.90,
            ),
            findChildIndexCallback: (key) {
              if (key is! ValueKey<String>) {
                return null;
              }

              final index = visibleJournals.indexWhere(
                    (journal) => journal.id == key.value,
              );

              return index <= 0 ? null : index - 1;
            },
            itemBuilder: (_, index) {
              final entry = entries[index + 1];
              final journal = visibleJournals[index + 1];

              return InkWell(
                key: ValueKey(journal.id),
                mouseCursor: SystemMouseCursors.click,
                onTap: () => context.go(
                  AppRoutePath.journalDetail(journal.id),
                ),
                child: WebReveal(
                  delay: Duration(milliseconds: (index % 2) * 80),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: WebMediaReveal(
                        delay: Duration(milliseconds: (index % 2) * 60),
                        child: WebParallaxMedia(
                          url: entry.$3,
                          aspectRatio: 0.86,
                          strength: 14,
                          scale: 1.035,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      entry.$1,
                      style: AppTypography.serif(
                        fontSize: 26,
                        height: 1,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      entry.$2,
                      style: AppTypography.body(
                        fontSize: 12,
                        color: AppTheme.muted,
                      ),
                    ),
                  ],
                ),
                  ),
              );
            },
          ),
        ],
      ),
    );
  }
}
