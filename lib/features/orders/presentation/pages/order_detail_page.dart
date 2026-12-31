import 'package:deux_lapins/app/app_routes.dart';
import 'package:deux_lapins/core/network/customer_error.dart';
import 'package:deux_lapins/shared/widgets/app_notice.dart';
import 'package:deux_lapins/app/di/providers.dart';
import 'package:deux_lapins/core/theme/app_theme.dart';
import 'package:deux_lapins/core/theme/app_typography.dart';
import 'package:deux_lapins/shared/utils/price_formatter.dart';
import 'package:deux_lapins/shared/widgets/app_image.dart';
import 'package:deux_lapins/features/orders/domain/models/order.dart';
import 'package:deux_lapins/features/orders/presentation/viewmodels/orders_view_model.dart';
import 'package:deux_lapins/features/payments/presentation/viewmodels/payment_view_model.dart';
import 'package:deux_lapins/features/account/presentation/viewmodels/account_view_model.dart';
import 'package:deux_lapins/features/orders/presentation/widgets/order_claim_section.dart';
import 'package:deux_lapins/features/auth/presentation/viewmodels/auth_view_model.dart';
import 'package:deux_lapins/features/orders/presentation/widgets/account_orders_overview.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class OrderDetailPage extends ConsumerStatefulWidget {
  const OrderDetailPage({super.key, required this.orderId});

  final String? orderId;

  @override
  ConsumerState<OrderDetailPage> createState() => _OrderDetailPageState();
}

class _OrderDetailPageState extends ConsumerState<OrderDetailPage> {
  bool _updatingOrder = false;

