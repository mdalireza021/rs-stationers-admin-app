import '../../../../core/format.dart';
import '../../domain/entities/discount_summary.dart';

class DiscountSummaryModel extends DiscountSummary {
  const DiscountSummaryModel({
    required super.discountId,
    required super.name,
    required super.discountType,
    required super.usePercentage,
    required super.discountPercentage,
    required super.discountAmount,
    required super.couponCode,
    required super.timesUsed,
    required super.active,
    required super.endDate,
  });

  factory DiscountSummaryModel.fromJson(Map<String, dynamic> j) =>
      DiscountSummaryModel(
        discountId: (j['discountId'] as num).toInt(),
        name: j['name'] as String,
        discountType: j['discountType'] as String,
        usePercentage: j['usePercentage'] as bool? ?? false,
        discountPercentage: (j['discountPercentage'] as num).toDouble(),
        discountAmount: (j['discountAmount'] as num).toDouble(),
        couponCode: j['couponCode'] as String?,
        timesUsed: (j['timesUsed'] as num).toInt(),
        active: j['active'] as bool? ?? false,
        endDate: parseDate(j['endDate']),
      );
}
