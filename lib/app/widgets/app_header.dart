import 'dart:async';
import 'dart:math' as math;

import 'package:deux_lapins/app/app_routes.dart';
import 'package:deux_lapins/core/theme/app_motion.dart';
import 'package:deux_lapins/core/theme/app_theme.dart';
import 'package:deux_lapins/core/theme/app_typography.dart';
import 'package:deux_lapins/app/widgets/desktop_search_panel.dart';
import 'package:deux_lapins/features/auth/presentation/viewmodels/auth_view_model.dart';
import 'package:deux_lapins/features/cart/presentation/viewmodels/cart_view_model.dart';
import 'package:deux_lapins/features/products/presentation/viewmodels/catalog_view_model.dart';
import 'package:deux_lapins/features/products/presentation/viewmodels/search_history_view_model.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show MatrixUtils;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class AppHeader extends ConsumerStatefulWidget {
  const AppHeader({super.key, this.onMenu, required this.mobile});

  final VoidCallback? onMenu;
  final bool mobile;

  @override
  ConsumerState<AppHeader> createState() => _AppHeaderState();
}

class _AppHeaderState extends ConsumerState<AppHeader> {
  final _controller = TextEditingController();
  final _searchPortalController = OverlayPortalController();
  final Object _searchTapGroup = Object();

  bool _focused = false;

  void _search(BuildContext context, String value) {
    final keyword = value.trim().replaceAll(
      RegExp(r'\s+'),
      ' ',
    );

    _controller.value = TextEditingValue(
      text: keyword,
      selection: TextSelection.collapsed(
        offset: keyword.length,
      ),
    );

    final viewModel = ref.read(
      catalogViewModelProvider.notifier,
    );

    viewModel.selectCategory('ALL');
    viewModel.selectLine('ALL');
    viewModel.search(keyword);

    if (keyword.isNotEmpty) {
      unawaited(
        ref.read(searchHistoryViewModelProvider.notifier)
            .record(keyword),
      );
    }

    _closeSearchOverlay();
    FocusManager.instance.primaryFocus?.unfocus();

    context.go(AppRoutePath.search);
  }

  void _closeSearchOverlay() {
    if (_searchPortalController.isShowing) {
      _searchPortalController.hide();
    }
  }

  void _openSearchOverlay(
      BuildContext context,
      double width,
      ) {
    if (!mounted ||
        !context.mounted ||
        width <= 0 ||
        _searchPortalController.isShowing) {
      return;
    }

    _searchPortalController.show();
  }

