import 'package:deux_lapins/app/app_routes.dart';
import 'package:deux_lapins/core/theme/app_theme.dart';
import 'package:deux_lapins/shared/utils/price_formatter.dart';
import 'package:deux_lapins/features/orders/presentation/viewmodels/orders_view_model.dart';
import 'package:deux_lapins/core/theme/app_typography.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class OrderCompletePage extends ConsumerWidget {
  const OrderCompletePage({
    super.key,
    required this.orderNumber,
  });

  final String? orderNumber;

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
                '${order.paymentStatus == 'paid' ? '결제 완료' : '결제 대기'} · ${formatPrice(order.total)}',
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
                '주문이 서버에 접수되었습니다. '
                    '결제 상태가 대기 중이라면 결제가 완료된 것은 아닙니다. '
                    '주문 내역에서 접수 결과를 확인할 수 있습니다.',
                textAlign: TextAlign.center,
                style: AppTypography.body(
                  fontSize: 12,
                  color: AppTheme.muted,
                ),
              ),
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
