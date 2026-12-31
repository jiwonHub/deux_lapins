import 'dart:async';
import 'package:deux_lapins/core/network/customer_error.dart';
import 'package:deux_lapins/shared/widgets/app_notice.dart';
import 'dart:convert';

import 'package:deux_lapins/app/app_routes.dart';
import 'package:deux_lapins/features/products/presentation/viewmodels/recently_viewed_view_model.dart';
import 'package:deux_lapins/features/store_settings/presentation/viewmodels/store_settings_view_model.dart';
import 'package:deux_lapins/core/theme/app_theme.dart';
import 'package:deux_lapins/core/theme/app_typography.dart';
import 'package:deux_lapins/shared/utils/price_formatter.dart';
import 'package:deux_lapins/shared/utils/product_label_formatter.dart';
import 'package:deux_lapins/shared/widgets/app_image.dart';
import 'package:deux_lapins/shared/widgets/web_media_reveal.dart';
import 'package:deux_lapins/features/cart/presentation/viewmodels/cart_view_model.dart';
import 'package:deux_lapins/features/auth/presentation/viewmodels/auth_view_model.dart';
import 'package:deux_lapins/features/checkout/presentation/viewmodels/checkout_view_model.dart';
import 'package:deux_lapins/features/products/domain/models/product.dart';
import 'package:deux_lapins/features/products/domain/models/selected_product_option.dart';
import 'package:deux_lapins/features/products/presentation/viewmodels/catalog_view_model.dart';
import 'package:deux_lapins/features/products/presentation/widgets/product_inquiries_section.dart';
import 'package:deux_lapins/features/products/presentation/widgets/related_products_section.dart';
import 'package:deux_lapins/features/products/presentation/widgets/product_share_button.dart';
import 'package:deux_lapins/features/wishlist/presentation/viewmodels/wishlist_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/widgets/storefront_scroll_view.dart';
import '../../../../core/theme/app_motion.dart';

class ProductDetailPage extends ConsumerStatefulWidget {
  const ProductDetailPage({super.key, required this.productId});

  final String? productId;

  @override
  ConsumerState<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends ConsumerState<ProductDetailPage> {
  String? _size;
  String? _color;
  final Map<String, int> _selectedQuantities = {};
  int _imageIndex = 0;
  int? _pendingImageIndex;
  int _imageRequestVersion = 0;
  late Future<Product?> _productFuture;

  @override
  void initState() {
    super.initState();
    _fetchProduct();
  }

  @override
  void didUpdateWidget(covariant ProductDetailPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.productId != widget.productId) {
      _size = null;
      _color = null;
      _selectedQuantities.clear();
      _imageIndex = 0;
      _pendingImageIndex = null;
      _imageRequestVersion++;
      _fetchProduct();
    }
  }

  Future<void> _selectImage(
      List<String> images,
      int index,
      ) async {
    if (index < 0 || index >= images.length) {
      return;
    }

    if (_pendingImageIndex == index) {
      return;
    }

    final requestVersion = ++_imageRequestVersion;

    if (index == _imageIndex) {
      setState(() => _pendingImageIndex = null);
      return;
    }

    setState(() => _pendingImageIndex = index);

    final url = images[index];
    bool failed = false;

    try {
      final ImageProvider provider;

      if (url.startsWith('data:image/') &&
          url.contains(';base64,')) {
        provider = MemoryImage(
          base64Decode(
            url.substring(url.indexOf(',') + 1),
          ),
        );
      } else {
        provider = NetworkImage(url);
      }

      await precacheImage(
        provider,
        context,
        onError: (error, stackTrace) {
          failed = true;
        },
      );

      if (!mounted ||
          requestVersion != _imageRequestVersion) {
        return;
      }

      if (failed) {
        throw StateError('이미지 로딩 실패');
      }

      setState(() {
        _imageIndex = index;
        _pendingImageIndex = null;
      });
    } catch (_) {
      if (!mounted ||
          requestVersion != _imageRequestVersion) {
        return;
      }

      setState(() => _pendingImageIndex = null);

      AppNotice.failure('이미지를 불러올 수 없습니다.');
    }
  }

  void _fetchProduct() {
    final id = widget.productId;
    _productFuture = id == null || id.isEmpty
        ? Future<Product?>.value(null)
        : ref.read(catalogViewModelProvider.notifier).fetchProduct(id);

    if (id != null && id.isNotEmpty) {
      unawaited(_recordRecentlyViewed(_productFuture, id));
    }
  }

