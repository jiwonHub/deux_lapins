import 'package:deux_lapins/app/app_routes.dart';
import 'package:deux_lapins/core/network/customer_error.dart';
import 'package:deux_lapins/core/network/customer_error.dart';
import 'package:deux_lapins/core/responsive/app_breakpoints.dart';
import 'package:deux_lapins/core/theme/app_theme.dart';
import 'package:deux_lapins/core/theme/app_typography.dart';
import 'package:deux_lapins/shared/widgets/section_heading.dart';
import 'package:deux_lapins/shared/widgets/web_media_reveal.dart';
import 'package:deux_lapins/shared/widgets/web_reveal.dart';
import 'package:deux_lapins/shared/widgets/web_split_editorial.dart';
import 'package:deux_lapins/features/products/presentation/viewmodels/catalog_view_model.dart';
import 'package:deux_lapins/features/home/presentation/viewmodels/home_view_model.dart';
import 'package:deux_lapins/features/home/domain/models/home_content.dart';
import 'package:deux_lapins/features/products/presentation/widgets/product_card.dart';
import 'package:deux_lapins/features/products/domain/models/product.dart';
import 'package:deux_lapins/app/widgets/storefront_scroll_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:deux_lapins/shared/widgets/web_cinematic_hero.dart';
import 'package:deux_lapins/shared/widgets/web_parallax_media.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(catalogViewModelProvider);
    final homeResult = ref.watch(publicHomeContentProvider);
    final width = MediaQuery.sizeOf(context).width;
    final mobile = width < AppBreakpoints.mobile;
    final desktop = width >= AppBreakpoints.desktop;

    if (state.loading) {
      return const Center(
        child: CircularProgressIndicator(
          strokeWidth: 1.2,
        ),
      );
    }

    if (homeResult.isLoading) {
      return const Center(
        child: CircularProgressIndicator(strokeWidth: 1.2),
      );
    }

    if (homeResult.hasError) {
      return Center(
        child: TextButton(
          onPressed: () => ref.invalidate(publicHomeContentProvider),
          child: Text(
            CustomerError.message(
              homeResult.error,
              fallback: '쇼핑몰 정보를 불러오지 못했습니다. 다시 시도해주세요.',
            ),
          ),
        ),
      );
    }

    final home = homeResult.asData?.value;
    final products = state.products.where((product) => product.isVisible).toList();
    final bestProducts = products.where((product) => product.isBest).take(4).toList();

    final arrivals = home?.sectionFor('new_arrivals');
    final classic = home?.sectionFor('classic');
    final work = home?.sectionFor('work');

    final serverArrivalProducts = arrivals?.products
        .where((product) => product.isVisible)
        .toList(growable: false) ??
        <Product>[];

    final newProducts = serverArrivalProducts.isNotEmpty
        ? serverArrivalProducts
        : <Product>[
      if (home?.newArrivalProductIds.isNotEmpty == true)
        for (final id in home!.newArrivalProductIds)
          ...products.where((product) => product.id == id)
      else
        ...products.where((product) => product.isNew).take(4),
    ];

    var sectionNumber = 0;

    String nextSectionIndex() {
      sectionNumber++;
      return '${sectionNumber.toString().padLeft(2, '0')}.';
    }

    return StorefrontScrollView(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          mobile ? 16 : 32,
          0,
          mobile ? 16 : 32,
          mobile ? 56 : 108,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (home?.hero.visible == true) ...[
              WebCinematicHero(
                videoDataUrl: home!.hero.videoDataUrl,
                imageUrl: home.hero.imageDataUrl ?? '',
                eyebrow: home.hero.subText,
                title: home.hero.mainText,
                actionLabel: home.hero.buttonText,
                onTap: () => _openHomeRoute(
                  context,
                  home.hero.buttonRoute,
                  AppRoutePath.newItems,
                ),
              ),
              SizedBox(height: mobile ? 50 : 96),
            ],
            if (newProducts.isNotEmpty) ...[
              WebReveal(
                child: SectionHeading(
                  index: nextSectionIndex(),
                  title: arrivals?.mainText.isNotEmpty == true
                      ? arrivals!.mainText
                      : 'New Arrivals',
                  trailing: TextButton(
                    onPressed: () => _openHomeRoute(
                      context,
                      arrivals?.buttonRoute ?? '',
                      AppRoutePath.newItems,
                    ),
                    child: Text(
                      arrivals?.buttonText.isNotEmpty == true
                          ? arrivals!.buttonText
                          : '전체 보기  →',
                    ),
                  ),
                ),
              ),
              if (arrivals?.subText.isNotEmpty == true) ...[
                const SizedBox(height: 12),
                Text(
                  arrivals!.subText,
                  style: AppTypography.body(
                    fontSize: 12,
                    color: AppTheme.muted,
                  ),
                ),
              ],
              SizedBox(height: mobile ? 18 : 24),
              if (arrivals?.mediaUrl?.isNotEmpty == true) ...[
                WebCinematicHero(
                  imageUrl: arrivals!.mediaType == 'video'
                      ? ''
                      : arrivals.mediaUrl!,
                  videoDataUrl: arrivals.mediaType == 'video'
                      ? arrivals.mediaUrl
                      : null,
                  eyebrow: arrivals.subText,
                  title: arrivals.mainText,
                  actionLabel: arrivals.buttonText.isNotEmpty
                      ? arrivals.buttonText
                      : '상품 보기',
                  onTap: () => _openHomeRoute(
                    context,
                    arrivals.buttonRoute,
                    AppRoutePath.newItems,
                  ),
                ),
                const SizedBox(height: 24),
              ],
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: newProducts.take(mobile ? 2 : 4).length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: mobile ? 1 : 2,
                  crossAxisSpacing: 24,
                  mainAxisSpacing: 40,
                  childAspectRatio: mobile ? 0.69 : 0.72,
                ),
                itemBuilder: (_, index) => WebReveal(
                  delay: Duration(
                    milliseconds: index * 70,
                  ),
                  child: ProductCard(
                    product: newProducts[index],
                  ),
                ),
              ),
              SizedBox(height: mobile ? 64 : 118),
            ],
            if (bestProducts.isNotEmpty) ...[
              WebReveal(
                child: SectionHeading(
                  index: nextSectionIndex(),
                  title: 'Best Sellers',
                ),
              ),
              SizedBox(height: mobile ? 18 : 24),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: bestProducts.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: mobile ? 2 : 4,
                  crossAxisSpacing: mobile ? 10 : 16,
                  mainAxisSpacing: 30,
                  childAspectRatio: mobile ? 0.60 : 0.61,
                ),
                itemBuilder: (_, index) => WebReveal(
                  delay: Duration(
                    milliseconds: index * 55,
                  ),
                  child: ProductCard(
                    product: bestProducts[index],
                  ),
                ),
              ),
              SizedBox(height: mobile ? 72 : 142),
            ],
            if (home?.classicVisible == true) ...[
              _editorialSection(
                context,
                section: classic,
                fallbackImage: classic?.mediaType == 'video'
                    ? ''
                    : home!.classicImageDataUrl ?? '',
                eyebrow: '${nextSectionIndex()}  THE EDIT  /  REFINED UTILITY',
                defaultTitle: 'Shape first.\nDetail later.',
                defaultBody:
                '절제된 구조와 부드러운 볼륨, 손끝에 느껴지는 질감에 집중했습니다. 과장하지 않은 실루엣이 자연스럽게 정돈되고, 입을수록 고유한 분위기가 더해지는 옷을 제안합니다.',
                defaultButton: '에디트 보기',
              ),
              SizedBox(height: mobile ? 72 : 142),
            ],
            if (products.isNotEmpty) ...[
              WebReveal(
                child: SectionHeading(
                  index: nextSectionIndex(),
                  title: 'Editor’s Selection',
                ),
              ),
              SizedBox(height: mobile ? 18 : 24),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: products.length >= 6 ? 3 : products.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: mobile ? 1 : 3,
                  crossAxisSpacing: 20,
                  mainAxisSpacing: 34,
                  childAspectRatio: mobile ? 0.68 : 0.67,
                ),
                itemBuilder: (_, index) => WebReveal(
                  delay: Duration(
                    milliseconds: index * 80,
                  ),
                  child: ProductCard(
                    product: products[(index + 2) % products.length],
                  ),
                ),
              ),
              SizedBox(height: mobile ? 74 : 146),
            ],
            if (home?.sectionFor('collection_statement') case final section?)
              if (section.mediaType != 'video' &&
                  section.mediaUrl?.isNotEmpty == true) ...[
                WebReveal(
                  duration: const Duration(milliseconds: 450),
                  offset: 16,
                  scaleFrom: 1.0,
                  child: _CollectionStatement(
                    desktop: desktop,
                    imageUrl: section.mediaUrl!,
                    onTap: () => _openHomeRoute(
                      context,
                      section.buttonRoute,
                      AppRoutePath.journal,
                    ),
                  ),
                ),
                SizedBox(height: mobile ? 74 : 140),
              ],
            if (home?.workVisible == true) ...[
              _editorialSection(
                context,
                section: work,
                reverse: true,
                fallbackImage: work?.mediaType == 'video'
                    ? ''
                    : home!.workImageDataUrl ?? '',
                eyebrow: '${nextSectionIndex()}  THE STORY  /  SUBTLE STREET',
                defaultTitle: 'Made to move.\nBuilt to remain.',
                defaultBody:
                '움직임에 따라 옷의 인상은 달라집니다. 길게 떨어지는 선과 차분한 레이어, 균형 잡힌 비율이 장식보다 실루엣 자체를 천천히 드러내도록 설계했습니다.',
                defaultButton: '스토리 보기',
              ),
              SizedBox(height: mobile ? 70 : 136),
            ],

            for (final section
            in home?.sections ?? const <PublicHomeSection>[])
              if (!const {
                'main_banner',
                'new_arrivals',
                'classic',
                'work',
              }.contains(section.contentKey) &&
                  !(section.contentKey == 'collection_statement' &&
                      section.mediaType != 'video' &&
                      section.mediaUrl?.isNotEmpty == true) &&
                  (section.products.any((product) => product.isVisible) ||
                      (section.products.isEmpty &&
                          (section.mediaUrl?.isNotEmpty == true ||
                              section.mainText.isNotEmpty ||
                              section.subText.isNotEmpty)))) ...[
                _additionalHomeSection(context, section, mobile),
                SizedBox(height: mobile ? 56 : 100),
              ],
          ],
        ),
      ),
    );
  }

  void _openHomeRoute(
      BuildContext context,
      String route,
      String fallback,
      ) {
    final value = route.trim();

    if (value.isEmpty || !value.startsWith('/') || value.startsWith('//')) {
      context.go(fallback);
      return;
    }

    context.go(value == '/products' ? AppRoutePath.allItems : value);
  }

  Widget _editorialSection(
      BuildContext context, {
        required PublicHomeSection? section,
        required String fallbackImage,
        required String eyebrow,
        required String defaultTitle,
        required String defaultBody,
        required String defaultButton,
        bool reverse = false,
      }) {
    final title = section?.mainText.isNotEmpty == true
        ? section!.mainText
        : defaultTitle;
    final body = section?.subText.isNotEmpty == true
        ? section!.subText
        : defaultBody;
    final button = section?.buttonText.isNotEmpty == true
        ? section!.buttonText
        : defaultButton;
    final media = section?.mediaUrl?.isNotEmpty == true
        ? section!.mediaUrl!
        : fallbackImage;

    if (section?.mediaType == 'video') {
      return WebCinematicHero(
        imageUrl: fallbackImage,
        videoDataUrl: section!.mediaUrl,
        eyebrow: eyebrow,
        title: title,
        actionLabel: button,
        onTap: () => _openHomeRoute(
          context,
          section.buttonRoute,
          AppRoutePath.journal,
        ),
      );
    }

    return WebSplitEditorial(
      reverse: reverse,
      imageUrl: media,
      eyebrow: eyebrow,
      title: title,
      body: body,
      actionLabel: button,
      onTap: () => _openHomeRoute(
        context,
        section?.buttonRoute ?? '',
        AppRoutePath.journal,
      ),
    );
  }

  Widget _additionalHomeSection(
      BuildContext context,
      PublicHomeSection section,
      bool mobile,
      ) {
    final products = section.products
        .where((product) => product.isVisible)
        .toList(growable: false);

    final title = section.mainText.isNotEmpty
        ? section.mainText
        : section.contentKey;

    if (products.isNotEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeading(
            title: title,
            trailing: section.buttonText.isEmpty
                ? null
                : TextButton(
              onPressed: () => _openHomeRoute(
                context,
                section.buttonRoute,
                AppRoutePath.allItems,
              ),
              child: Text(section.buttonText),
            ),
          ),
          if (section.subText.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(section.subText),
          ],
          const SizedBox(height: 24),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: products.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: mobile ? 2 : 4,
              crossAxisSpacing: 16,
              mainAxisSpacing: 28,
              childAspectRatio: 0.61,
            ),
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
      );
    }

    if (section.mediaUrl?.isNotEmpty == true) {
      return _editorialSection(
        context,
        section: section,
        fallbackImage: section.mediaType == 'video'
            ? ''
            : section.mediaUrl!,
        eyebrow: section.contentKey.toUpperCase(),
        defaultTitle: title,
        defaultBody: section.subText,
        defaultButton: '자세히 보기',
      );
    }

    if (section.mainText.isEmpty && section.subText.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeading(title: title),
        if (section.subText.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(section.subText),
        ],
        if (section.buttonText.isNotEmpty)
          TextButton(
            onPressed: () => _openHomeRoute(
              context,
              section.buttonRoute,
              AppRoutePath.allItems,
            ),
            child: Text(section.buttonText),
          ),
      ],
    );
  }
}

