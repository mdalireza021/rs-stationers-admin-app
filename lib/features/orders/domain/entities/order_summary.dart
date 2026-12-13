import 'order_step.dart';

export 'order_step.dart';

class OrderSummary {
  const OrderSummary({
    required this.orderId,
    required this.customOrderNumber,
    required this.customerId,
    required this.customerName,
    required this.customerEmail,
    required this.phone,
    required this.orderStatus,
    required this.paymentStatus,
    required this.shippingStatus,
    required this.itemCount,
    required this.orderTotal,
    required this.createdAt,
  });

  final int orderId;
  final String customOrderNumber;
  final int? customerId;
  final String customerName;
  final String? customerEmail;

  /// Null when the store does not ask for one.
  final String? phone;
  final String orderStatus;
  final String paymentStatus;
  final String shippingStatus;
  final int itemCount;
  final double orderTotal;
  final DateTime? createdAt;

  OrderStep get step => orderStepOf(orderStatus, shippingStatus);
}
