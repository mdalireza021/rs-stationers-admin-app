class CartSummary {
  const CartSummary({
    required this.ownerType,
    required this.customerId,
    required this.customerEmail,
    required this.customerName,
    required this.deviceIdHint,
    required this.lineCount,
    required this.totalQuantity,
    required this.subTotal,
    required this.updatedAt,
  });

  final String ownerType;
  final int? customerId;
  final String? customerEmail;
  final String? customerName;
  final String? deviceIdHint;
  final int lineCount;
  final int totalQuantity;
  final double subTotal;
  final DateTime? updatedAt;
}
