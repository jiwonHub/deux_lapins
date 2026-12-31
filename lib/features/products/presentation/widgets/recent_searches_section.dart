import 'package:deux_lapins/core/theme/app_theme.dart';
import 'package:deux_lapins/shared/widgets/app_notice.dart';
import 'package:deux_lapins/core/theme/app_typography.dart';
import 'package:deux_lapins/features/products/presentation/viewmodels/search_history_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class RecentSearchesSection extends ConsumerWidget {
  const RecentSearchesSection({
    super.key,
    required this.onKeyword,
  });

  final ValueChanged<String> onKeyword;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(
      searchHistoryViewModelProvider,
    );

    return history.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => TextButton(
        onPressed: () => ref.invalidate(
          searchHistoryViewModelProvider,
        ),
        child: const Text('최근 검색어 다시 불러오기'),
      ),
      data: (keywords) {
        if (keywords.isEmpty) {
          return const SizedBox.shrink();
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '최근 검색어',
                    style: AppTypography.body(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => _remove(context, ref),
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.muted,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 8,
                    ),
                    minimumSize: const Size(44, 36),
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
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final keyword in keywords)
                  InputChip(
                    label: Text(
                      keyword,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    labelStyle: AppTypography.body(
                      fontSize: 12,
                      color: AppTheme.text,
                    ),
                    backgroundColor: AppTheme.surface,
                    side: const BorderSide(
                      color: AppTheme.line,
                      width: 0.8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(4),
                    ),
                    deleteIcon: const Icon(
                      Icons.close,
                      size: 15,
                      color: AppTheme.muted,
                    ),
                    deleteButtonTooltipMessage:
                    '$keyword 검색 기록 삭제',
                    onPressed: () => onKeyword(keyword),
                    onDeleted: () => _remove(
                      context,
                      ref,
                      keyword: keyword,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 22),
          ],
        );
      },
    );
  }

  Future<void> _remove(
      BuildContext context,
      WidgetRef ref, {
        String? keyword,
      }) async {
    try {
      final notifier = ref.read(
        searchHistoryViewModelProvider.notifier,
      );

      if (keyword == null) {
        await notifier.clear();
      } else {
        await notifier.remove(keyword);
      }
    } catch (_) {
      if (!context.mounted) return;

      AppNotice.failure('검색 기록을 삭제하지 못했습니다.');
    }
  }
}