  Widget _searchAnchor(Widget child) {
    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.escape): () {
          _closeSearchOverlay();
          FocusManager.instance.primaryFocus?.unfocus();
        },
      },
      child: OverlayPortal.overlayChildLayoutBuilder(
        controller: _searchPortalController,
        overlayChildBuilder: _buildSearchOverlay,
        child: TapRegion(
          groupId: _searchTapGroup,
          onTapOutside: (_) => _closeSearchOverlay(),
          child: child,
        ),
      ),
    );
  }

  Widget _buildSearchOverlay(
      BuildContext context,
      OverlayChildLayoutInfo info,
      ) {
    final anchor = MatrixUtils.transformRect(
      info.childPaintTransform,
      Offset.zero & info.childSize,
    );

    final panelWidth = math.min(
      anchor.width,
      info.overlaySize.width,
    );

    if (panelWidth <= 0) {
      return const SizedBox.shrink();
    }

    final left = anchor.left.clamp(
      0.0,
      info.overlaySize.width - panelWidth,
    ).toDouble();

    final top = math.max(
      0.0,
      anchor.bottom + 4,
    );

    final view = View.of(context);

    final keyboardTop =
        (view.physicalSize.height - view.viewInsets.bottom) /
            view.devicePixelRatio;

    final overlayBottom = widget.mobile
        ? math.min(info.overlaySize.height, keyboardTop)
        : info.overlaySize.height;

    final availableHeight = overlayBottom - top - 12;

    if (availableHeight <= 0) {
      return const SizedBox.shrink();
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned(
          left: left,
          top: top,
          width: panelWidth,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: availableHeight,
            ),
            child: TapRegion(
              groupId: _searchTapGroup,
              child: TextFieldTapRegion(
                child: Material(
                  color: Colors.transparent,
                  child: DesktopSearchPanel(
                    controller: _controller,
                    showProducts: panelWidth >= 450,
                    onKeyword: (keyword) {
                      _search(context, keyword);
                    },
                    onCategory: (category) {
                      _controller.clear();

                      final viewModel = ref.read(
                        catalogViewModelProvider.notifier,
                      );

                      viewModel.search('');
                      viewModel.selectLine('ALL');
                      viewModel.selectCategory(category);

                      _closeSearchOverlay();

                      FocusManager.instance
                          .primaryFocus?.unfocus();

                      context.go(AppRoutePath.search);
                    },
                    onProduct: (product) {
                      _closeSearchOverlay();

                      FocusManager.instance
                          .primaryFocus?.unfocus();

                      context.push(
                        AppRoutePath.product(product.id),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _showCustomerService(BuildContext context) {
    context.go(AppRoutePath.inquiries);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cartCount = ref.watch(cartViewModelProvider).count;
    final auth = ref.watch(authViewModelProvider);

    ref.listen<String>(
      catalogViewModelProvider.select(
            (state) => state.query,
      ),
          (previous, next) {
        if (_controller.text == next) return;

        _controller.value = TextEditingValue(
          text: next,
          selection: TextSelection.collapsed(
            offset: next.length,
          ),
        );
      },
    );

    if (widget.mobile) {
      return Column(
        children: [
          SizedBox(
            height: 64,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                children: [
                  IconButton(
                    tooltip: '메뉴',
                    onPressed: widget.onMenu == null
                        ? null
                        : () {
                      _closeSearchOverlay();

                      FocusManager.instance
                          .primaryFocus?.unfocus();

                      widget.onMenu?.call();
                    },
                    icon: const Icon(
                      Icons.menu,
                      size: 22,
                    ),
                  ),

                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: InkWell(
                        onTap: () => context.go(AppRoutePath.home),
                        child: SizedBox(
                          width: 100,
                          height: 44,
                          child: Image.asset(
                            'assets/images/deux_lapins_logo2.png',
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                    ),
                  ),

                  IconButton(
                    tooltip: '위시리스트',
                    onPressed: () => context.go(AppRoutePath.wishlist),
                    icon: const Icon(
                      Icons.favorite_border,
                      size: 21,
                    ),
                  ),

                  IconButton(
                    tooltip: '장바구니',
                    onPressed: () => context.go(AppRoutePath.cart),
                    icon: Badge(
                      isLabelVisible: cartCount > 0,
                      label: Text('$cartCount'),
                      child: const Icon(
                        Icons.shopping_bag_outlined,
                        size: 21,
                      ),
                    ),
                  ),

                  IconButton(
                    tooltip: auth.isLoggedIn ? '마이페이지' : '로그인',
                    onPressed: () => context.go(AppRoutePath.account),
                    icon: const Icon(
                      Icons.person_outline,
                      size: 21,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: _searchAnchor(
              TextField(
                controller: _controller,
                style: const TextStyle(fontFamily: 'NotoSansKR'),
                textInputAction: TextInputAction.search,
                onTapOutside: (_) {
                  _closeSearchOverlay();

                  FocusManager.instance
                      .primaryFocus?.unfocus();
                },
                onTap: () => _openSearchOverlay(
                  context,
                  MediaQuery.sizeOf(context).width - 40,
                ),
                onSubmitted: (value) => _search(context, value),
                onChanged: (_) {
                  setState(() {});

                  _openSearchOverlay(
                    context,
                    MediaQuery.sizeOf(context).width - 32,
                  );
                },
                decoration: InputDecoration(
                  hintText: '검색',
                  prefixIcon: const Icon(
                    Icons.search,
                    size: 18,
                  ),
                  suffixIcon: _controller.text.isEmpty
                      ? null
                      : IconButton(
                    onPressed: () {
                      _controller.clear();

                      final viewModel = ref.read(
                        catalogViewModelProvider.notifier,
                      );

                      viewModel.search('');
                      viewModel.selectCategory('ALL');

                      setState(() {});
                    },
                    icon: const Icon(
                      Icons.close,
                      size: 17,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 900;

        final horizontalPadding = compact ? 20.0 : 34.0;
        final sideWidth = compact ? 120.0 : 250.0;
        final leftWidth = kIsWeb ? 0.0 : sideWidth;
        final rightWidth = kIsWeb
            ? math.min(
          220.0,
          math.max(
            0.0,
            constraints.maxWidth - (horizontalPadding * 2) - 260.0,
          ),
        )
            : sideWidth;

        final availableSearchWidth = constraints.maxWidth -
            (horizontalPadding * 2) -
            leftWidth -
            rightWidth;

        final searchWidth = math.min(
          620.0,
          math.max(
            260.0,
            availableSearchWidth,
          ),
        );

        return SizedBox(
          height: kIsWeb && constraints.maxWidth < 540 ? 140 : 94,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: horizontalPadding,
            ),
            child: Row(
              children: [
                SizedBox(
                  width: leftWidth,
                ),
                Expanded(
                  child: Center(
                    child: _searchAnchor(
                      SizedBox(
                        width: searchWidth,
                        child: Focus(
                          onFocusChange: (value) {
                            setState(() {
                              _focused = value;
                            });

                            if (value) {
                              _openSearchOverlay(
                                context,
                                searchWidth,
                              );
                            }
                          },
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              TextField(
                                controller: _controller,
                                style: const TextStyle(fontFamily: 'NotoSansKR'),
                                textAlign: TextAlign.center,
                                textInputAction:
                                TextInputAction.search,
                                onTap: () {
                                  _openSearchOverlay(
                                    context,
                                    searchWidth,
                                  );
                                },
                                onSubmitted: (value) =>
                                    _search(
                                      context,
                                      value,
                                    ),
                                onChanged: (_) {
                                  setState(() {});

                                  _openSearchOverlay(
                                    context,
                                    searchWidth,
                                  );
                                },
                                decoration:
                                const InputDecoration(
                                  hintText:
                                  '상품명, 브랜드, 카테고리를 검색해보세요',
                                  contentPadding:
                                  EdgeInsets.fromLTRB(
                                    34,
                                    14,
                                    34,
                                    14,
                                  ),
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  hintStyle: TextStyle(
                                    fontSize: 11,
                                    letterSpacing: 1.2,
                                    color: AppTheme.muted,
                                  ),
                                ),
                              ),
                              const Positioned(
                                left: 4,
                                child: Icon(
                                  Icons.search,
                                  size: 18,
                                ),
                              ),
                              Positioned(
                                right: 4,
                                child: AnimatedOpacity(
                                  duration: AppMotion.resolve(
                                    context,
                                    AppMotion.fast,
                                  ),
                                  curve: AppMotion.standardCurve,
                                  opacity:
                                  _controller.text.isEmpty
                                      ? 0
                                      : 1,
                                  child: IconButton(
                                    tooltip: '지우기',
                                    visualDensity:
                                    VisualDensity.compact,
                                    onPressed:
                                    _controller.text.isEmpty
                                        ? null
                                        : () {
                                      _controller
                                          .clear();

                                      final viewModel =
                                      ref.read(
                                        catalogViewModelProvider
                                            .notifier,
                                      );

                                      viewModel
                                          .selectCategory(
                                        'ALL',
                                      );

                                      viewModel
                                          .search('');

                                      setState(() {});
                                    },
                                    icon: const Icon(
                                      Icons.close,
                                      size: 16,
                                    ),
                                  ),
                                ),
                              ),
                              Positioned(
                                left: 0,
                                right: 0,
                                bottom: 0,
                                child: Align(
                                  alignment:
                                  Alignment.center,
                                  child:
                                  AnimatedContainer(
                                    duration: AppMotion.resolve(
                                      context,
                                      AppMotion.standard,
                                    ),
                                    curve: AppMotion.emphasizedCurve,
                                    width: _focused
                                        ? searchWidth
                                        : searchWidth * 0.82,
                                    height: 1,
                                    color: _focused
                                        ? AppTheme.text
                                        : AppTheme.line,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (kIsWeb)
                  SizedBox(
                    width: rightWidth,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (auth.isLoggedIn)
                              _WebHeaderIconButton(
                                tooltip: '위시리스트',
                                icon: const Icon(
                                  Icons.favorite_border,
                                  size: 20,
                                ),
                                onTap: () =>
                                    context.go(AppRoutePath.wishlist),
                              ),
                            _WebHeaderIconButton(
                              tooltip: '장바구니',
                              icon: Badge(
                                isLabelVisible: cartCount > 0,
                                label: Text('$cartCount'),
                                child: const Icon(
                                  Icons.shopping_bag_outlined,
                                  size: 20,
                                ),
                              ),
                              onTap: () => context.go(AppRoutePath.cart),
                            ),
                            _WebHeaderIconButton(
                              tooltip: '마이페이지',
                              icon: const Icon(
                                Icons.person_outline,
                                size: 20,
                              ),
                              onTap: () => context.go(AppRoutePath.account),
                            ),
                            _WebHeaderIconButton(
                              tooltip: '1:1문의',
                              icon: const Icon(
                                Icons.chat_bubble_outline,
                                size: 20,
                              ),
                              onTap: () => _showCustomerService(context),
                            ),
                            _WebHeaderIconButton(
                              tooltip: auth.isLoggedIn ? '로그아웃' : '로그인',
                              icon: Icon(
                                auth.isLoggedIn
                                    ? Icons.logout
                                    : Icons.login,
                                size: 20,
                              ),
                              onTap: () async {
                                if (!auth.isLoggedIn) {
                                  context.go(AppRoutePath.login);
                                  return;
                                }

                                try {
                                  await ref
                                      .read(authViewModelProvider.notifier)
                                      .signOut();

                                  if (!mounted) return;
                                  context.go(AppRoutePath.home);
                                } catch (error) {
                                  if (!mounted) return;

                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('로그아웃 실패: $error'),
                                    ),
                                  );
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else
                  SizedBox(
                    width: sideWidth,
                    child: Stack(
                      clipBehavior: Clip.none,
                    children: [
                      if (!compact)
                        Positioned(
                          top: 5,
                          right: 0,
                          child: UnconstrainedBox(
                            alignment:
                            Alignment.centerRight,
                            child: Row(
                              mainAxisSize:
                              MainAxisSize.min,
                              children: [
                                if (auth.isLoggedIn)
                                  _UtilityLink(
                                    text: '로그아웃',
                                    onTap: () async {
                                      try {
                                        await ref
                                            .read(authViewModelProvider.notifier)
                                            .signOut();

                                        if (!mounted) return;
                                        context.go(AppRoutePath.home);
                                      } catch (error) {
                                        if (!mounted) return;
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              '로그아웃 실패: $error',
                                            ),
                                          ),
                                        );
                                      }
                                    },
                                  )
                                else
                                  _UtilityLink(
                                    text: '로그인',
                                    onTap: () =>
                                        context.go(
                                          AppRoutePath.login,
                                        ),
                                  ),
                                _UtilityLink(
                                  text: '마이페이지',
                                  onTap: () =>
                                      context.go(
                                        AppRoutePath.account,
                                      ),
                                ),
                                _UtilityLink(
                                  text: '1:1문의',
                                  onTap: () =>
                                      _showCustomerService(
                                        context,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      Positioned(
                        right: 0,
                        top: 0,
                        bottom: 0,
                        child: Row(
                          mainAxisSize:
                          MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: '위시리스트',
                              onPressed: () =>
                                  context.go(
                                    AppRoutePath.wishlist,
                                  ),
                              icon: const Icon(
                                Icons.favorite_border,
                                size: 19,
                              ),
                            ),
                            const SizedBox(width: 4),
                            IconButton(
                              tooltip: '장바구니',
                              onPressed: () =>
                                  context.go(
                                    AppRoutePath.cart,
                                  ),
                              icon: Badge(
                                isLabelVisible:
                                cartCount > 0,
                                label:
                                Text('$cartCount'),
                                child: const Icon(
                                  Icons
                                      .shopping_bag_outlined,
                                  size: 19,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            _HeaderAccountButton(
                              auth: auth,
                              onPressed: () =>
                                  context.go(
                                    AppRoutePath.account,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _WebHeaderIconButton extends StatelessWidget {
  const _WebHeaderIconButton({
    required this.tooltip,
    required this.icon,
    required this.onTap,
  });

  final String tooltip;
  final Widget icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onTap,
      constraints: const BoxConstraints.tightFor(
        width: 40,
        height: 40,
      ),
      padding: EdgeInsets.zero,
      style: ButtonStyle(
        animationDuration: AppMotion.resolve(
          context,
          AppMotion.micro,
        ),
        overlayColor: WidgetStateProperty.resolveWith<Color?>(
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
      icon: icon,
    );
  }
}

class _UtilityLink extends StatelessWidget {
  const _UtilityLink({
    required this.text,
    required this.onTap,
  });

  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 7,
        ),
        child: Text(
          text,
          style: AppTypography.label(
            fontSize: 12,
            letterSpacing: 0.5,
            fontWeight: FontWeight.w600,
            color: AppTheme.text,
          ),
        ),
      ),
    );
  }
}

class _HeaderAccountButton extends StatelessWidget {
  const _HeaderAccountButton({
    required this.auth,
    required this.onPressed,
  });

  final AuthState auth;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: auth.isLoggedIn ? '마이페이지' : '로그인',
      child: IconButton(
        visualDensity: VisualDensity.compact,
        onPressed: onPressed,
        icon: const Icon(
          Icons.person_outline,
          size: 21,
        ),
      ),
    );
  }
}