class _CollectionStatement extends StatefulWidget {
  const _CollectionStatement({
    required this.desktop,
    required this.imageUrl,
    required this.onTap,
  });

  final bool desktop;
  final String imageUrl;
  final VoidCallback onTap;

  @override
  State<_CollectionStatement> createState() => _CollectionStatementState();
}

class _CollectionStatementState extends State<_CollectionStatement> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Stack(
          alignment: Alignment.center,
          children: [
            WebParallaxMedia(
              url: widget.imageUrl,
              aspectRatio: 2.10,
              strength: 20,
              scale: 1.05,
            ),
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0x26000000),
                      Color(0x59000000),
                      Color(0x33000000),
                    ],
                    stops: [0.0, 0.5, 1.0],
                  ),
                ),
              ),
            ),
            Positioned(
              left: widget.desktop ? 38 : 20,
              right: widget.desktop ? 38 : 20,
              top: widget.desktop ? 34 : 20,
              child: Row(
                children: [
                  Text(
                    'COLLECTION  /  AW26',
                    style: AppTypography.label(
                      fontSize: 8.5,
                      letterSpacing: 1.85,
                      color: Colors.white,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'DEUX LAPINS',
                    style: AppTypography.label(
                      fontSize: 8.5,
                      letterSpacing: 1.7,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: widget.desktop ? 42 : 20,
                vertical: widget.desktop ? 74 : 42,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'A Quiet Heritage',
                    textAlign: TextAlign.center,
                    style: AppTypography.serif(
                      color: Colors.white,
                      fontSize: widget.desktop ? 64 : 38,
                      height: 0.92,
                      letterSpacing: 0.25,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  SizedBox(height: widget.desktop ? 13 : 9),
                  Text(
                    'FORM / FUNCTION / TIME',
                    style: AppTypography.label(
                      fontSize: 8.5,
                      letterSpacing: 2.1,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: widget.desktop ? 26 : 18),
                  AnimatedContainer(
                    duration: MediaQuery.of(context).disableAnimations
                        ? Duration.zero
                        : const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    width: _hovered && widget.desktop ? 170 : 64,
                    height: 1,
                    color: Colors.white,
                  ),
                  const SizedBox(height: 14),
                  AnimatedOpacity(
                    duration: MediaQuery.of(context).disableAnimations
                        ? Duration.zero
                        : const Duration(milliseconds: 180),
                    opacity: _hovered || !widget.desktop ? 1.0 : 0.8,
                    child: Text(
                      'EXPLORE THE JOURNAL  →',
                      style: AppTypography.label(
                        fontSize: 9,
                        letterSpacing: 1.65,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
