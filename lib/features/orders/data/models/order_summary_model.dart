import '../../../../core/format.dart';
import '../../domain/entities/order_summary.dart';

class OrderSummaryModel extends OrderSummary {
  const OrderSummaryModel({
    required super.orderId,
    required super.customOrderNumber,
    required super.customerId,
    required super.customerName,
    required super.customerEmail,
    required super.phone,
    required super.orderStatus,
    required super.paymentStatus,
    required super.shippingStatus,
    required super.itemCount,
    required super.orderTotal,
    required super.createdAt,
  });

  factory OrderSummaryModel.fromJson(Map<String, dynamic> j) =>
      OrderSummaryModel(
        orderId: (j['orderId'] as num).toInt(),
        customOrderNumber: j['customOrderNumber'] as String,
        customerId: (j['customerId'] as num?)?.toInt(),
        customerName: j['customerName'] as String,
        customerEmail: j['customerEmail'] as String?,
        phone: j['phone'] as String?,
        orderStatus: j['orderStatus'] as String,
        paymentStatus: j['paymentStatus'] as String,
        shippingStatus: j['shippingStatus'] as String,
        itemCount: (j['itemCount'] as num).toInt(),
        orderTotal: (j['orderTotal'] as num).toDouble(),
        createdAt: parseDate(j['createdAt']),
      );
}
