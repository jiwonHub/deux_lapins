import 'package:deux_lapins/app/app_routes.dart';
import 'package:deux_lapins/core/network/customer_error.dart';
import 'package:deux_lapins/shared/widgets/app_notice.dart';
import 'package:deux_lapins/core/theme/app_theme.dart';
import 'package:deux_lapins/shared/utils/price_formatter.dart';
import 'package:deux_lapins/features/orders/presentation/viewmodels/orders_view_model.dart';
import 'package:deux_lapins/features/payments/presentation/viewmodels/payment_view_model.dart';
import 'package:deux_lapins/core/theme/app_typography.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class OrderCompletePage extends ConsumerWidget {
  const OrderCompletePage({
    super.key,
    required this.orderNumber,
    this.paymentError,
  });

  final String? orderNumber;
  final String? paymentError;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final number = orderNumber?.trim();

    if (number == null || number.isEmpty) {
      return Center(
        child: TextButton(
          onPressed: () => context.go(AppRoutePath.orders),
          child: const Text('확인할 주문이 없습니다. 주문 내역 보기'),
        ),
      );
    }

    final detail = ref.watch(orderDetailProvider(number));

    if (detail.isLoading) {
      return const Center(
        child: CircularProgressIndicator(strokeWidth: 1.2),
      );
    }

    if (detail.hasError) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('주문 정보를 불러오지 못했습니다.'),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () =>
                  ref.invalidate(orderDetailProvider(number)),
              child: const Text('다시 시도'),
            ),
            TextButton(
              onPressed: () => context.go(AppRoutePath.orders),
              child: const Text('주문 내역 보기'),
            ),
          ],
        ),
      );
    }

    final order = detail.asData?.value;

    if (order == null) {
      return Center(
        child: TextButton(
          onPressed: () => context.go(AppRoutePath.orders),
          child: const Text('확인할 주문이 없습니다. 주문 내역 보기'),
        ),
      );
    }
    final paymentBusy = ref.watch(paymentViewModelProvider);
    final pendingApproval = order.paymentConfirming ||
        (order.paymentStatus == 'pending' &&
            ref.read(paymentViewModelProvider.notifier)
                .hasPendingConfirmation(order.id));

    final paymentLabel = switch (order.paymentStatus) {
      'paid' => '결제 완료',
      'cancelled' => '결제 취소',
      'refunded' => '환불 처리',
      'pending' => pendingApproval ? '결제 결과 확인 중' : '결제 대기',
      _ => '결제 상태 확인',
    };

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: Column(
            children: [
              const Icon(Icons.check, size: 34),
              const SizedBox(height: 24),
              Text(
                'Order Received',
                style: AppTypography.serif(
                  fontSize: 48,
                  height: 0.95,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '주문해주셔서 감사합니다.',
                style: AppTypography.body(fontSize: 13),
              ),
              const SizedBox(height: 8),
              Text(
                'ORDER  /  ${order.id}',
                style: AppTypography.label(
                  fontSize: 8.5,
                  letterSpacing: 1.35,
                  color: AppTheme.muted,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '$paymentLabel · ${formatPrice(order.total)}',
                style: AppTypography.body(fontSize: 12),
              ),
              const SizedBox(height: 12),
              Text('${order.recipientName} · ${order.address} ${order.detailAddress}',
                  textAlign: TextAlign.center,
                  style: AppTypography.body(fontSize: 12)),
              const SizedBox(height: 30),
              const Divider(height: 1),
              const SizedBox(height: 22),
              Text(
                '주문이 접수되었습니다. '
                    '결제 대기 중인 주문은 결제를 완료해주세요. '
                    '주문 내역에서 진행 상태를 확인할 수 있습니다.',
                textAlign: TextAlign.center,
                style: AppTypography.body(
                  fontSize: 12,
                  color: AppTheme.muted,
                ),
              ),
              if (order.paymentStatus == 'pending' &&
                  order.status != 'cancelled') ...[
                const SizedBox(height: 18),
                if (paymentError != null)
                  Text(
                    CustomerError.message(
                      paymentError,
                      fallback: '결제가 완료되지 않았습니다. 결제 상태를 확인해주세요.',
                    ),
                    textAlign: TextAlign.center,
                    style: AppTypography.body(color: Colors.red),
                  ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: paymentBusy ? null : () async {
                    try {
                      final attempt = await ref
                          .read(paymentViewModelProvider.notifier)
                          .openOrResume(order.id);

                      if (!context.mounted || attempt == null) return;

                      context.go(AppRoutePath.paymentSuccessFor(
                        orderNumber: attempt.orderNumber,
                        paymentKey: attempt.paymentKey!,
                        amount: attempt.amount,
                      ));
                    } catch (error) {
                      if (!context.mounted) return;
                      AppNotice.error(
                        error,
                        fallback: '결제 진행 상태를 확인하지 못했습니다. 주문 내역에서 결제 상태를 확인해주세요.',
                      );
                    }
                  },
                  child: Text(paymentBusy
                      ? '처리 중...'
                      : pendingApproval ? '결제 결과 확인' : '결제하기'),
                ),
              ],
              const SizedBox(height: 30),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: [
                  OutlinedButton(
                    onPressed: () => context.go(AppRoutePath.orders),
                    child: const Text('주문 내역 보기'),
                  ),
                  FilledButton(
                    onPressed: () => context.go(AppRoutePath.home),
                    child: const Text('쇼핑 계속하기'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
