class Order {
  const Order({
    required this.id,
    required this.date,
    required this.status,
    required this.itemName,
    required this.itemCount,
    required this.total,
    required this.imageUrl,
    this.userId = '',
    this.paymentStatus = '',
    this.paymentConfirming = false,
    this.expiresAt,
    this.deliveryStatus = '',
    this.paymentMethod = '',
    this.recipientName = '',
    this.recipientPhone = '',
    this.postcode = '',
    this.address = '',
    this.detailAddress = '',
    this.productAmount = 0,
    this.shippingFee = 0,
    this.items = const [],
  });

  final String id;
  final String date;
  final String status;
  final String itemName;
  final int itemCount;
  final int total;
  final String imageUrl;
  final String userId;
  final String paymentStatus;
  final bool paymentConfirming;
  final DateTime? expiresAt;
  final String deliveryStatus;
  final String paymentMethod;
  final String recipientName;
  final String recipientPhone;
  final String postcode;
  final String address;
  final String detailAddress;
  final int productAmount;
  final int shippingFee;
  final List<OrderItem> items;

  bool get canStartPayment =>
      paymentStatus == 'pending' &&
          status != 'cancelled' &&
          !paymentConfirming &&
          (expiresAt == null || DateTime.now().isBefore(expiresAt!));
}

class OrderItem {
  const OrderItem({
    required this.variantId,
    this.orderItemId = '',
    this.productId = '',
    required this.productName,
    required this.productCode,
    required this.color,
    required this.size,
    required this.imageUrl,
    required this.quantity,
    required this.unitPrice,
    this.carrier = '',
    this.trackingNumber = '',
    this.deliveryStatus = 'preparing',
  });

  final String variantId;
  final String orderItemId;
  final String productId;
  final String productName;
  final String productCode;
  final String color;
  final String size;
  final String imageUrl;
  final int quantity;
  final int unitPrice;
  final String carrier;
  final String trackingNumber;
  final String deliveryStatus;

  int get total => quantity * unitPrice;
}
