import 'package:deux_lapins/features/orders/domain/models/order.dart';

class OrderApiMapper {
  const OrderApiMapper._();

  static String _formatDate(String value) {
    final date = DateTime.parse(value).toLocal();
    return '${date.year}.${date.month.toString().padLeft(2, '0')}.${date.day.toString().padLeft(2, '0')}';
  }

  static Order summaryFromJson(Map<String, dynamic> json) => Order(
    id: json['orderNumber'] as String,
    date: _formatDate(json['orderedAt'] as String),
    status: json['orderStatus'] as String,
    itemName: json['representativeProductName'] as String? ?? '',
    itemCount: (json['itemCount'] as num).toInt(),
    total: (json['totalAmount'] as num).toInt(),
    imageUrl: json['representativeImageUrl'] as String? ?? '',
    paymentStatus: json['paymentStatus'] as String,
    paymentConfirming: json['paymentConfirming'] as bool,
    deliveryStatus: json['orderStatus'] as String,
  );

  static Order orderFromJson(Map<String, dynamic> json) {
    final rows = (json['items'] as List<dynamic>)
        .map((raw) => itemFromJson(Map<String, dynamic>.from(raw as Map)))
        .toList(growable: false);

    return Order(
      id: json['orderNumber'] as String,
      date: _formatDate(json['orderedAt'] as String),
      status: json['orderStatus'] as String,
      itemName: rows.isEmpty ? '' : rows.first.productName,
      itemCount: rows.fold<int>(0, (sum, item) => sum + item.quantity),
      total: (json['totalAmount'] as num).toInt(),
      imageUrl: rows.isEmpty ? '' : rows.first.imageUrl,
      paymentStatus: json['paymentStatus'] as String,
      paymentConfirming: json['paymentConfirming'] as bool,
      expiresAt: json['expiresAt'] == null
          ? null
          : DateTime.parse(json['expiresAt'] as String),
      deliveryStatus: json['orderStatus'] as String,
      recipientName: json['recipientName'] as String,
      recipientPhone: json['recipientPhone'] as String? ?? '',
      postcode: json['recipientPostcode'] as String? ?? '',
      address: json['recipientAddress'] as String,
      detailAddress: json['recipientDetailAddress'] as String? ?? '',
      productAmount: (json['productAmount'] as num).toInt(),
      shippingFee: (json['shippingFee'] as num).toInt(),
      items: rows,
    );
  }

  static OrderItem itemFromJson(Map<String, dynamic> json) => OrderItem(
    variantId: '${json['variantId']}',
    orderItemId: '${json['id']}',
    productId: json['productId']?.toString() ?? '',
    productName: json['productName'] as String,
    productCode: json['productCode'] as String? ?? '',
    color: json['colorName'] as String? ?? '',
    size: json['sizeName'] as String? ?? '',
    imageUrl: json['imageUrl'] as String? ?? '',
    quantity: (json['quantity'] as num).toInt(),
    unitPrice: (json['unitPrice'] as num).toInt(),
  );
}
