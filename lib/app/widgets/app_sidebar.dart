import 'package:deux_lapins/app/app_routes.dart';
import 'package:deux_lapins/core/theme/app_motion.dart';
import 'package:deux_lapins/core/theme/app_theme.dart';
import 'package:deux_lapins/core/theme/app_typography.dart';
import 'package:deux_lapins/features/products/presentation/viewmodels/catalog_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class AppSidebar extends ConsumerWidget {
  const AppSidebar({
    super.key,
    required this.currentSection,
    this.closeDrawer,
  });

  final AppSection currentSection;
  final VoidCallback? closeDrawer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalog = ref.watch(catalogViewModelProvider);
    final categories = ref.watch(catalogCategoriesProvider);
    void open(
        AppSection section, {
          String category = 'ALL',
          bool closeAfterOpen = true,
        }) {
      final viewModel = ref.read(catalogViewModelProvider.notifier);

      viewModel.search('');
      viewModel.selectLine('ALL');
      viewModel.selectCategory(category);

      context.go(AppRoutePath.forSection(section));
      viewModel.refresh();

      if (closeAfterOpen) {
        closeDrawer?.call();
      }
    }

    Widget menu(
        String text,
        AppSection section, {
          String category = 'ALL',
          bool keepDrawerOpen = false,
        }) {
      return _SidebarMenuItem(
        mobile: closeDrawer != null,
        text: text,
        selected: currentSection == section,
        onTap: () => open(
          section,
          category: category,
          closeAfterOpen: !keepDrawerOpen,
        ),
      );
    }

    Widget categoryMenu(AppSection section) {
      return Padding(
        padding: const EdgeInsets.only(
          left: 14,
          top: 2,
          bottom: 6,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: categories.when(
            data: (items) => items.map<Widget>((category) {
              return _SidebarSubMenuItem(
                mobile: closeDrawer != null,
                text: category.name,
                selected:
                currentSection == section &&
                    catalog.category == category.code,
                onTap: () => open(
                  section,
                  category: category.code,
                ),
              );
            }).toList(),
            loading: () => [
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 1.2,
                  ),
                ),
              ),
            ],
            error: (_, __) => [
              TextButton(
                onPressed: () =>
                    ref.invalidate(catalogCategoriesProvider),
                child: const Text('다시 불러오기'),
              ),
            ],
          ),
        ),
      );
    }

    final mobile = closeDrawer != null;

    final menuItems = <Widget>[
      InkWell(
        onTap: () => open(AppSection.home),
        child: SizedBox(
          width: double.infinity,
          height: 96,
          child: Image.asset(
            'assets/images/deux_lapins_logo2.png',
            fit: BoxFit.contain,
            alignment: Alignment.center,
          ),
        ),
      ),
      const SizedBox(height: 9),
      Text(
        'MODERN HERITAGE  /  EST. 2026',
        style: AppTypography.label(
          fontSize: 8,
          letterSpacing: 1.35,
          color: AppTheme.muted,
        ),
      ),
      const SizedBox(height: 31),
      const Divider(height: 1),
      const SizedBox(height: 21),
      _groupLabel('SHOP'),
      const SizedBox(height: 7),
      menu('ALL', AppSection.allItems),
      menu('NEW', AppSection.newItems),
      menu(
        'BEST',
        AppSection.best,
        keepDrawerOpen: true,
      ),
      if (currentSection == AppSection.best)
        categoryMenu(AppSection.best),
      menu(
        'PREMIUM',
        AppSection.premium,
        keepDrawerOpen: true,
      ),
      if (currentSection == AppSection.premium)
        categoryMenu(AppSection.premium),
      const SizedBox(height: 23),
      _groupLabel('DISCOVER'),
      const SizedBox(height: 7),
      menu('BRANDS', AppSection.brands),
      menu('CURATION', AppSection.home),
      menu('JOURNAL', AppSection.journal),
    ];

    return SafeArea(
      child: Container(
        width: 244,
        padding: const EdgeInsets.fromLTRB(30, 31, 26, 26),
        color: AppTheme.background,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (mobile) ...[
              Align(
                alignment: Alignment.centerRight,
                child: IconButton(
                  tooltip: '메뉴 닫기',
                  onPressed: closeDrawer,
                  icon: const Icon(Icons.close, size: 22),
                ),
              ),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: menuItems,
                ),
              ),
              const SizedBox(height: 20),
            ] else ...[
              ...menuItems,
              const Spacer(),
            ],
            const Divider(height: 1),
            const SizedBox(height: 18),
            Text(
              'REFINED UTILITY  ×  SUBTLE STREET',
              style: AppTypography.label(
                fontSize: 7.5,
                letterSpacing: 1.05,
                color: AppTheme.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _groupLabel(String value) {
    return Text(
      value,
      style: AppTypography.label(
        fontSize: 8.5,
        letterSpacing: 1.65,
        color: AppTheme.muted,
      ),
    );
  }
}

class _SidebarMenuItem extends StatefulWidget {
  const _SidebarMenuItem({
    required this.text,
    required this.selected,
    required this.onTap,
    this.mobile = false,
  });

  final String text;
  final bool selected;
  final VoidCallback onTap;
  final bool mobile;

  @override
  State<_SidebarMenuItem> createState() => _SidebarMenuItemState();
}

class _SidebarMenuItemState extends State<_SidebarMenuItem> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final active = widget.selected || _hovered || _focused;
    final duration = AppMotion.resolve(context, AppMotion.fast);

    return Semantics(
      button: true,
      selected: widget.selected,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          mouseCursor: SystemMouseCursors.click,
          onTap: widget.onTap,
          onHover: (value) {
            setState(() => _hovered = value);
          },
          onFocusChange: (value) {
            setState(() => _focused = value);
          },
          hoverColor: Colors.transparent,
          focusColor: AppTheme.soft,
          highlightColor: AppTheme.soft,
          child: Padding(
            padding: EdgeInsets.symmetric(
              vertical: widget.mobile ? 17 : 7.5,
            ),
            child: Row(
              children: [
                Expanded(
                  child: AnimatedDefaultTextStyle(
                    duration: duration,
                    curve: AppMotion.standardCurve,
                    style: AppTypography.label(
                      fontSize: 11,
                      letterSpacing: 1.55,
                      color: active
                          ? AppTheme.text
                          : AppTheme.muted,
                      fontWeight: widget.selected
                          ? FontWeight.w600
                          : FontWeight.w400,
                    ),
                    child: Text(widget.text),
                  ),
                ),
                SizedBox(
                  width: 26,
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: AnimatedContainer(
                      duration: duration,
                      curve: AppMotion.emphasizedCurve,
                      width: widget.selected
                          ? 26
                          : active
                          ? 12
                          : 0,
                      height: 1,
                      color: widget.selected
                          ? AppTheme.text
                          : AppTheme.muted,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SidebarSubMenuItem extends StatefulWidget {
  const _SidebarSubMenuItem({
    required this.text,
    required this.selected,
    required this.onTap,
    this.mobile = false,
  });

  final String text;
  final bool selected;
  final VoidCallback onTap;
  final bool mobile;

  @override
  State<_SidebarSubMenuItem> createState() => _SidebarSubMenuItemState();
}

class _SidebarSubMenuItemState extends State<_SidebarSubMenuItem> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final active = widget.selected || _hovered || _focused;

    return Semantics(
      button: true,
      selected: widget.selected,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          mouseCursor: SystemMouseCursors.click,
          onTap: widget.onTap,
          onHover: (value) {
            setState(() => _hovered = value);
          },
          onFocusChange: (value) {
            setState(() => _focused = value);
          },
          hoverColor: Colors.transparent,
          focusColor: AppTheme.soft,
          highlightColor: AppTheme.soft,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: widget.mobile ? 44 : 24,
              minWidth: widget.mobile ? double.infinity : 0,
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(
                vertical: widget.mobile ? 16 : 5,
              ),
              child: AnimatedDefaultTextStyle(
                duration: AppMotion.resolve(
                  context,
                  AppMotion.fast,
                ),
                curve: AppMotion.standardCurve,
                style: AppTypography.label(
                  fontSize: 10,
                  letterSpacing: 1.35,
                  color: active
                      ? AppTheme.text
                      : AppTheme.muted,
                  fontWeight: widget.selected
                      ? FontWeight.w600
                      : FontWeight.w400,
                ),
                child: Text(widget.text),
              ),
            ),
          ),
        ),
      ),
    );
  }
}