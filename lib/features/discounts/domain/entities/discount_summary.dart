class DiscountSummary {
  const DiscountSummary({
    required this.discountId,
    required this.name,
    required this.discountType,
    required this.usePercentage,
    required this.discountPercentage,
    required this.discountAmount,
    required this.couponCode,
    required this.timesUsed,
    required this.active,
    required this.endDate,
  });

  final int discountId;
  final String name;
  final String discountType;
  final bool usePercentage;
  final double discountPercentage;
  final double discountAmount;
  final String? couponCode;
  final int timesUsed;
  final bool active;
  final DateTime? endDate;
}
