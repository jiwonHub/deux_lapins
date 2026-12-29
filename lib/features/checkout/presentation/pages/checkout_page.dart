import 'package:deux_lapins/app/app_routes.dart';
import 'package:deux_lapins/app/di/providers.dart';
import 'package:deux_lapins/core/theme/app_theme.dart';
import 'package:deux_lapins/core/theme/app_typography.dart';
import 'package:deux_lapins/shared/utils/address_search.dart';
import 'package:deux_lapins/shared/utils/price_formatter.dart';
import 'package:deux_lapins/features/account/presentation/viewmodels/account_view_model.dart';
import 'package:deux_lapins/features/cart/presentation/viewmodels/cart_view_model.dart';
import 'package:deux_lapins/features/checkout/presentation/viewmodels/checkout_view_model.dart';
import 'package:deux_lapins/features/store_settings/presentation/viewmodels/store_settings_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class CheckoutPage extends ConsumerWidget {
  const CheckoutPage({super.key});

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
    final checkout = ref.watch(checkoutViewModelProvider);
    final account = ref.watch(accountViewModelProvider);
    final cart = ref.watch(cartViewModelProvider);
    final mobile = width < 900;

    final direct = checkout.isDirectPurchase;
    final cartItems = checkout.cartItemsFor(cart);

    final subtotal = checkout.subtotalFor(cart);

    final settingsState = ref.watch(
      storeSettingsViewModelProvider,
    );

    final settings = settingsState.asData?.value;

    final shippingReady =
        settings != null &&
            !settingsState.isLoading &&
            !settingsState.hasError;

    final hasItems = direct
        ? checkout.directOptions.isNotEmpty
        : cartItems.isNotEmpty;

    final threshold = settings?.freeShippingThreshold;

    final int? shipping = !shippingReady
        ? null
        : !hasItems ||
        (threshold != null && subtotal >= threshold)
        ? 0
        : settings!.shippingFee;

    final int? total =
    shipping == null ? null : subtotal + shipping;

    final form = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _StepTitle(number: '01', title: '배송 정보'),
        const SizedBox(height: 20),
        if (account.loading)
          const LinearProgressIndicator(minHeight: 2),
        if (account.addresses.isNotEmpty) ...[
          DropdownButtonFormField<String>(
            isExpanded: mobile,
            value: account.addresses.any(
                  (item) => item.id == checkout.selectedAddressId,
            ) ? checkout.selectedAddressId : null,
            decoration: const InputDecoration(labelText: '저장된 배송지 선택'),
            hint: const Text('배송지를 선택해주세요'),
            items: account.addresses.map((item) => DropdownMenuItem<String>(
              value: item.id,
              child: Text(
                '${item.isDefault ? "[기본] " : ""}${item.recipientName} · ${item.address}',
                overflow: TextOverflow.ellipsis,
              ),
            )).toList(growable: false),
            onChanged: checkout.submitting ? null : (id) {
              if (id == null) return;
              for (final address in account.addresses) {
                if (address.id == id) {
                  ref.read(checkoutViewModelProvider.notifier)
                      .selectSavedAddress(address);
                  break;
                }
              }
            },
          ),
          const SizedBox(height: 20),
        ],
        _field('이름', checkout.name, ref.read(checkoutViewModelProvider.notifier).setName,
            key: ValueKey('recipient-${checkout.addressSearchRevision}')),
        const SizedBox(height: 16),
        _field('휴대폰 번호', checkout.phone, ref.read(checkoutViewModelProvider.notifier).setPhone,
            key: ValueKey('phone-${checkout.addressSearchRevision}')),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _field(
                '우편번호',
                checkout.postcode,
                ref.read(checkoutViewModelProvider.notifier).setPostcode,
                key: ValueKey('postcode-${checkout.addressSearchRevision}'),
              ),
            ),
            const SizedBox(width: 10),
            OutlinedButton(
              onPressed: () async {
                final result = await searchKoreanAddress(context);
                if (!context.mounted || result == null) return;

                ref.read(checkoutViewModelProvider.notifier).selectAddress(
                  result.postcode,
                  result.address,
                );
              },
              child: const Text('주소 찾기'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _field(
          '주소',
          checkout.address,
          ref.read(checkoutViewModelProvider.notifier).setAddress,
          key: ValueKey('address-${checkout.addressSearchRevision}'),
        ),
        const SizedBox(height: 16),
        _field('상세 주소', checkout.detailAddress, ref.read(checkoutViewModelProvider.notifier).setDetailAddress,
            key: ValueKey('detail-${checkout.addressSearchRevision}')),
        const SizedBox(height: 16),
        TextFormField(
          initialValue: checkout.deliveryMemo,
          style: const TextStyle(fontFamily: 'NotoSansKR'),
          enabled: !checkout.submitting,
          minLines: 2,
          maxLines: 4,
          maxLength: 200,
          onChanged: ref
              .read(checkoutViewModelProvider.notifier)
              .setDeliveryMemo,
          decoration: const InputDecoration(
            labelText: '배송 메모 (선택)',
            hintText: '배송 시 요청사항을 입력해주세요.',
            alignLabelWithHint: true,
          ),
        ),
        const SizedBox(height: 10),
        CheckboxListTile(
          value: checkout.saveAddress,
          onChanged: checkout.submitting
              ? null
              : (value) => ref
              .read(checkoutViewModelProvider.notifier)
              .toggleAddress(value ?? false),
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          title: const Text(
            '기본 배송지로 저장',
            style: TextStyle(fontSize: 12),
          ),
        ),
        const Divider(height: 50),
        const _StepTitle(number: '02', title: '결제 안내'),
        const SizedBox(height: 14),
        const Text(
          '주문을 접수한 후 최종 결제 금액을 확인하고 '
              '토스페이먼츠 카드·간편결제창에서 결제할 수 있습니다.',
          style: TextStyle(
            fontSize: 12,
            color: AppTheme.muted,
            height: 1.6,
          ),
        ),
        const Divider(height: 50),
        const _StepTitle(number: '03', title: '약관 동의'),
        const SizedBox(height: 10),
        CheckboxListTile(
          value: checkout.agreed,
          onChanged: (value) => ref
              .read(checkoutViewModelProvider.notifier)
              .toggleAgreement(value ?? false),
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          title: const Text(
            '주문, 결제, 교환 및 반품 정책에 동의합니다.',
            style: TextStyle(fontSize: 12),
          ),
        ),
      ],
    );

    final summary = Container(
      padding: EdgeInsets.all(mobile ? 16 : 24),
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
            '주문 상품',
            style: AppTypography.serif(
              fontSize: 28,
              height: 1,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 20),
          if (direct)
            ...checkout.directOptions.map(
                  (option) => Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${checkout.directProduct!.name} / '
                            '${option.variant.color} / '
                            '${option.variant.size} × ${option.quantity}',
                        style: const TextStyle(fontSize: 11.5),
                      ),
                    ),
                    Text(
                      formatPrice(
                        option.lineAmount(checkout.directProduct!),
                      ),
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ),
            )
          else
            ...cartItems.map(
                  (item) => Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${item.displayName} / '
                          '${item.color} / '
                          '${item.size} × ${item.quantity}',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                  ),
                  Text(
                    formatPrice(item.total),
                    style: const TextStyle(fontSize: 11.5),
                  ),
                ],
              ),
            ),
          ),
          if (!direct &&
              !cart.loading &&
              !cart.saving &&
              !checkout.canSubmitCart(cart)) ...[
            const Text(
              '구매할 상품을 장바구니에서 다시 선택해주세요.',
              style: TextStyle(
                fontSize: 12,
                color: Colors.red,
              ),
            ),
            TextButton(
              onPressed: () => context.go(AppRoutePath.cart),
              child: const Text('장바구니로 돌아가기'),
            ),
          ],
          const Divider(height: 24),
          _summaryRow('상품 금액', formatPrice(subtotal)),
          const SizedBox(height: 10),
          _summaryRow(
            '기본 배송비',
            shipping == null
                ? '확인 중'
                : shipping == 0
                ? '무료'
                : formatPrice(shipping),
          ),

          if (settingsState.hasError) ...[
            const SizedBox(height: 10),
            Text(
              '배송비 정보를 불러오지 못했습니다.',
              style: AppTypography.body(
                fontSize: 12,
                color: Colors.red,
              ),
            ),
            TextButton(
              onPressed: () => ref.invalidate(
                storeSettingsViewModelProvider,
              ),
              child: const Text('다시 시도'),
            ),
          ],

          const Divider(height: 28),

          _summaryRow(
            '예상 결제금액',
            total == null ? '—' : formatPrice(total),
            bold: true,
          ),

          const SizedBox(height: 10),

          Text(
            '제주 및 도서산간 지역은 추가 배송비가 '
                '발생할 수 있으며, 최종 금액은 주문 접수 시 확정됩니다.',
            style: AppTypography.body(
              fontSize: 11,
              height: 1.5,
              color: AppTheme.muted,
            ),
          ),

          const SizedBox(height: 22),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: OutlinedButton(
              onPressed: !shippingReady ||
                  total == null ||
                  (!direct && !checkout.canSubmitCart(cart)) ||
                  !checkout.agreed ||
                  checkout.submitting
                  ? null
                  : () async {
                try {
                  final order = await ref
                      .read(checkoutViewModelProvider.notifier)
                      .submit(expectedTotal: total);
                  if (!context.mounted) return;

                  final warning =
                      ref.read(checkoutViewModelProvider).errorMessage;
                  if (warning != null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(warning)),
                    );
                  }

                  context.go(
                    AppRoutePath.orderCompleteFor(order.id),
                  );
                } catch (error) {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('주문 실패: $error')),
                  );
                }
              },
              child: Text(
                checkout.submitting
                    ? '주문 처리 중...'
                    : total == null
                    ? '주문 금액 확인 중...'
                    : '${formatPrice(total)} 결제 단계로 이동  →',
              ),
            ),
          ),
        ],
      ),
    );

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        mobile ? 16 : 34,
        mobile ? 24 : 34,
        mobile ? 16 : 34,
        76,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'ORDER  /  SECURE CHECKOUT',
            style: AppTypography.label(
              fontSize: 8.5,
              letterSpacing: 1.7,
              color: AppTheme.muted,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Checkout',
            style: AppTypography.serif(
              fontSize: mobile ? 42 : 58,
              height: 0.95,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 28),
          const Divider(height: 1),
          const SizedBox(height: 28),
          if (mobile)
            Column(
              children: [
                form,
                const SizedBox(height: 34),
                summary,
              ],
            )
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 7, child: form),
                const SizedBox(width: 52),
                Expanded(flex: 4, child: summary),
              ],
            ),
        ],
      ),
    );
  }

  static Widget _field(
      String label,
      String initial,
      ValueChanged<String> onChanged, {
        Key? key,
      }) {
    return TextFormField(
      key: key,
      style: const TextStyle(fontFamily: 'NotoSansKR'),
      initialValue: initial,
      onChanged: onChanged,
      decoration: InputDecoration(labelText: label),
    );
  }

  static Widget _summaryRow(
      String label,
      String value, {
        bool bold = false,
      }) {
    final style = TextStyle(
      fontSize: 12,
      fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
    );

    return Builder(
      builder: (context) {
        final mobile = MediaQuery.sizeOf(context).width < 900;

        if (!mobile) {
          return Row(
            children: [
              Text(
                label,
                style: style,
              ),
              const Spacer(),
              Text(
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
              child: Text(
                label,
                style: style,
              ),
            ),
            const SizedBox(width: 12),
            Flexible(
              child: Text(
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

class _StepTitle extends StatelessWidget {
  const _StepTitle({required this.number, required this.title});

  final String number;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          number,
          style: AppTypography.label(
            fontSize: 8.5,
            letterSpacing: 1.3,
            color: AppTheme.muted,
          ),
        ),
        const SizedBox(width: 12),
        Text(
          title,
          style: AppTypography.label(
            fontSize: 10,
            letterSpacing: 1.45,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
