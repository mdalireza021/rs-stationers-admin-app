class StoreSettings {
  const StoreSettings({
    required this.orderMinimumSubtotal,
    required this.freeShippingOverAmount,
    required this.anonymousCheckoutAllowed,
    required this.codAdditionalFee,
  });

  final double orderMinimumSubtotal;
  final double? freeShippingOverAmount;
  final bool anonymousCheckoutAllowed;
  final double codAdditionalFee;
}
