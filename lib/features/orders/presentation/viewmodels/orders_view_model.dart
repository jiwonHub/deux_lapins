import 'package:deux_lapins/app/di/providers.dart';
import 'package:deux_lapins/core/network/customer_error.dart';
import 'package:deux_lapins/features/orders/domain/models/order.dart';
import 'package:deux_lapins/features/auth/presentation/viewmodels/auth_view_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class OrdersState {
  const OrdersState({
    this.orders = const [],
    this.loading = true,
    this.errorMessage,
  });

  final List<Order> orders;
  final bool loading;
  final String? errorMessage;
}

class OrdersViewModel extends AutoDisposeNotifier<OrdersState> {
  int _requestVersion = 0;

  @override
  OrdersState build() {
    _requestVersion++;

    ref.onDispose(() {
      _requestVersion++;
    });

    final userId = ref.watch(authViewModelProvider.select((value) => value.user?.id));
    if (userId != null) Future<void>.microtask(refresh);
    return OrdersState(loading: userId != null);
  }

  Future<void> refresh() async {
    final userId = ref.read(authViewModelProvider).user?.id;
    if (userId == null) return;

    final requestVersion = ++_requestVersion;

    bool isCurrent() {
      return requestVersion == _requestVersion &&
          ref.read(authViewModelProvider).user?.id == userId;
    }

    final previousOrders = state.orders;
    state = OrdersState(orders: previousOrders);

    try {
      final orders = await ref.read(orderRepositoryProvider).getOrders(userId);

      if (!isCurrent()) return;

      state = OrdersState(
        orders: orders,
        loading: false,
      );
    } catch (error) {
      if (!isCurrent()) return;

      state = OrdersState(
        orders: previousOrders,
        loading: false,
        errorMessage: CustomerError.report(
          error,
          fallback: '주문 내역을 불러오지 못했습니다. 다시 시도해주세요.',
        ),
      );
    }
  }
}

final ordersViewModelProvider =
NotifierProvider.autoDispose<OrdersViewModel, OrdersState>(
  OrdersViewModel.new,
);

final orderDetailProvider =
FutureProvider.autoDispose.family<Order?, String>(
      (ref, orderId) async {
    final userId = ref.watch(
      authViewModelProvider.select((value) => value.user?.id),
    );

    if (userId == null) return null;

    return ref.watch(orderRepositoryProvider).getOrder(userId, orderId);
  },
);