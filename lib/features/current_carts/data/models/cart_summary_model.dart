import '../../../../core/format.dart';
import '../../domain/entities/cart_summary.dart';

class CartSummaryModel extends CartSummary {
  const CartSummaryModel({
    required super.ownerType,
    required super.customerId,
    required super.customerEmail,
    required super.customerName,
    required super.deviceIdHint,
    required super.lineCount,
    required super.totalQuantity,
    required super.subTotal,
    required super.updatedAt,
  });

  factory CartSummaryModel.fromJson(Map<String, dynamic> j) => CartSummaryModel(
    ownerType: j['ownerType'] as String,
    customerId: (j['customerId'] as num?)?.toInt(),
    customerEmail: j['customerEmail'] as String?,
    customerName: j['customerName'] as String?,
    deviceIdHint: j['deviceIdHint'] as String?,
    lineCount: (j['lineCount'] as num).toInt(),
    totalQuantity: (j['totalQuantity'] as num).toInt(),
    subTotal: (j['subTotal'] as num).toDouble(),
    updatedAt: parseDate(j['updatedAt']),
  );
}
