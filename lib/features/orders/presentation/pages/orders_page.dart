import 'package:deux_lapins/app/app_routes.dart';
import 'package:deux_lapins/core/theme/app_theme.dart';
import 'package:deux_lapins/core/theme/app_typography.dart';
import 'package:deux_lapins/shared/utils/price_formatter.dart';
import 'package:deux_lapins/shared/widgets/app_image.dart';
import 'package:deux_lapins/features/orders/presentation/viewmodels/orders_view_model.dart';
import 'package:deux_lapins/features/orders/presentation/widgets/account_orders_overview.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class OrdersPage extends ConsumerStatefulWidget {
  const OrdersPage({super.key});

  @override
  ConsumerState<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends ConsumerState<OrdersPage> {
  String _selectedStatus = '전체 주문';
  String _searchQuery = '';

  static const _statuses = [
    '전체 주문',
    '결제 대기',
    '상품 준비',
    '배송 중',
    '배송 완료',
    '구매확정',
    '취소/반품',
    '상태 확인',
  ];

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(ordersViewModelProvider);
    final mobile = MediaQuery.sizeOf(context).width < 720;
    final query = _searchQuery.trim().toLowerCase();

    final visibleOrders = state.orders.where((order) {
      final matchesStatus =
          _selectedStatus == '전체 주문' ||
              orderDeliveryLabel(order) == _selectedStatus;

      final matchesQuery =
          query.isEmpty ||
              order.id.toLowerCase().contains(query) ||
              order.itemName.toLowerCase().contains(query);

      return matchesStatus && matchesQuery;
    }).toList(growable: false);

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        mobile ? 16 : 40,
        mobile ? 26 : 36,
        mobile ? 16 : 40,
        76,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'ACCOUNT  /  ORDER HISTORY',
            style: AppTypography.label(
              fontSize: 8.5,
              letterSpacing: 1.7,
              color: AppTheme.muted,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Orders',
            style: AppTypography.serif(
              fontSize: mobile ? 42 : 58,
              height: 0.95,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 28),
          Row(
            children: [
              Expanded(
                child: TextField(
                  style: const TextStyle(fontFamily: 'NotoSansKR'),
                  onChanged: (value) {
                    setState(() => _searchQuery = value);
                  },
                  decoration: const InputDecoration(
                    hintText: '주문번호 또는 상품명 검색',
                    prefixIcon: Icon(Icons.search, size: 20),
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              IconButton(
                tooltip: '주문내역 새로고침',
                onPressed: state.loading
                    ? null
                    : () => ref
                    .read(ordersViewModelProvider.notifier)
                    .refresh(),
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final status in _statuses)
                ChoiceChip(
                  label: Text(status),
                  selected: _selectedStatus == status,
                  onSelected: (_) {
                    setState(() => _selectedStatus = status);
                  },
                ),
            ],
          ),
          const SizedBox(height: 16),
          if (!state.loading && state.errorMessage == null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                '총 ${visibleOrders.length}건',
                style: AppTypography.body(
                  fontSize: 11,
                  color: AppTheme.muted,
                ),
              ),
            ),
          const Divider(height: 1),
          if (state.loading)
            const Padding(
              padding: EdgeInsets.only(top: 24),
              child: CircularProgressIndicator(strokeWidth: 1.2),
            )
          else if (state.errorMessage != null)
            Padding(
              padding: const EdgeInsets.only(top: 24),
              child: Text('주문내역 조회 실패: ${state.errorMessage}'),
            )
          else if (visibleOrders.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 24),
                child: Text(
                  state.orders.isEmpty
                      ? '아직 주문내역이 없습니다.'
                      : '검색 조건에 맞는 주문이 없습니다.',
                ),
              )
            else
              ...visibleOrders.map(
              (order) => InkWell(
                onTap: () => context.push(AppRoutePath.orderDetail(order.id)),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  decoration: const BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: AppTheme.line),
                    ),
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: mobile ? 86 : 110,
                        child: AppImage(
                          url: order.imageUrl,
                          aspectRatio: 0.78,
                        ),
                      ),
                      const SizedBox(width: 18),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              orderDeliveryLabel(order),
                              style: AppTypography.label(
                                fontSize: 8.5,
                                letterSpacing: 1.35,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              order.itemName.toUpperCase(),
                              style: AppTypography.serif(
                                fontSize: 21,
                                height: 1,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              '상품 ${order.itemCount}개  ·  ${order.date}',
                              style: AppTypography.body(
                                fontSize: 11,
                                color: AppTheme.muted,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              '주문번호 ${order.id}',
                              style: AppTypography.body(
                                fontSize: 11,
                                color: AppTheme.muted,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              formatPrice(order.total),
                              style: const TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      const Text('→'),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