  Future<void> _recordRecentlyViewed(
    Future<Product?> productFuture,
    String productId,
  ) async {
    Product? product;

    try {
      product = await productFuture;
    } catch (_) {
      // 상품 조회 실패는 기존 FutureBuilder에서 처리한다.
      return;
    }

    if (!mounted ||
        widget.productId != productId ||
        product == null ||
        !product.isVisible) {
      return;
    }

    try {
      await ref
          .read(recentlyViewedViewModelProvider.notifier)
          .record(product.id);
    } catch (error) {
      debugPrint('[RecentlyViewed] 상품 조회 기록 저장 실패');
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Product?>(
      future: _productFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(
            child: CircularProgressIndicator(strokeWidth: 1.2),
          );
        }
        if (snapshot.hasError) {
          return Center(
            child: Text(
              CustomerError.message(
                snapshot.error,
                fallback: '상품을 불러오지 못했습니다. 다시 시도해주세요.',
              ),
            ),
          );
        }
        final product = snapshot.data;
        if (product == null) {
          return const Center(child: Text('존재하지 않거나 비공개된 상품입니다.'));
        }
        if (product.colors.isEmpty || product.sizes.isEmpty) {
          return const Center(child: Text('구매 옵션이 등록되지 않았습니다.'));
        }

        // 색상을 고르기 전에는 사이즈 선택을 열지 않는다.
        final width = MediaQuery.sizeOf(context).width;
        final mobile = width < 900;
        return mobile ? _mobile(product) : _desktop(product);
      },
    );
  }

  void _showImageZoom(String url) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black87,
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: AppTheme.background,
          insetPadding: const EdgeInsets.all(24),
          shape: const RoundedRectangleBorder(),
          child: SizedBox(
            width: 850,
            height: MediaQuery.sizeOf(dialogContext).height * 0.85,
            child: Stack(
              fit: StackFit.expand,
              children: [
                InteractiveViewer(
                  minScale: 1,
                  maxScale: 4,
                  child: AppImage(
                    url: url,
                    fit: BoxFit.contain,
                  ),
                ),
                Positioned(
                  top: 12,
                  right: 12,
                  child: IconButton(
                    tooltip: '이미지 확대 닫기',
                    onPressed: () =>
                        Navigator.of(dialogContext).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 16,
                  child: IgnorePointer(
                    child: Center(
                      child: Text(
                        'SCROLL TO ZOOM',
                        style: AppTypography.label(
                          fontSize: 9,
                          letterSpacing: 1.6,
                          color: AppTheme.muted,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _desktop(Product product) {
    final images = [
      product.imageUrl,
      product.hoverImageUrl,
      ...product.detailImageUrls,
    ]
        .where((url) => url.trim().isNotEmpty)
        .toSet()
        .toList(growable: false);

    return StorefrontScrollView(
      padding: const EdgeInsets.fromLTRB(30, 26, 34, 76),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'COLLECTION  /  ${product.category.toUpperCase()}',
                style: AppTypography.label(
                  fontSize: 8.5,
                  letterSpacing: 1.55,
                  color: AppTheme.muted,
                ),
              ),
              const Spacer(),
              Text(
                'DEUX LAPINS  /  2026',
                style: AppTypography.label(
                  fontSize: 8.5,
                  letterSpacing: 1.45,
                  color: AppTheme.muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(height: 1),
          const SizedBox(height: 24),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 82,
                child: Column(
                  children: List.generate(images.length, (index) {
                    final selected = index == _imageIndex;

                    final pending = _pendingImageIndex == index;

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Semantics(
                        button: true,
                        selected: selected,
                        label: '상품 이미지 ${index + 1}',
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            mouseCursor: SystemMouseCursors.click,
                            onTap: () => _selectImage(images, index),
                            hoverColor: AppTheme.soft,
                            focusColor: AppTheme.soft,
                            child: AnimatedContainer(
                              duration: AppMotion.resolve(
                                context,
                                AppMotion.imageFade,
                              ),
                              curve: AppMotion.standardCurve,
                              padding: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: selected || pending
                                      ? AppTheme.text
                                      : Colors.transparent,
                                  width: 1,
                                ),
                              ),
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  AnimatedOpacity(
                                    duration: AppMotion.resolve(
                                      context,
                                      AppMotion.imageFade,
                                    ),
                                    opacity: selected ? 1.0 : 0.72,
                                    child: AppImage(
                                      url: images[index],
                                      aspectRatio: 0.78,
                                    ),
                                  ),
                                  if (pending)
                                    const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 1.2,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                flex: 7,
                child: WebMediaReveal(
                  child: AspectRatio(
                    aspectRatio: 0.82,
                    child: ClipRect(
                      child: images.isEmpty
                          ? const ColoredBox(
                        color: AppTheme.soft,
                        child: Center(
                          child: Icon(
                            Icons.image_outlined,
                            color: AppTheme.muted,
                            size: 30,
                          ),
                        ),
                      )
                          : Stack(
                        fit: StackFit.expand,
                        children: [
                          MouseRegion(
                            cursor: SystemMouseCursors.zoomIn,
                            child: GestureDetector(
                              onTap: () => _showImageZoom(
                                images[_imageIndex],
                              ),
                              child: AnimatedSwitcher(
                                duration: AppMotion.resolve(
                                  context,
                                  const Duration(
                                    milliseconds: 420,
                                  ),
                                ),
                                switchInCurve:
                                Curves.easeOutCubic,
                                switchOutCurve:
                                Curves.easeOutCubic,
                                child: AppImage(
                                  key: ValueKey(
                                    images[_imageIndex],
                                  ),
                                  url: images[_imageIndex],
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            right: 12,
                            bottom: 12,
                            child: Material(
                              color: AppTheme.background,
                              child: IconButton(
                                tooltip: '이미지 확대',
                                onPressed: () =>
                                    _showImageZoom(
                                      images[_imageIndex],
                                    ),
                                icon: const Icon(
                                  Icons.zoom_in,
                                  size: 20,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 48),
              Expanded(
                flex: 4,
                child: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: _buyPanel(product),
                ),
              ),
            ],
          ),
          const SizedBox(height: 56),
          const Divider(height: 1),
          const SizedBox(height: 22),
          ProductInquiriesSection(
            key: ValueKey(product.id),
            product: product,
          ),
          RelatedProductsSection(product: product),
        ],
      ),
    );
  }

  Widget _mobile(Product product) {
    return StorefrontScrollView(
      padding: const EdgeInsets.only(bottom: 54),
      child: Column(
        children: [
          _MobileProductGallery(key: ValueKey(product.id), product: product),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 30, 20, 0),
            child: _buyPanel(product, mobile: true),
          ),
          const SizedBox(height: 40),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: ProductInquiriesSection(
              key: ValueKey(product.id),
              product: product,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: RelatedProductsSection(product: product),
          ),
        ],
      ),
    );
  }

  Widget _buyPanel(Product product, {bool mobile = false}) {
    final wishlistState = ref.watch(wishlistViewModelProvider);
    final cartState = ref.watch(cartViewModelProvider);
    final auth = ref.watch(authViewModelProvider);
    final storeSettings = ref.watch(storeSettingsViewModelProvider);
    final wished = wishlistState.contains(product.id);
    final selectedOptions = product.variants
        .where((variant) => (_selectedQuantities[variant.id] ?? 0) > 0)
        .map(
          (variant) => SelectedProductOption(
            variant: variant,
            quantity: _selectedQuantities[variant.id]!,
          ),
        )
        .toList(growable: false);
    final totalQuantity = selectedOptions.fold<int>(
      0,
      (sum, option) => sum + option.quantity,
    );

    final selectedTotal = selectedOptions.fold<int>(
      0,
      (sum, option) => sum + option.lineAmount(product),
    );

    final canAdd = !product.isSoldOut && selectedOptions.isNotEmpty;
    final canRequestCart = canAdd && !cartState.loading && !cartState.saving;
    final canRequestWishlist =
        auth.isLoggedIn && !wishlistState.loading && !wishlistState.saving;

    final productInfo = <String>[
      if (product.material.isNotEmpty) '소재: ${product.material}',
      if (product.fit.isNotEmpty) '핏: ${product.fit}',
      if (product.detail.isNotEmpty) '상세 정보: ${product.detail}',
      if (product.care.isNotEmpty) '세탁 방법: ${product.care}',
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                product.brand,
                style: AppTypography.label(
                  fontSize: 10,
                  letterSpacing: 1.5,
                  color: AppTheme.muted,
                ),
              ),
            ),
            ProductShareButton(product: product),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          product.name.toUpperCase(),
          style: AppTypography.serif(
            fontSize: 36,
            height: 0.94,
            letterSpacing: 0.1,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (product.originalPrice != null &&
                product.originalPrice! > product.price)
              Text(
                formatPrice(product.originalPrice!),
                style: const TextStyle(
                  fontSize: 12,
                  color: AppTheme.muted,
                  decoration: TextDecoration.lineThrough,
                ),
              ),
            Text(
              formatPrice(product.price),
              style: const TextStyle(fontSize: 13, letterSpacing: 0.2),
            ),
          ],
        ),
        const SizedBox(height: 26),
        const Divider(height: 1),
        const SizedBox(height: 20),
        Text(
          product.description,
          style: AppTypography.body(
            fontSize: 12.5,
            height: 1.7,
            color: AppTheme.muted,
          ),
        ),
        const SizedBox(height: 28),
        Text(
          '색상',
          style: AppTypography.label(fontSize: 9, letterSpacing: 1.45),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: product.colors.map((color) {
            final selected = _color == color;
            final hex = product.colorHexFor(color);

            final swatch = hex == null
                ? null
                : Color(
              0xFF000000 |
              int.parse(hex.substring(1), radix: 16),
            );

            return MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                onTap: cartState.saving
                    ? null
                    : () => setState(() {
                        _color = color;
                        _size = null;
                      }),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (swatch != null)
                      AnimatedContainer(
                        duration: AppMotion.resolve(
                          context,
                          AppMotion.imageFade,
                      ),
                      curve: AppMotion.standardCurve,
                      width: 25,
                      height: 25,
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: selected ? AppTheme.text : AppTheme.line,
                          width: selected ? 1.2 : 0.8,
                        ),
                      ),
                      child: AnimatedScale(
                        duration: AppMotion.resolve(
                          context,
                          AppMotion.standard,
                        ),
                        curve: AppMotion.reduceMotion(context)
                            ? Curves.linear
                            : Curves.easeOutBack,
                        scale: selected &&
                            !AppMotion.reduceMotion(context)
                            ? 0.82
                            : 1.0,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: swatch,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ),
                    if (swatch != null)
                      const SizedBox(height: 5),
                    Container(
                      padding: swatch == null
                          ? const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      )
                          : EdgeInsets.zero,
                      decoration: swatch == null
                          ? BoxDecoration(
                        border: Border.all(
                          color: selected
                              ? AppTheme.text
                              : AppTheme.line,
                        ),
                      )
                          : null,
                      child: Text(
                        formatProductColor(color),
                        style: AppTypography.label(
                          fontSize: 7.5,
                          letterSpacing: 0.7,
                          color: selected
                              ? AppTheme.text
                              : AppTheme.muted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
        if (_color != null) ...[
          const SizedBox(height: 25),
          Text(
            '사이즈 · 선택 시 아래 목록에 추가됩니다',
            style: AppTypography.label(fontSize: 9, letterSpacing: 1.15),
          ),
          const SizedBox(height: 11),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: product.sizes.map((size) {
              final option = product.variantFor(_color, size);
              final unavailable = option == null || option.isSoldOut;
              final selectedQuantity = option == null
                  ? 0
                  : (_selectedQuantities[option.id] ?? 0);
              final maxed =
                  option != null &&
                  option.stockQuantity >= 0 &&
                  selectedQuantity >= option.stockQuantity;
              final selected = selectedQuantity > 0;

              return GestureDetector(
                onTap: cartState.saving || unavailable || maxed
                    ? null
                    : () => setState(() {
                        _size = size;
                        _selectedQuantities[option!.id] = selectedQuantity + 1;
                      }),
                child: AnimatedContainer(
                  duration: AppMotion.resolve(
                    context,
                    AppMotion.imageFade,
                  ),
                  curve: AppMotion.emphasizedCurve,
                  constraints: const BoxConstraints(minWidth: 42),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: selected ? AppTheme.text : Colors.transparent,
                    border: Border.all(
                      color: selected ? AppTheme.text : AppTheme.line,
                      width: 0.8,
                    ),
                  ),
                  child: Text(
                    unavailable
                        ? '$size · 품절'
                        : maxed
                        ? '$size · 수량 한도'
                        : size,
                    textAlign: TextAlign.center,
                    style: AppTypography.label(
                      fontSize: 9,
                      letterSpacing: 0.6,
                      color: selected
                          ? AppTheme.background
                          : unavailable || maxed
                          ? AppTheme.muted
                          : AppTheme.text,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
        if (selectedOptions.isNotEmpty) ...[
          const SizedBox(height: 26),
          const Divider(height: 1),
          const SizedBox(height: 14),
          Text(
            '선택한 옵션 · $totalQuantity개',
            style: AppTypography.label(fontSize: 10, letterSpacing: 1.0),
          ),
          const SizedBox(height: 10),
          ...selectedOptions.map(
            (option) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  if (!mobile) {
                    return Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${formatProductColor(option.variant.color)} / ${option.variant.size}',
                                style: AppTypography.body(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                '단가 ${formatPrice(option.unitPrice(product))}',
                                style: AppTypography.body(
                                  fontSize: 11,
                                  color: AppTheme.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: '수량 감소',
                          icon: const Icon(Icons.remove, size: 15),
                          onPressed: cartState.saving
                              ? null
                              : () => setState(() {
                            final next = option.quantity - 1;
                            if (next == 0) {
                              _selectedQuantities.remove(option.variantId);
                            } else {
                              _selectedQuantities[option.variantId] = next;
                            }
                          }),
                        ),
                        Text('${option.quantity}'),
                        IconButton(
                          tooltip: '수량 증가',
                          icon: const Icon(Icons.add, size: 15),
                          onPressed: cartState.saving ||
                              (option.variant.stockQuantity >= 0 &&
                                  option.quantity >= option.variant.stockQuantity)
                              ? null
                              : () => setState(() {
                            _selectedQuantities[option.variantId] =
                                option.quantity + 1;
                          }),
                        ),
                        Text(
                          formatPrice(option.lineAmount(product)),
                          style: AppTypography.body(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        IconButton(
                          tooltip: '옵션 삭제',
                          icon: const Icon(Icons.close, size: 16),
                          onPressed: cartState.saving
                              ? null
                              : () => setState(
                                () => _selectedQuantities.remove(option.variantId),
                          ),
                        ),
                      ],
                    );
                  }

                  final compact = constraints.maxWidth < 440;

                  final details = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${formatProductColor(option.variant.color)} / ${option.variant.size}',
                        style: AppTypography.body(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '단가 ${formatPrice(option.unitPrice(product))}',
                        style: AppTypography.body(
                          fontSize: 11,
                          color: AppTheme.muted,
                        ),
                      ),
                    ],
                  );

                  final controls = SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: '수량 감소',
                              icon: const Icon(Icons.remove, size: 15),
                              onPressed: cartState.saving
                                  ? null
                                  : () => setState(() {
                                      final next = option.quantity - 1;

                                      if (next == 0) {
                                        _selectedQuantities.remove(
                                          option.variantId,
                                        );
                                      } else {
                                        _selectedQuantities[option.variantId] =
                                            next;
                                      }
                                    }),
                            ),
                            Text('${option.quantity}'),
                            IconButton(
                              tooltip: '수량 증가',
                              icon: const Icon(Icons.add, size: 15),
                              onPressed:
                                  cartState.saving ||
                                      (option.variant.stockQuantity >= 0 &&
                                          option.quantity >=
                                              option.variant.stockQuantity)
                                  ? null
                                  : () => setState(() {
                                      _selectedQuantities[option.variantId] =
                                          option.quantity + 1;
                                    }),
                            ),
                          ],
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              formatPrice(option.lineAmount(product)),
                              style: AppTypography.body(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            IconButton(
                              tooltip: '옵션 삭제',
                              icon: const Icon(Icons.close, size: 16),
                              onPressed: cartState.saving
                                  ? null
                                  : () => setState(() {
                                      _selectedQuantities.remove(
                                        option.variantId,
                                      );
                                    }),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );

                  if (compact) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [details, const SizedBox(height: 4), controls],
                    );
                  }

                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(flex: 2, child: details),
                      const SizedBox(width: 8),
                      Expanded(flex: 3, child: controls),
                    ],
                  );
                },
              ),
            ),
          ),
          const Divider(height: 18),
          Align(
            alignment: Alignment.centerRight,
            child: AnimatedSwitcher(
              duration: AppMotion.resolve(
                context,
                AppMotion.standard,
              ),
              reverseDuration: AppMotion.resolve(
                context,
                AppMotion.micro,
              ),
              switchInCurve: AppMotion.standardCurve,
              switchOutCurve: Curves.easeIn,
              layoutBuilder: (currentChild, previousChildren) {
                return Stack(
                  alignment: Alignment.centerRight,
                  children: [
                    ...previousChildren,
                    if (currentChild != null) currentChild,
                  ],
                );
              },
              transitionBuilder: (child, animation) {
                return FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.2),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                );
              },
              child: Text(
                '합계  ${formatPrice(selectedTotal)}',
                key: ValueKey(selectedTotal),
                style: AppTypography.body(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.text,
                ),
              ),
            ),
          ),
        ] else ...[
          const SizedBox(height: 18),
          Text(
            _color == null ? '먼저 색상을 선택해주세요.' : '사이즈를 선택해주세요.',
            style: AppTypography.body(fontSize: 11, color: AppTheme.muted),
          ),
        ],
        const SizedBox(height: 30),
        SizedBox(
          width: double.infinity,
          height: 50,
          child: OutlinedButton(
            onPressed: !canRequestCart
                ? null
                : () async {
                    try {
                      await ref
                          .read(cartViewModelProvider.notifier)
                          .addOptions(product, selectedOptions);

                      if (!mounted) return;
                      setState(() {
                        _selectedQuantities.clear();
                        _size = null;
                        _color = null;
                      });

                      final goToCart = await showDialog<bool>(
                        context: context,
                        barrierColor: const Color(0x66000000),
                        animationStyle: AppMotion.dialogStyle(context),
                        builder: (dialogContext) => AlertDialog(
                          scrollable: true,
                          icon: TweenAnimationBuilder<double>(
                            tween: Tween<double>(
                              begin: 0.85,
                              end: 1.0,
                            ),
                            duration: AppMotion.resolve(
                              dialogContext,
                              AppMotion.moderate,
                            ),
                            curve: AppMotion.standardCurve,
                            builder: (context, value, child) {
                              return Transform.scale(
                                scale: value,
                                child: child,
                              );
                            },
                            child: const Icon(
                              Icons.check_circle_outline,
                              color: AppTheme.darkBrown,
                              size: 38,
                            ),
                          ),
                          title: Text(
                            'Added to Bag',
                            textAlign: TextAlign.center,
                            style: AppTypography.serif(
                              fontSize: 34,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          content: Text(
                            '선택한 상품을 장바구니에 담았습니다.',
                            textAlign: TextAlign.center,
                            style: AppTypography.body(
                              fontSize: 13,
                              color: AppTheme.muted,
                            ),
                          ),
                          actionsAlignment:
                          MainAxisAlignment.center,
                          actions: [
                            OutlinedButton(
                              onPressed: () =>
                                  Navigator.of(dialogContext).pop(false),
                              child: const Text('계속 쇼핑'),
                            ),
                            FilledButton(
                              onPressed: () =>
                                  Navigator.of(dialogContext).pop(true),
                              child: const Text('장바구니로 이동'),
                            ),
                          ],
                        ),
                      );

                      if (!mounted) return;

                      if (goToCart == true) {
                        context.go(AppRoutePath.cart);
                      }
                    } catch (error) {
                      if (!mounted) return;

                      AppNotice.error(
                        error,
                        fallback: '상품을 장바구니에 담지 못했습니다. 다시 시도해주세요.',
                      );
                    }
                  },
            child: AnimatedSwitcher(
              duration: AppMotion.resolve(
                context,
                AppMotion.fast,
              ),
              child: cartState.saving
                  ? const Row(
                key: ValueKey('saving'),
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 1.2,
                      color: AppTheme.muted,
                    ),
                  ),
                  SizedBox(width: 10),
                  Text('장바구니 처리 중'),
                ],
              )
                  : Row(
                key: const ValueKey('ready'),
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      canAdd
                          ? '선택한 옵션 모두 장바구니 담기'
                          : '옵션을 선택해주세요',
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Text('→'),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton(
            onPressed: !canAdd || cartState.saving
                ? null
                : () {
                    if (!auth.isLoggedIn) {
                      AppNotice.warning('구매하려면 먼저 로그인해주세요.');
                      context.go(AppRoutePath.login);
                      return;
                    }

                    try {
                      ref
                          .read(checkoutViewModelProvider.notifier)
                          .startDirectPurchaseOptions(product, selectedOptions);
                      context.go(AppRoutePath.checkout);
                    } catch (error) {
                      AppNotice.error(
                        error,
                        fallback: '구매 옵션을 확인하지 못했습니다. 다시 시도해주세요.',
                      );
                    }
                  },
            child: const Text('바로 구매'),
          ),
        ),
        if (auth.isLoggedIn) ...[
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: TextButton.icon(
              onPressed: !canRequestWishlist
                  ? null
                  : () async {
                      try {
                        await ref
                            .read(wishlistViewModelProvider.notifier)
                            .toggle(product);
                      } catch (error) {
                        if (!mounted) return;

                        AppNotice.error(
                          error,
                          fallback: '위시리스트를 변경하지 못했습니다. 다시 시도해주세요.',
                        );
                      }
                    },
              icon: AnimatedSwitcher(
                duration: AppMotion.resolve(
                  context,
                  const Duration(milliseconds: 250),
                ),
                reverseDuration: AppMotion.resolve(
                  context,
                  AppMotion.micro,
                ),
                switchInCurve: AppMotion.reduceMotion(context)
                    ? Curves.linear
                    : Curves.easeOutBack,
                switchOutCurve: Curves.easeIn,
                transitionBuilder: (child, animation) {
                  return ScaleTransition(
                    scale: animation,
                    child: child,
                  );
                },
                child: Icon(
                  wished
                      ? Icons.favorite
                      : Icons.favorite_border,
                  key: ValueKey(wished),
                  size: 17,
                ),
              ),
              label: Text(wished ? '저장됨' : '위시리스트에 추가'),
            ),
          ),
        ],
        const SizedBox(height: 24),
        const Divider(height: 1),
        _infoRow(
          '상품 정보',
          productInfo.isEmpty ? '등록된 추가 상품 정보가 없습니다.' : productInfo.join('\n'),
        ),
        _sizeSpecRow(product.sizeSpecs),
        _infoRow(
          '배송 안내',
          storeSettings.when(
            data: (settings) {
              final threshold = settings.freeShippingThreshold;
              final freeShipping = threshold == null
                  ? '무료배송 기준 없음'
                  : '${formatPrice(threshold)} 이상 무료배송';

              return [
                '기본 배송비 ${formatPrice(settings.shippingFee)}',
                freeShipping,
                '제주 추가 ${formatPrice(settings.jejuExtraFee)}',
                '도서산간 추가 ${formatPrice(settings.islandExtraFee)}',
                if (settings.carrier?.trim().isNotEmpty == true)
                  '택배사: ${settings.carrier == 'cj' ? 'CJ대한통운' : settings.carrier}',
                if (settings.originAddress?.trim().isNotEmpty == true)
                  '출고지: ${settings.originAddress}',
              ].join('\n');
            },
            loading: () => '배송 정보 조회 중...',
            error: (error, _) => CustomerError.message(
              error,
              fallback: '배송 정보를 불러오지 못했습니다.',
            ),
          ),
        ),
        _infoRow(
          '교환 및 반품',
          storeSettings.when(
            data: (settings) => [
              if (settings.defaultGuide?.trim().isNotEmpty == true)
                settings.defaultGuide!.trim()
              else
                '교환·반품 기준은 고객센터에 문의해주세요.',
              if (settings.returnAddress?.trim().isNotEmpty == true)
                '반송 주소: ${settings.returnAddress!.trim()}',
            ].join('\n'),
            loading: () => '안내 조회 중...',
            error: (error, _) => CustomerError.message(
              error,
              fallback: '안내 정보를 불러오지 못했습니다.',
            ),
          ),
        ),
        _infoRow(
          '고객센터',
          storeSettings.when(
            data: (settings) {
              final lines = [
                if (settings.csPhone?.trim().isNotEmpty == true)
                  '전화: ${settings.csPhone}',
                if (settings.csEmail?.trim().isNotEmpty == true)
                  '이메일: ${settings.csEmail}',
                if (settings.csHours?.trim().isNotEmpty == true)
                  '운영시간: ${settings.csHours}',
              ];
              return lines.isEmpty ? '고객센터 정보가 등록되지 않았습니다.' : lines.join('\n');
            },
            loading: () => '고객센터 정보 조회 중...',
            error: (error, _) => CustomerError.message(
              error,
              fallback: '고객센터 정보를 불러오지 못했습니다.',
            ),
          ),
        ),
        const SizedBox(height: 12),
        TextButton.icon(
          onPressed: () => openProductInquiryEditor(
            context,
            ref,
            product: product,
          ),
          icon: const Icon(Icons.chat_bubble_outline, size: 16),
          label: const Text('이 상품 문의하기'),
        ),
        const SizedBox(height: 16),
        TextButton(
          onPressed: () => context.go(AppRoutePath.cart),
          child: const Text('장바구니 보기  →'),
        ),
      ],
    );
  }

  Color _colorValue(String value) {
    switch (value.toLowerCase()) {
      case 'black':
      case 'washed black':
        return const Color(0xFF1B1917);
      case 'dark brown':
      case 'brown':
        return const Color(0xFF4A392E);
      case 'taupe':
      case 'stone':
      case 'sand':
        return const Color(0xFFB5A998);
      case 'ivory':
      case 'cream':
      case 'white':
        return const Color(0xFFEDE8DE);
      case 'grey':
      case 'graphite':
      case 'charcoal':
        return const Color(0xFF5B5B56);
      case 'blue':
      case 'indigo':
        return const Color(0xFF35404B);
      default:
        return const Color(0xFF6B665E);
    }
  }

  Widget _sizeSpecRow(List<ProductSizeSpec> specs) {
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: AppTheme.line),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding: const EdgeInsets.only(bottom: 18),
        iconColor: AppTheme.text,
        collapsedIconColor: AppTheme.text,
        title: Text(
          '사이즈 실측표 (cm)',
          style: AppTypography.label(fontSize: 9, letterSpacing: 1.25),
        ),
        children: [
          if (specs.isEmpty)
            const Align(
              alignment: Alignment.centerLeft,
              child: Text('등록된 실측 정보가 없습니다.'),
            )
          else
            Align(
              alignment: Alignment.centerLeft,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  headingRowHeight: 40,
                  dataRowMinHeight: 36,
                  dataRowMaxHeight: 44,
                  columns: const [
                    DataColumn(label: Text('사이즈')),
                    DataColumn(label: Text('측정 항목')),
                    DataColumn(label: Text('실측(cm)')),
                  ],
                  rows: [
                    for (final spec in specs)
                      DataRow(
                        cells: [
                          DataCell(Text(spec.sizeName)),
                          DataCell(Text(spec.specName)),
                          DataCell(Text(spec.valueCm?.toString() ?? '-')),
                        ],
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _infoRow(String title, String body) {
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: AppTheme.line),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding: const EdgeInsets.only(bottom: 18),
        iconColor: AppTheme.text,
        collapsedIconColor: AppTheme.text,
        title: Text(
          title,
          style: AppTypography.label(fontSize: 9, letterSpacing: 1.25),
        ),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              body,
              style: AppTypography.body(
                fontSize: 12,
                height: 1.6,
                color: AppTheme.muted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MobileProductGallery extends StatefulWidget {
  const _MobileProductGallery({super.key, required this.product});

  final Product product;

  @override
  State<_MobileProductGallery> createState() => _MobileProductGalleryState();
}

class _MobileProductGalleryState extends State<_MobileProductGallery> {
  final PageController _pageController = PageController();

  int _currentIndex = 0;

  List<String> get _images => [
    widget.product.imageUrl,
    widget.product.hoverImageUrl,
    ...widget.product.detailImageUrls,
  ].where((url) => url.trim().isNotEmpty).toSet().toList(growable: false);

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _moveTo(int index) async {
    if (!_pageController.hasClients || index < 0 || index >= _images.length) {
      return;
    }

    if (MediaQuery.of(context).disableAnimations) {
      _pageController.jumpToPage(index);
      return;
    }

    await _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final images = _images;

    if (images.isEmpty) {
      return const AspectRatio(
        aspectRatio: 0.82,
        child: ColoredBox(
          color: AppTheme.soft,
          child: Center(
            child: Icon(Icons.image_outlined, color: AppTheme.muted, size: 30),
          ),
        ),
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Column(
          children: [
            AspectRatio(
              aspectRatio: 0.82,
              child: ColoredBox(
                color: AppTheme.soft,
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: images.length,
                  onPageChanged: (index) {
                    setState(() {
                      _currentIndex = index;
                    });
                  },
                  itemBuilder: (context, index) {
                    return AppImage(url: images[index], fit: BoxFit.contain);
                  },
                ),
              ),
            ),

            if (images.length > 1)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: '이전 이미지',
                      onPressed: _currentIndex > 0
                          ? () => _moveTo(_currentIndex - 1)
                          : null,
                      icon: const Icon(Icons.chevron_left, size: 22),
                    ),

                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AnimatedSwitcher(
                            duration: MediaQuery.of(context)
                                .disableAnimations
                                ? Duration.zero
                                : const Duration(milliseconds: 150),
                            child: Text(
                              '${_currentIndex + 1} / ${images.length}',
                              key: ValueKey(_currentIndex),
                              style: AppTypography.label(
                                fontSize: 11,
                                letterSpacing: 1.4,
                                color: AppTheme.muted,
                              ),
                            ),
                          ),
                          const SizedBox(height: 9),
                          SizedBox(
                            height: 2,
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                final segmentWidth =
                                    constraints.maxWidth /
                                        images.length;

                                return Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    const ColoredBox(
                                      color: AppTheme.line,
                                    ),
                                    AnimatedPositioned(
                                      duration: MediaQuery.of(context)
                                          .disableAnimations
                                          ? Duration.zero
                                          : const Duration(
                                        milliseconds: 280,
                                      ),
                                      curve: Curves.easeOutCubic,
                                      left: segmentWidth *
                                          _currentIndex,
                                      top: 0,
                                      bottom: 0,
                                      width: segmentWidth,
                                      child: const ColoredBox(
                                        color: AppTheme.text,
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),

                    IconButton(
                      tooltip: '다음 이미지',
                      onPressed: _currentIndex < images.length - 1
                          ? () => _moveTo(_currentIndex + 1)
                          : null,
                      icon: const Icon(Icons.chevron_right, size: 22),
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
