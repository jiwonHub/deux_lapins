import 'package:deux_lapins/app/app_routes.dart';
import 'package:deux_lapins/core/network/customer_error.dart';
import 'package:deux_lapins/core/theme/app_theme.dart';
import 'package:deux_lapins/core/theme/app_typography.dart';
import 'package:deux_lapins/shared/widgets/app_image.dart';
import 'package:deux_lapins/shared/widgets/web_reveal.dart';
import 'package:deux_lapins/shared/widgets/web_media_reveal.dart';
import 'package:deux_lapins/shared/utils/editorial_image_data_url.dart';
import 'package:deux_lapins/features/journals/presentation/viewmodels/journal_view_model.dart';
import 'package:deux_lapins/features/products/presentation/widgets/product_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/widgets/storefront_scroll_view.dart';

class JournalDetailPage extends ConsumerWidget {
  const JournalDetailPage({
    super.key,
    required this.journalId,
  });

  final String journalId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final result = ref.watch(publicJournalProvider(journalId));

    return result.when(
      loading: () => const Center(
        child: CircularProgressIndicator(),
      ),
      error: (error, _) => Center(
        child: TextButton(
          onPressed: () =>
              ref.invalidate(publicJournalProvider(journalId)),
          child: Text(
            CustomerError.message(
              error,
              fallback: '저널을 불러오지 못했습니다. 다시 시도해주세요.',
            ),
          ),
        ),
      ),
      data: (journal) {
        final related = journal.relatedProducts
            .where((product) => product.isVisible)
            .toList(growable: false);

        final narrow = MediaQuery.sizeOf(context).width < 720;

        return StorefrontScrollView(
          key: ValueKey(journal.id),
          padding: EdgeInsets.fromLTRB(
            narrow ? 16 : 34,
            28,
            narrow ? 16 : 34,
            80,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextButton.icon(
                    onPressed: () => context.go(AppRoutePath.journal),
                    icon: const Icon(Icons.arrow_back, size: 15),
                    label: const Text('저널 목록'),
                  ),
                  const SizedBox(height: 22),
                  WebReveal(
                    duration: const Duration(milliseconds: 600),
                    offset: 10,
                    scaleFrom: 1.0,
                    child: Text(
                      journal.category,
                      style: AppTypography.label(
                        fontSize: 10,
                        letterSpacing: 1.6,
                        color: AppTheme.muted,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  WebReveal(
                    delay: const Duration(milliseconds: 100),
                    duration: const Duration(milliseconds: 760),
                    offset: 24,
                    scaleFrom: 1.0,
                    child: Text(
                      journal.title,
                      style: AppTypography.serif(
                        fontSize: narrow ? 36 : 56,
                        height: 1.06,
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  if (journal.coverImageDataUrl != null) ...[
                    WebMediaReveal(
                      delay: const Duration(milliseconds: 140),
                      duration: const Duration(milliseconds: 900),
                      child: AppImage(
                        url: journal.coverImageDataUrl!,
                        aspectRatio: 1.7,
                      ),
                    ),
                    const SizedBox(height: 32),
                  ],
                  WebReveal(
                    delay: const Duration(milliseconds: 80),
                    duration: const Duration(milliseconds: 700),
                    offset: 20,
                    scaleFrom: 1.0,
                    child: SelectableText(
                      journal.body,
                      style: AppTypography.body(
                        fontSize: 14,
                        height: 1.9,
                      ),
                    ),
                  ),
                  for (final image in journal.additionalImageUrls) ...[
                    const SizedBox(height: 28),
                    WebMediaReveal(
                      duration: const Duration(milliseconds: 900),
                      child: AppImage(
                        url: image,
                        aspectRatio: 1.7,
                      ),
                    ),
                  ],
                  for (final image in journal.additionalImageBase64)
                    if (editorialImageDataUrl(image) != null) ...[
                      const SizedBox(height: 28),
                      WebMediaReveal(
                        duration: const Duration(milliseconds: 900),
                        child: AppImage(
                          url: editorialImageDataUrl(image)!,
                          aspectRatio: 1.7,
                        ),
                      ),
                    ],
                  if (related.isNotEmpty) ...[
                    const SizedBox(height: 52),
                    const Divider(),
                    const SizedBox(height: 16),
                    WebReveal(
                      duration: const Duration(milliseconds: 600),
                      offset: 18,
                      scaleFrom: 1.0,
                      child: Text(
                        'RELATED ITEMS',
                        style: AppTypography.serif(fontSize: 30),
                      ),
                    ),
                    const SizedBox(height: 18),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: related.length,
                      gridDelegate:
                      SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: narrow ? 2 : 3,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 28,
                        childAspectRatio: 0.62,
                      ),
                      findChildIndexCallback: (key) {
                        if (key is! ValueKey<String>) {
                          return null;
                        }

                        final index = related.indexWhere(
                              (product) => product.id == key.value,
                        );

                        return index < 0 ? null : index;
                      },
                      itemBuilder: (_, index) => WebReveal(
                        key: ValueKey(related[index].id),
                        delay: Duration(
                          milliseconds: (index % (narrow ? 2 : 3)) * 50,
                        ),
                        duration: const Duration(milliseconds: 760),
                        offset: 30,
                        scaleFrom: 0.995,
                        child: ProductCard(
                          product: related[index],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}