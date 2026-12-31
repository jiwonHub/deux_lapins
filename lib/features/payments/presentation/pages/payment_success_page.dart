import 'package:deux_lapins/app/app_routes.dart';
import 'package:deux_lapins/core/network/customer_error.dart';
import 'package:deux_lapins/features/payments/presentation/viewmodels/payment_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class PaymentSuccessPage extends ConsumerStatefulWidget {
  const PaymentSuccessPage({
    super.key,
    required this.orderNumber,
    required this.paymentKey,
    required this.amount,
  });

  final String? orderNumber;
  final String? paymentKey;
  final String? amount;

  @override
  ConsumerState<PaymentSuccessPage> createState() => _PaymentSuccessPageState();
}

class _PaymentSuccessPageState extends ConsumerState<PaymentSuccessPage> {
  bool _loading = true;
  bool _running = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(() {
      if (mounted) _confirm();
    });
  }

  Future<void> _confirm() async {
    if (_running) return;
    _running = true;

    final number = widget.orderNumber;
    final key = widget.paymentKey;
    final amount = int.tryParse(widget.amount ?? '');

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      if (number == null || key == null || amount == null) {
        throw StateError('결제 인증 정보가 누락되었습니다.');
      }

      await ref.read(paymentViewModelProvider.notifier).confirm(
        orderNumber: number,
        paymentKey: key,
        amount: amount,
      );

      if (!mounted) return;
      context.go(AppRoutePath.orderCompleteFor(number));
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = CustomerError.report(
          error,
          fallback: '결제 결과를 확인하지 못했습니다.',
        );
      });
    } finally {
      _running = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_loading) ...[
              const CircularProgressIndicator(strokeWidth: 1.2),
              const SizedBox(height: 20),
              const Text('결제 결과를 확인하고 있습니다.'),
            ] else ...[
              Text(_error ?? '결제 결과를 확인하지 못했습니다.'),
              const SizedBox(height: 12),
              const Text('새 결제창을 열지 말고 기존 결제 결과를 다시 확인해주세요.'),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: _confirm,
                child: const Text('같은 결제 다시 확인'),
              ),
              TextButton(
                onPressed: () => context.go(AppRoutePath.orders),
                child: const Text('주문 내역 보기'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}