  Future<void> _changeOrder(Order order, {required bool confirmPurchase}) async {
    if (_updatingOrder) return;

    final agreed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(confirmPurchase ? '구매확정' : '결제 전 주문 취소'),
        content: Text(confirmPurchase
            ? '배송 완료된 주문을 구매확정하시겠습니까?'
            : '결제 대기 중인 주문을 취소하시겠습니까?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('닫기'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(confirmPurchase ? '구매확정' : '주문 취소'),
          ),
        ],
      ),
    );

    if (agreed != true || !mounted) return;
    setState(() => _updatingOrder = true);

    try {
      final repository = ref.read(orderRepositoryProvider);

      if (confirmPurchase) {
        await repository.confirmDeliveredOrder(order.id);
      } else {
        await repository.cancelPendingOrder(order.id);
      }

      ref.invalidate(orderDetailProvider(order.id));
      ref.invalidate(ordersViewModelProvider);
      await ref.read(accountViewModelProvider.notifier).refresh();

      if (!mounted) return;

      AppNotice.success(
        confirmPurchase ? '구매확정되었습니다.' : '주문이 취소되었습니다.',
      );
    } catch (error) {
      if (!mounted) return;

      AppNotice.error(
        error,
        fallback: '주문을 처리하지 못했습니다. 다시 시도해주세요.',
      );
    } finally {
      if (mounted) setState(() => _updatingOrder = false);
    }
  }

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(() {
      if (mounted && widget.orderId != null) {
        ref.invalidate(orderDetailProvider(widget.orderId!));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final orderId = widget.orderId;
    final detail = orderId == null
        ? null
        : ref.watch(orderDetailProvider(orderId));
    final order = detail?.asData?.value;

    if (order == null) {
      if (detail?.isLoading == true) {
        return const Center(
          child: CircularProgressIndicator(strokeWidth: 1.2),
        );
      }

      return Center(
        child: Text(
          detail?.hasError == true
              ? CustomerError.message(
            detail!.error,
            fallback: '주문 상세 정보를 불러오지 못했습니다.',
          )
              : '해당 주문을 찾을 수 없습니다.',
        ),
      );
    }

    final paymentBusy = ref.watch(paymentViewModelProvider);
    final pendingApproval = order.paymentConfirming ||
        (order.paymentStatus == 'pending' &&
            ref.read(paymentViewModelProvider.notifier)
                .hasPendingConfirmation(order.id));

    final mobile = MediaQuery.sizeOf(context).width < 720;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        mobile ? 16 : 40,
        mobile ? 24 : 34,
        mobile ? 16 : 40,
        76,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 920),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextButton.icon(
              onPressed: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go(AppRoutePath.orders);
                }
              },
              icon: const Icon(Icons.arrow_back, size: 15),
              label: const Text('주문 목록'),
            ),
            const SizedBox(height: 14),
            Text(
              'ORDER  /  ${order.id}',
              style: AppTypography.label(
                fontSize: 8.5,
                letterSpacing: 1.6,
                color: AppTheme.muted,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Order Detail',
              style: AppTypography.serif(
                fontSize: mobile ? 38 : 50,
                height: 0.96,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 9),
            Text(
              '${order.date}  ·  ${orderDeliveryLabel(order)}',
              style: const TextStyle(
                fontSize: 11,
                color: AppTheme.muted,
              ),
            ),
            if (order.paymentStatus == 'pending' && order.status != 'cancelled') ...[
              const SizedBox(height: 14),
              OutlinedButton(
                onPressed: _updatingOrder || paymentBusy
                    ? null
                    : () => context.go(AppRoutePath.orderCompleteFor(order.id)),
                child: Text(pendingApproval ? '결제 결과 확인' : '결제하기'),
              ),
              if (!pendingApproval) ...[
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _updatingOrder || paymentBusy
                      ? null
                      : () => _changeOrder(order, confirmPurchase: false),
                  icon: const Icon(Icons.cancel_outlined, size: 18),
                  label: Text(_updatingOrder ? '처리 중...' : '결제 전 주문 취소'),
                ),
              ],
            ],
            if (order.paymentStatus == 'paid' && order.status == 'delivered') ...[
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: _updatingOrder
                    ? null
                    : () => _changeOrder(order, confirmPurchase: true),
                icon: const Icon(Icons.check_circle_outline, size: 18),
                label: Text(_updatingOrder ? '처리 중...' : '구매확정'),
              ),
            ],
            const SizedBox(height: 28),
            const Divider(height: 1),
            const SizedBox(height: 20),
            for (final item in order.items)
              Padding(
                padding: const EdgeInsets.only(bottom: 18),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: mobile ? 86 : 110,
                      child: AppImage(
                        url: item.imageUrl.isEmpty
                            ? order.imageUrl
                            : item.imageUrl,
                        aspectRatio: 0.78,
                      ),
                    ),
                    const SizedBox(width: 18),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.productName,
                            style: AppTypography.serif(
                              fontSize: mobile ? 19 : 24,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${item.color} / ${item.size} · ${item.quantity}개',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppTheme.muted,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            formatPrice(item.total),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            '상품별 운송장 정보는 제공되지 않습니다.',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppTheme.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            const Divider(height: 48),
            OrderClaimSection(order: order),
            const Divider(height: 48),
            Text(
              '배송 정보',
              style: AppTypography.label(
                fontSize: 9,
                letterSpacing: 1.4,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            Text('${order.recipientName} · ${order.recipientPhone}'),
            const SizedBox(height: 6),
            Text(
              '(${order.postcode}) ${order.address} ${order.detailAddress}'.trim(),
              style: const TextStyle(color: AppTheme.muted),
            ),
            const Divider(height: 48),
            Text(
              '결제 정보',
              style: AppTypography.label(
                fontSize: 9,
                letterSpacing: 1.4,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              switch (order.paymentStatus) {
                'pending' => pendingApproval ? '결제 결과 확인 중' : '결제 대기',
                'paid' => '결제 완료',
                'cancelled' => '결제 취소',
                'refunded' => '환불 처리',
                _ => '결제 상태 확인',
              },
            ),
            const SizedBox(height: 8),
            Text('상품 금액 · ${formatPrice(order.productAmount)}'),
            const SizedBox(height: 6),
            Text('배송비 · ${formatPrice(order.shippingFee)}'),
            const SizedBox(height: 10),
            Text(
              '총 결제금액 · ${formatPrice(order.total)}',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

class _ItemTrackingStatus extends ConsumerStatefulWidget {
  const _ItemTrackingStatus({
    required this.orderId,
    required this.item,
  });

  final String orderId;
  final OrderItem item;

  @override
  ConsumerState<_ItemTrackingStatus> createState() =>
      _ItemTrackingStatusState();
}

class _ItemTrackingStatusState
    extends ConsumerState<_ItemTrackingStatus> {
  Future<Map<String, dynamic>>? _request;

  void _load() {
    final userId = ref.read(authViewModelProvider).user?.id;
    if (userId == null) return;

    setState(() {
      _request = ref.read(orderRepositoryProvider).getItemTracking(
        userId,
        widget.orderId,
        widget.item.orderItemId,
      );
    });
  }

  @override
  void initState() {
    super.initState();

    Future<void>.microtask(() {
      if (mounted) _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: FutureBuilder<Map<String, dynamic>>(
            future: _request,
            builder: (context, snapshot) {
              if (_request == null ||
                  snapshot.connectionState == ConnectionState.waiting) {
                return const Text('배송상태 조회 중');
              }

              if (snapshot.hasError) {
                return Text(
                  CustomerError.message(
                    snapshot.error,
                    fallback: '배송 정보를 불러오지 못했습니다.',
                  ),
                );
              }

              final result = snapshot.data;
              final label =
                  result?['label']?.toString() ?? '확인 불가';

              return Text('배송상태: $label');
            },
          ),
        ),
        TextButton(
          onPressed: _load,
          child: const Text('다시 조회'),
        ),
      ],
    );
  }
}
