import 'dart:convert';

import 'package:deux_lapins/app/app_routes.dart';
import 'package:deux_lapins/core/responsive/app_breakpoints.dart';
import 'package:deux_lapins/core/theme/app_theme.dart';
import 'package:deux_lapins/core/theme/app_typography.dart';
import 'package:deux_lapins/shared/utils/price_formatter.dart';
import 'package:deux_lapins/shared/widgets/app_image.dart';
import 'package:deux_lapins/features/products/domain/models/product.dart';
import 'package:deux_lapins/features/auth/presentation/viewmodels/auth_view_model.dart';
import 'package:deux_lapins/features/wishlist/presentation/viewmodels/wishlist_view_model.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class ProductCard extends ConsumerStatefulWidget {
  const ProductCard({
    super.key,
    required this.product,
  });

  final Product product;

  @override
  ConsumerState<ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends ConsumerState<ProductCard> {
  bool _hovered = false;
  bool _pressed = false;
  ImageProvider? _hoverImageProvider;

  ImageProvider? _createHoverImageProvider() {
    final url = widget.product.hoverImageUrl.trim();

    if (url.isEmpty ||
        url == widget.product.imageUrl.trim()) {
      return null;
    }

    try {
      if (url.startsWith('data:image/') &&
          url.contains(';base64,')) {
        return MemoryImage(
          base64Decode(
            url.substring(url.indexOf(',') + 1),
          ),
        );
      }

      return NetworkImage(url);
    } catch (_) {
      return null;
    }
  }

  @override
  void didUpdateWidget(covariant ProductCard oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.product.id != widget.product.id ||
        oldWidget.product.imageUrl != widget.product.imageUrl ||
        oldWidget.product.hoverImageUrl !=
            widget.product.hoverImageUrl) {
      _hoverImageProvider =
      _hovered ? _createHoverImageProvider() : null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final wishlistState = ref.watch(wishlistViewModelProvider);
    final auth = ref.watch(authViewModelProvider);
    final wished = wishlistState.contains(widget.product.id);
    final wishlistBusy = wishlistState.loading || wishlistState.saving;
    final mediaQuery = MediaQuery.maybeOf(context);
    final reduceMotion =
        mediaQuery?.disableAnimations ?? false;

    final webHover = kIsWeb &&
        mediaQuery != null &&
        mediaQuery.size.width >= AppBreakpoints.mobile;

    final activeHover = webHover && _hovered;

    final mobileTouch = mediaQuery != null &&
        mediaQuery.size.width < AppBreakpoints.mobile;

    Duration motion(int milliseconds) {
      return reduceMotion
          ? Duration.zero
          : Duration(milliseconds: milliseconds);
    }

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) {
        if (webHover) {
          setState(() {
            _hovered = true;
            _hoverImageProvider ??=
                _createHoverImageProvider();
          });
        }
      },
      onExit: (_) {
        if (_hovered) {
          setState(() => _hovered = false);
        }
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: mobileTouch
            ? (_) => setState(() => _pressed = true)
            : null,
        onTapUp: mobileTouch
            ? (_) => setState(() => _pressed = false)
            : null,
        onTapCancel: mobileTouch
            ? () => setState(() => _pressed = false)
            : null,
        onTap: () => context.push(
          AppRoutePath.product(widget.product.id),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRect(
                    child: AnimatedScale(
                      duration: motion(420),
                      curve: Curves.easeOutCubic,
                      scale: activeHover && !reduceMotion
                          ? 1.04
                          : 1.0,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          AppImage(
                            url: widget.product.imageUrl,
                          ),
                          if (_hoverImageProvider != null)
                            Image(
                              key: ValueKey(
                                widget.product.hoverImageUrl,
                              ),
                              image: _hoverImageProvider!,
                              fit: BoxFit.cover,
                              width: double.infinity,
                              height: double.infinity,
                              filterQuality: FilterQuality.medium,
                              gaplessPlayback: false,
                              excludeFromSemantics: true,
                              frameBuilder: (
                                  context,
                                  child,
                                  frame,
                                  wasSynchronouslyLoaded,
                                  ) {
                                final ready = frame != null ||
                                    wasSynchronouslyLoaded;

                                return AnimatedOpacity(
                                  duration: motion(300),
                                  curve: Curves.easeOutCubic,
                                  opacity: activeHover && ready
                                      ? 1.0
                                      : 0.0,
                                  child: child,
                                );
                              },
                              errorBuilder: (_, __, ___) =>
                              const SizedBox.shrink(),
                            ),
                        ],
                      ),
                    ),
                  ),
                  if (mobileTouch)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: AnimatedOpacity(
                          duration: motion(150),
                          curve: Curves.easeOutCubic,
                          opacity: _pressed ? 0.13 : 0.0,
                          child: const ColoredBox(
                            color: Colors.black,
                          ),
                        ),
                      ),
                    ),
                  if (webHover)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      height: 80,
                      child: IgnorePointer(
                        child: AnimatedOpacity(
                          duration: motion(220),
                          curve: Curves.easeOutCubic,
                          opacity: activeHover ? 1.0 : 0.0,
                          child: const DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.transparent,
                                  Color(0x66000000),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (auth.isLoggedIn)
                    Positioned(
                      top: mobileTouch ? 0 : 10,
                      right: mobileTouch ? 0 : 10,
                      child: IgnorePointer(
                      ignoring: webHover && !_hovered && !wished,
                        child: AnimatedOpacity(
                          duration: motion(150),
                        opacity: webHover
                            ? (_hovered || wished ? 1 : 0)
                            : 1,
                          child: IconButton(
                            visualDensity: mobileTouch
                                ? VisualDensity.standard
                                : VisualDensity.compact,
                            constraints: mobileTouch
                                ? const BoxConstraints.tightFor(
                              width: 48,
                              height: 48,
                            )
                                : null,
                            onPressed: wishlistBusy
                              ? null
                              : () async {
                            try {
                              await ref
                                  .read(wishlistViewModelProvider.notifier)
                                  .toggle(widget.product);
                            } catch (error) {
                              if (!mounted) return;

                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    '위시리스트 변경 실패: $error',
                                  ),
                                ),
                              );
                            }
                          },
                          tooltip: wished
                              ? '위시리스트에서 삭제'
                              : '위시리스트에 추가',
                          icon: AnimatedSwitcher(
                            duration: motion(250),
                            reverseDuration: motion(120),
                            switchInCurve: reduceMotion
                                ? Curves.linear
                                : Curves.easeOutBack,
                            switchOutCurve: Curves.easeIn,
                            transitionBuilder: (
                                child,
                                animation,
                                ) {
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
                              color: Colors.white,
                              size: 18,
                              shadows: const [
                                Shadow(
                                  color: Colors.black45,
                                  blurRadius: 8,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (widget.product.isNew || widget.product.isBest)
                    Positioned(
                      left: 11,
                      top: 12,
                      child: Text(
                        widget.product.isNew ? 'NEW' : 'BEST',
                        style: AppTypography.label(
                          fontSize: 8.5,
                          letterSpacing: 1.45,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ).copyWith(
                          shadows: const [
                            Shadow(
                              color: Colors.black45,
                              blurRadius: 8,
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (webHover)
                    Positioned(
                      left: 12,
                      right: 12,
                      bottom: 12,
                      child: IgnorePointer(
                        child: AnimatedOpacity(
                          duration: motion(180),
                          opacity: activeHover ? 1 : 0,
                          child: AnimatedSlide(
                            duration: motion(250),
                            curve: Curves.easeOutCubic,
                            offset: activeHover || reduceMotion
                                ? Offset.zero
                                : const Offset(0, 0.3),
                            child: Row(
                              children: [
                                Text(
                                  '상품 보기',
                                  style: AppTypography.label(
                                    fontSize: 8.5,
                                    letterSpacing: 1.35,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ).copyWith(
                                    shadows: const [
                                      Shadow(
                                        color: Colors.black45,
                                        blurRadius: 8,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: TweenAnimationBuilder<double>(
                                    tween: Tween<double>(
                                      begin: 0.0,
                                      end: activeHover ? 1.0 : 0.0,
                                    ),
                                    duration: motion(350),
                                    curve: Curves.easeOutCubic,
                                    builder: (context, value, child) {
                                      return FractionallySizedBox(
                                        alignment: Alignment.centerLeft,
                                        widthFactor: value,
                                        child: child,
                                      );
                                    },
                                    child: Container(
                                      height: 1,
                                      color: Colors.white.withOpacity(0.74),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Text(
                                  '+',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    height: 1,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            AnimatedSlide(
              duration: Duration.zero,
              offset: Offset.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          widget.product.name.toUpperCase(),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.serif(
                            fontSize: 18,
                            height: 0.98,
                            letterSpacing: 0.15,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      AnimatedRotation(
                        duration: motion(250),
                        curve: Curves.easeOutCubic,
                        turns: activeHover && !reduceMotion
                            ? 0.125
                            : 0.0,
                        child: const Text(
                          '+',
                          style: TextStyle(
                            fontSize: 15,
                            height: 1,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    widget.product.brand,
                    style: AppTypography.label(
                      fontSize: 8.5,
                      letterSpacing: 1.25,
                      color: AppTheme.muted,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (widget.product.originalPrice != null &&
                          widget.product.originalPrice! > widget.product.price)
                        Text(
                          formatPrice(widget.product.originalPrice!),
                          style: const TextStyle(
                            fontSize: 10,
                            color: AppTheme.muted,
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                      Text(
                        formatPrice(widget.product.price),
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppTheme.text,
                        ),
                      ),
                    ],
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
