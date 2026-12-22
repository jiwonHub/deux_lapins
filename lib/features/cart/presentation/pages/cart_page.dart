import 'package:deux_lapins/app/app_routes.dart';
import 'package:deux_lapins/core/theme/app_motion.dart';
import 'package:deux_lapins/core/theme/app_theme.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:deux_lapins/core/theme/app_typography.dart';
import 'package:deux_lapins/shared/utils/price_formatter.dart';
import 'package:deux_lapins/shared/utils/product_label_formatter.dart';
import 'package:deux_lapins/shared/widgets/app_image.dart';
import 'package:deux_lapins/features/cart/presentation/viewmodels/cart_view_model.dart';
import 'package:deux_lapins/features/checkout/presentation/viewmodels/checkout_view_model.dart';
import 'package:deux_lapins/features/cart/domain/models/cart_item.dart';
import 'package:deux_lapins/features/products/domain/models/product.dart';
import 'package:deux_lapins/features/auth/presentation/viewmodels/auth_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/widgets/storefront_scroll_view.dart';

class CartPage extends ConsumerWidget {
  const CartPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return Consumer(
          builder: (context, ref, child) {
            return _buildContent(
              context,
              ref,
              MediaQuery.sizeOf(context).width,
            );
          },
        );
      },
    );
  }

  Widget _buildContent(
      BuildContext context,
      WidgetRef ref,
      double width,
      ) {
    final cart = ref.watch(cartViewModelProvider);
    final mobile = width < 900;

    return StorefrontScrollView(
      padding: EdgeInsets.fromLTRB(
        mobile ? 16 : 34,
        mobile ? 24 : 34,
        mobile ? 16 : 34,
        70,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'SHOPPING  /  DEUX LAPINS',
            style: AppTypography.label(
              fontSize: 8.5,
              letterSpacing: 1.7,
              color: AppTheme.muted,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Shopping Bag',
            style: AppTypography.serif(
              fontSize: mobile ? 42 : 58,
              height: 0.95,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 28),
          const Divider(height: 1),
          const SizedBox(height: 18),
          if (cart.loading) const LinearProgressIndicator(minHeight: 2),
          if (cart.errorMessage != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(cart.errorMessage!,
                  style: const TextStyle(color: Colors.red)),
            ),
          if (!cart.loading && cart.items.isNotEmpty) ...[
            _selectionBar(context, ref, cart),
            const Divider(height: 1),
          ],
          if (cart.loading)
            const SizedBox(height: 40)
          else if (cart.items.isEmpty)
            _empty(context)
          else if (mobile)
            Column(
              children: [
                _AnimatedCartRows(
                  items: cart.items,
                  duration: AppMotion.resolve(
                    context,
                    AppMotion.moderate,
                  ),
                  itemBuilder: (item) =>
                      _item(context, ref, item, true, cart),
                ),
                const SizedBox(height: 30),
                _summary(
                  context,
                  ref,
                  cart.selectedSubtotal,
                  cart.selectedShipping,
                  cart.selectedTotal,
                ),
              ],
            )
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 7,
                  child: _AnimatedCartRows(
                    items: cart.items,
                    duration: AppMotion.resolve(
                      context,
                      AppMotion.moderate,
                    ),
                    itemBuilder: (item) =>
                        _item(context, ref, item, false, cart),
                  ),
                ),
                const SizedBox(width: 52),
                Expanded(
                  flex: 4,
                  child: _summary(
                    context,
                    ref,
                    cart.selectedSubtotal,
                    cart.selectedShipping,
                    cart.selectedTotal,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _selectionBar(
      BuildContext context,
      WidgetRef ref,
      CartState cart,
      ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          SizedBox(
            width: 36,
            height: 40,
            child: Checkbox(
              tristate: true,
              value: cart.allSelected
                  ? true
                  : cart.selectedCount == 0
                  ? false
                  : null,
              activeColor: AppTheme.darkBrown,
              checkColor: AppTheme.background,
              side: const BorderSide(
                color: AppTheme.muted,
                width: 1,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(2),
              ),
              visualDensity: VisualDensity.compact,
              materialTapTargetSize:
              MaterialTapTargetSize.shrinkWrap,
              onChanged: cart.saving || cart.loading
                  ? null
                  : (_) => ref
                  .read(cartViewModelProvider.notifier)
                  .selectAll(!cart.allSelected),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              '전체 선택 (${cart.selectedCount}/${cart.items.length})',
              style: AppTypography.body(
                fontSize: 12,
              ),
            ),
          ),
          OutlinedButton(
            onPressed: cart.saving ||
                cart.loading ||
                cart.selectedCount == 0
                ? null
                : () async {
              try {
                await ref
                    .read(cartViewModelProvider.notifier)
                    .removeSelected();
              } catch (error) {
                if (!context.mounted) return;

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('선택 삭제 실패: $error'),
                  ),
                );
              }
            },
            child: const Text('선택 삭제'),
          ),
        ],
      ),
    );
  }

  Widget _empty(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 96),
      child: Center(
        child: Column(
          children: [
            Text(
              '장바구니가 비어 있습니다.',
              style: AppTypography.serif(
                fontSize: 30,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              '현재 컬렉션에서 마음에 드는 상품을 담아보세요.',
              style: AppTypography.body(
                fontSize: 12,
                color: AppTheme.muted,
              ),
            ),
            const SizedBox(height: 24),
            OutlinedButton(
              onPressed: () => context.go(AppRoutePath.newItems),
              child: const Text('쇼핑 계속하기  →'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showOptionChangeDialog(
      BuildContext context,
      WidgetRef ref,
      CartItem item,
      ) async {
    final userId = ref.read(authViewModelProvider).user?.id;

    final productFuture = ref
        .read(cartViewModelProvider.notifier)
        .getProductForOptionChange(item.product.id);

    var selectedVariantId = item.productVariantId;

    final result = await showDialog<String>(
      context: context,
      barrierColor: const Color(0x66000000),
      animationStyle: AppMotion.dialogStyle(context),
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return FutureBuilder<Product>(
              future: productFuture,
              builder: (context, snapshot) {
                final product = snapshot.data;

                final selectedVariant = product?.variants
                    .where(
                      (variant) =>
                  variant.id == selectedVariantId,
                )
                    .firstOrNull;

                final canChange =
                    selectedVariant != null &&
                        !selectedVariant.isSoldOut &&
                        selectedVariantId != item.productVariantId;

                return AlertDialog(
                  scrollable: MediaQuery.sizeOf(context).width < 900,
                  backgroundColor: MediaQuery.sizeOf(context).width < 900
                      ? AppTheme.background
                      : Colors.white,
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.zero,
                  ),
                  title: Text(
                    '옵션 변경',
                    style: AppTypography.serif(
                      fontSize: 26,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  content: SizedBox(
                    width: 380,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.displayName.toUpperCase(),
                          style: AppTypography.serif(
                            fontSize: 20,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '현재 옵션: '
                              '${formatProductColor(item.color)}'
                              ' / ${item.size}',
                          style: AppTypography.body(
                            fontSize: 12,
                            color: AppTheme.muted,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '변경 수량: ${item.quantity}개',
                          style: AppTypography.body(
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 18),
                        const Divider(height: 1),
                        const SizedBox(height: 10),

                        if (snapshot.connectionState ==
                            ConnectionState.waiting)
                          const Center(
                            child: Padding(
                              padding: EdgeInsets.all(24),
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            ),
                          )
                        else if (snapshot.hasError)
                          Text(
                            '${snapshot.error}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.red,
                            ),
                          )
                        else if (product == null ||
                              product.variants.isEmpty)
                            const Text(
                              '변경 가능한 옵션이 없습니다.',
                            )
                          else
                            ConstrainedBox(
                              constraints: const BoxConstraints(
                                maxHeight: 280,
                              ),
                              child: ListView(
                                shrinkWrap: true,
                                children: [
                                  for (final variant
                                  in product.variants)
                                    ListTile(
                                      contentPadding:
                                      EdgeInsets.zero,
                                      dense: true,
                                      enabled: !variant.isSoldOut,
                                      selected:
                                      selectedVariantId ==
                                          variant.id,
                                      leading: Icon(
                                        selectedVariantId ==
                                            variant.id
                                            ? Icons
                                            .radio_button_checked
                                            : Icons
                                            .radio_button_unchecked,
                                        size: 20,
                                        color: variant.isSoldOut
                                            ? Colors.grey
                                            : Colors.black,
                                      ),
                                      title: Text(
                                        '${formatProductColor(variant.color)}'
                                            ' / ${variant.size}',
                                        style: const TextStyle(
                                          fontSize: 13,
                                        ),
                                      ),
                                      subtitle: Text(
                                        variant.isSoldOut
                                            ? '품절'
                                            : variant.id ==
                                            item.productVariantId
                                            ? '현재 옵션'
                                            : '선택 가능',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: variant.isSoldOut
                                              ? Colors.red
                                              : AppTheme.muted,
                                        ),
                                      ),
                                      trailing: Text(
                                        formatPrice(
                                          variant.sellingPrice ??
                                              product.price,
                                        ),
                                        style: const TextStyle(
                                          fontSize: 12,
                                        ),
                                      ),
                                      onTap: variant.isSoldOut
                                          ? null
                                          : () {
                                        setDialogState(() {
                                          selectedVariantId =
                                              variant.id;
                                        });
                                      },
                                    ),
                                ],
                              ),
                            ),

                        if (selectedVariant != null &&
                            product != null) ...[
                          const Divider(height: 24),
                          Text(
                            '변경 상품 금액: '
                                '${formatPrice(
                              (selectedVariant.sellingPrice ??
                                  product.price) *
                                  item.quantity,
                            )}',
                            style: AppTypography.body(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () =>
                          Navigator.of(dialogContext).pop(),
                      child: const Text('취소'),
                    ),
                    FilledButton(
                      onPressed: canChange
                          ? () => Navigator.of(dialogContext)
                          .pop(selectedVariantId)
                          : null,
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.black,
                        foregroundColor: Colors.white,
                        shape: const RoundedRectangleBorder(
                          borderRadius: BorderRadius.zero,
                        ),
                      ),
                      child: const Text('변경하기'),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );

    if (result == null || !context.mounted) return;

    try {
      final notifier = ref.read(
        cartViewModelProvider.notifier,
      );

      await notifier.changeOption(
        item.productVariantId,
        result,
        expectedUserId: userId,
      );

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('상품 옵션이 변경되었습니다.'),
        ),
      );
    } catch (error) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('옵션 변경 실패: $error'),
        ),
      );
    }
  }

  Future<void> _changeItem(
      BuildContext context,
      WidgetRef ref,
      String variantId, [
        int? quantity,
      ]) async {
    try {
      final notifier = ref.read(cartViewModelProvider.notifier);
      if (quantity == null) {
        await notifier.remove(variantId);
      } else {
        await notifier.updateQuantity(variantId, quantity);
      }
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('장바구니 변경 실패: $error')),
      );
    }
  }

  Widget _item(
      BuildContext context,
      WidgetRef ref,
      CartItem item,
      bool mobile,
      CartState cart,
      ) {
    final saving = cart.saving;

    final selected = cart.selectedVariantIds.contains(
      item.productVariantId,
    );

    return AnimatedContainer(
      duration: AppMotion.resolve(
        context,
        AppMotion.imageFade,
      ),
      curve: AppMotion.standardCurve,
      padding: const EdgeInsets.symmetric(vertical: 18),
      decoration: BoxDecoration(
        color: selected
            ? AppTheme.soft.withOpacity(0.35)
            : Colors.transparent,
        border: const Border(
          bottom: BorderSide(color: AppTheme.line),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 36,
            height: 40,
            child: Checkbox(
              value: selected,
              activeColor: AppTheme.darkBrown,
              checkColor: AppTheme.background,
              side: const BorderSide(
                color: AppTheme.muted,
                width: 1,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(2),
              ),
              visualDensity: VisualDensity.compact,
              materialTapTargetSize:
              MaterialTapTargetSize.shrinkWrap,
              onChanged: saving
                  ? null
                  : (value) => ref
                  .read(cartViewModelProvider.notifier)
                  .toggleSelection(
                item.productVariantId,
                value ?? false,
              ),
            ),
          ),
          const SizedBox(width: 6),
          SizedBox(
            width: mobile ? 80 : 142,
            child: AppImage(
              url: item.displayImageUrl,
              aspectRatio: 0.76,
            ),
          ),
          SizedBox(width: mobile ? 12 : 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.product.brand,
                  style: AppTypography.label(
                    fontSize: 8.5,
                    letterSpacing: 1.4,
                    color: AppTheme.muted,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  item.displayName.toUpperCase(),
                  style: AppTypography.serif(
                    fontSize: mobile ? 18 : 22,
                    height: 0.98,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 9),
                Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '${formatProductColor(item.color)} / ${item.size}',
                      style: AppTypography.body(
                        fontSize: 13,
                        height: 1.4,
                        fontWeight: FontWeight.w500,
                        color: AppTheme.text,
                      ),
                    ),
                    TextButton(
                      onPressed: saving || item.discontinued
                          ? null
                          : () => _showOptionChangeDialog(
                        context,
                        ref,
                        item,
                      ),
                      style: TextButton.styleFrom(
                        foregroundColor: AppTheme.muted,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 4,
                        ),
                        minimumSize: const Size(0, 28),
                        tapTargetSize:
                        MaterialTapTargetSize.shrinkWrap,
                        textStyle: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w400,
                          letterSpacing: 0,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                      child: const Text('변경'),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '단가 ${formatPrice(item.unitPrice)}',
                  style: AppTypography.body(
                    fontSize: 11,
                    color: AppTheme.muted,
                  ),
                ),
                if (item.isUnavailable) ...[
                  const SizedBox(height: 8),
                  Text(
                    item.discontinued ? '판매 중단 상품' : '품절 상품',
                    style: const TextStyle(
                      fontSize: 11,
                      color: Colors.red,
                    ),
                  ),
                ],
                if (!mobile) ...[
                  const SizedBox(height: 15),
                  Row(
                    children: [
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: saving
                            ? null
                            : () => _changeItem(
                          context,
                          ref,
                          item.productVariantId,
                          item.quantity - 1,
                        ),
                        icon: const Icon(Icons.remove, size: 15),
                      ),
                      _animatedValue(
                        context,
                        '${item.quantity}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: saving || item.isUnavailable
                            ? null
                            : () => _changeItem(
                          context,
                          ref,
                          item.productVariantId,
                          item.quantity + 1,
                        ),
                        icon: const Icon(Icons.add, size: 15),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: saving
                            ? null
                            : () => _changeItem(
                          context,
                          ref,
                          item.productVariantId,
                        ),
                        child: const Text('삭제'),
                      ),
                    ],
                  ),
                ] else ...[
                  const SizedBox(height: 8),
                  _animatedValue(
                    context,
                    formatPrice(item.total),
                    style: AppTypography.body(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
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
                              visualDensity: VisualDensity.compact,
                              onPressed: saving
                                  ? null
                                  : () => _changeItem(
                                context,
                                ref,
                                item.productVariantId,
                                item.quantity - 1,
                              ),
                              icon: const Icon(Icons.remove, size: 15),
                            ),
                            _animatedValue(
                              context,
                              '${item.quantity}',
                              style: const TextStyle(fontSize: 12),
                            ),
                            IconButton(
                              tooltip: '수량 증가',
                              visualDensity: VisualDensity.compact,
                              onPressed: saving || item.isUnavailable
                                  ? null
                                  : () => _changeItem(
                                context,
                                ref,
                                item.productVariantId,
                                item.quantity + 1,
                              ),
                              icon: const Icon(Icons.add, size: 15),
                            ),
                          ],
                        ),
                        TextButton(
                          onPressed: saving
                              ? null
                              : () => _changeItem(
                            context,
                            ref,
                            item.productVariantId,
                          ),
                          style: TextButton.styleFrom(
                            foregroundColor: AppTheme.muted,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 8,
                            ),
                            minimumSize: const Size(44, 40),
                            textStyle: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w400,
                              letterSpacing: 0,
                            ),
                          ),
                          child: const Text('삭제'),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (!mobile) ...[
            const SizedBox(width: 16),
            _animatedValue(
              context,
              formatPrice(item.total),
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }

  Widget _freeShippingProgress(
      BuildContext context,
      CartState cart,
      int subtotal,
      ) {
    final threshold = cart.freeShippingThreshold;

    if (cart.shippingFee <= 0 ||
        threshold <= 0 ||
        threshold == 2147483647 ||
        cart.selectedCount == 0 ||
        subtotal <= 0 ||
        cart.hasUnavailableSelected ||
        cart.errorMessage != null) {
      return const SizedBox.shrink();
    }

    final achieved = subtotal >= threshold;
    final remaining = achieved ? 0 : threshold - subtotal;

    final progress = (subtotal / threshold)
        .clamp(0.0, 1.0)
        .toDouble();

    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnimatedSwitcher(
            duration: AppMotion.resolve(
              context,
              AppMotion.imageFade,
            ),
            child: Row(
              key: ValueKey(achieved),
              children: [
                Icon(
                  achieved
                      ? Icons.check_circle_outline
                      : Icons.local_shipping_outlined,
                  size: 15,
                  color: AppTheme.darkBrown,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    achieved
                        ? '기본 무료배송 기준을 달성했습니다.'
                        : '${formatPrice(remaining)} 더 구매하면 기본 배송비 무료',
                    style: AppTypography.body(
                      fontSize: 11,
                      color: AppTheme.darkBrown,
                      fontWeight: achieved
                          ? FontWeight.w600
                          : FontWeight.w400,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Semantics(
            label: '무료배송 달성률',
            value: '${(progress * 100).round()}%',
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(
                begin: 0,
                end: progress,
              ),
              duration: AppMotion.resolve(
                context,
                AppMotion.editorial,
              ),
              curve: AppMotion.standardCurve,
              builder: (context, value, child) {
                return Container(
                  height: 3,
                  color: AppTheme.line,
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: value,
                    child: const SizedBox.expand(
                      child: ColoredBox(
                        color: AppTheme.darkBrown,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment:
            MainAxisAlignment.spaceBetween,
            children: [
              Text(
                formatPrice(subtotal),
                style: AppTypography.label(
                  fontSize: 9,
                  color: AppTheme.muted,
                ),
              ),
              Text(
                formatPrice(threshold),
                style: AppTypography.label(
                  fontSize: 9,
                  color: AppTheme.muted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _summary(
      BuildContext context,
      WidgetRef ref,
      int subtotal,
    int shipping,
    int total,
      ) {
    final rates = ref.read(cartViewModelProvider);
    final shippingGuide = rates.shippingFee == 0
        ? '기본 배송비 무료'
        : rates.freeShippingThreshold == 2147483647
        ? '기본 배송비 ${formatPrice(rates.shippingFee)}'
        : '${formatPrice(rates.freeShippingThreshold)} 이상 구매 시 무료배송 · '
        '기본 배송비 ${formatPrice(rates.shippingFee)}';

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        border: Border.all(
          color: AppTheme.line,
          width: 0.8,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '주문 요약',
            style: AppTypography.serif(
              fontSize: 28,
              height: 1,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 22),
          _row('선택 상품', '${rates.selectedCount}개'),
          const SizedBox(height: 11),
          _row('선택 상품 금액', formatPrice(subtotal)),
          const SizedBox(height: 11),
          _row(
            '배송비',
            rates.selectedCount == 0
                ? '—'
                : shipping == 0
                ? '무료'
                : formatPrice(shipping),
          ),
          _freeShippingProgress(
            context,
            rates,
            subtotal,
          ),
          const Divider(height: 32),
          _row('총 결제금액', formatPrice(total), bold: true),
          if (rates.hasUnavailableSelected) ...[
            const SizedBox(height: 12),
            const Text(
              '품절 또는 판매 중단 상품을 선택 해제해주세요.',
              style: TextStyle(
                fontSize: 11,
                color: Colors.red,
              ),
            ),
          ],
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: OutlinedButton(
              onPressed: !rates.canPurchaseSelected
                  ? null
                  : () {
                if (!ref.read(authViewModelProvider).isLoggedIn) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('구매하려면 먼저 로그인해주세요.'),
                    ),
                  );
                  context.go(AppRoutePath.login);
                  return;
                }

                ref
                    .read(checkoutViewModelProvider.notifier)
                    .startCartPurchase();

                context.go(AppRoutePath.checkout);
              },
              child: AnimatedSwitcher(
                duration: AppMotion.resolve(
                  context,
                  AppMotion.fast,
                ),
                child: rates.saving
                    ? const Row(
                  key: ValueKey('saving'),
                  mainAxisAlignment:
                  MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 13,
                      height: 13,
                      child: CircularProgressIndicator(
                        strokeWidth: 1.2,
                        color: AppTheme.muted,
                      ),
                    ),
                    SizedBox(width: 10),
                    Text('장바구니 업데이트 중'),
                  ],
                )
                    : Text(
                  rates.selectedCount == 0
                      ? '주문할 상품을 선택해주세요'
                      : '선택 상품 주문하기  →',
                  key: ValueKey(
                    rates.selectedCount == 0
                        ? 'empty'
                        : 'ready',
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            shippingGuide,
            style: AppTypography.body(
              fontSize: 10.5,
              color: AppTheme.muted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _animatedValue(
      BuildContext context,
      String value, {
        required TextStyle style,
        TextAlign? textAlign,
      }) {
    final reducedMotion = AppMotion.reduceMotion(context);

    return TweenAnimationBuilder<double>(
      key: ValueKey(value),
      tween: Tween<double>(
        begin: reducedMotion ? 1.0 : 0.0,
        end: 1.0,
      ),
      duration: AppMotion.resolve(
        context,
        AppMotion.standard,
      ),
      curve: AppMotion.standardCurve,
      builder: (context, progress, child) {
        return Opacity(
          opacity: 0.65 + (0.35 * progress),
          child: Transform.translate(
            offset: Offset(0, 4 * (1 - progress)),
            child: child,
          ),
        );
      },
      child: Text(
        value,
        style: style,
        textAlign: textAlign,
      ),
    );
  }

  Widget _row(String label, String value, {bool bold = false}) {
    final style = TextStyle(
      fontSize: bold ? 16 : 12,
      fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
      color: AppTheme.text,
    );

    return Builder(
      builder: (context) {
        final mobile = MediaQuery.sizeOf(context).width < 900;

        if (!mobile) {
          return Row(
            children: [
              Text(label, style: style),
              const Spacer(),
              _animatedValue(
                context,
                value,
                style: style,
              ),
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(label, style: style),
            ),
            const SizedBox(width: 12),
            Flexible(
              child: _animatedValue(
                context,
                value,
                textAlign: TextAlign.end,
                style: style,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _AnimatedCartRows extends StatefulWidget {
  const _AnimatedCartRows({
    required this.items,
    required this.duration,
    required this.itemBuilder,
  });

  final List<CartItem> items;
  final Duration duration;
  final Widget Function(CartItem item) itemBuilder;

  @override
  State<_AnimatedCartRows> createState() =>
      _AnimatedCartRowsState();
}

class _AnimatedCartRowsState
    extends State<_AnimatedCartRows> {
  GlobalKey<AnimatedListState> _listKey =
  GlobalKey<AnimatedListState>();

  late List<CartItem> _items;

  @override
  void initState() {
    super.initState();
    _items = List<CartItem>.of(widget.items);
  }

  @override
  void didUpdateWidget(
      covariant _AnimatedCartRows oldWidget,
      ) {
    super.didUpdateWidget(oldWidget);

    final listState = _listKey.currentState;

    final nextIds = widget.items
        .map((item) => item.productVariantId)
        .toSet();

    final previousIds = _items
        .map((item) => item.productVariantId)
        .toSet();

    final previousOrder = _items
        .where((item) =>
        nextIds.contains(item.productVariantId))
        .map((item) => item.productVariantId)
        .toList();

    final nextOrder = widget.items
        .where((item) =>
        previousIds.contains(item.productVariantId))
        .map((item) => item.productVariantId)
        .toList();

    // 서버에서 기존 상품들의 순서를 변경한 경우
    // 잘못된 인덱스 애니메이션을 방지합니다.
    if (listState == null ||
        !listEquals(previousOrder, nextOrder)) {
      _items = List<CartItem>.of(widget.items);
      _listKey = GlobalKey<AnimatedListState>();
      return;
    }

    // 삭제된 상품 처리
    for (int i = _items.length - 1; i >= 0; i--) {
      final item = _items[i];

      if (!nextIds.contains(item.productVariantId)) {
        final removedItem = _items.removeAt(i);
        final removedChild =
        oldWidget.itemBuilder(removedItem);

        listState.removeItem(
          i,
              (context, animation) {
            return ExcludeFocus(
              child: ExcludeSemantics(
                child: IgnorePointer(
                  child: _transition(
                    animation,
                    removedChild,
                  ),
                ),
              ),
            );
          },
          duration: widget.duration,
        );
      }
    }

    // 신규 상품 및 실패 후 복구된 상품 처리
    for (int i = 0; i < widget.items.length; i++) {
      final item = widget.items[i];

      if (i < _items.length &&
          _items[i].productVariantId ==
              item.productVariantId) {
        _items[i] = item;
      } else {
        _items.insert(i, item);

        listState.insertItem(
          i,
          duration: widget.duration,
        );
      }
    }
  }

  Widget _transition(
      Animation<double> animation,
      Widget child,
      ) {
    final curvedAnimation = animation.drive(
      CurveTween(curve: Curves.easeInOutCubic),
    );

    return SizeTransition(
      sizeFactor: curvedAnimation,
      axisAlignment: -1,
      child: FadeTransition(
        opacity: curvedAnimation,
        child: child,
      ),
    );
  }

  Widget _freeShippingProgress(
      BuildContext context,
      CartState cart,
      int subtotal,
      ) {
    final threshold = cart.freeShippingThreshold;

    if (cart.shippingFee <= 0 ||
        threshold <= 0 ||
        threshold == 2147483647 ||
        cart.selectedCount == 0 ||
        subtotal <= 0 ||
        cart.hasUnavailableSelected ||
        cart.errorMessage != null) {
      return const SizedBox.shrink();
    }

    final achieved = subtotal >= threshold;
    final remaining = achieved ? 0 : threshold - subtotal;

    final progress = (subtotal / threshold)
        .clamp(0.0, 1.0)
        .toDouble();

    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnimatedSwitcher(
            duration: AppMotion.resolve(
              context,
              AppMotion.imageFade,
            ),
            child: Row(
              key: ValueKey(achieved),
              children: [
                Icon(
                  achieved
                      ? Icons.check_circle_outline
                      : Icons.local_shipping_outlined,
                  size: 15,
                  color: AppTheme.darkBrown,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    achieved
                        ? '기본 무료배송 기준을 달성했습니다.'
                        : '${formatPrice(remaining)} 더 구매하면 기본 배송비 무료',
                    style: AppTypography.body(
                      fontSize: 11,
                      color: AppTheme.darkBrown,
                      fontWeight: achieved
                          ? FontWeight.w600
                          : FontWeight.w400,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Semantics(
            label: '무료배송 달성률',
            value: '${(progress * 100).round()}%',
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(
                begin: 0,
                end: progress,
              ),
              duration: AppMotion.resolve(
                context,
                AppMotion.editorial,
              ),
              curve: AppMotion.standardCurve,
              builder: (context, value, child) {
                return Container(
                  height: 3,
                  color: AppTheme.line,
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: value,
                    child: const SizedBox.expand(
                      child: ColoredBox(
                        color: AppTheme.darkBrown,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment:
            MainAxisAlignment.spaceBetween,
            children: [
              Text(
                formatPrice(subtotal),
                style: AppTypography.label(
                  fontSize: 9,
                  color: AppTheme.muted,
                ),
              ),
              Text(
                formatPrice(threshold),
                style: AppTypography.label(
                  fontSize: 9,
                  color: AppTheme.muted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedList(
      key: _listKey,
      initialItemCount: _items.length,
      shrinkWrap: true,
      primary: false,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      itemBuilder: (context, index, animation) {
        final item = _items[index];

        return KeyedSubtree(
          key: ValueKey(item.productVariantId),
          child: _transition(
            animation,
            widget.itemBuilder(item),
          ),
        );
      },
    );
  }
}