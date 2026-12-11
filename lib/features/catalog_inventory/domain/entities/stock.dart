enum StockStatus {
  inStock('IN_STOCK', 'In stock'),
  lowStock('LOW_STOCK', 'Low stock'),
  backorder('BACKORDER', 'Backorder'),
  outOfStock('OUT_OF_STOCK', 'Out of stock');

  const StockStatus(this.code, this.label);
  final String code, label;

  static StockStatus fromCode(String? code) =>
      values.firstWhere((s) => s.code == code, orElse: () => outOfStock);
}

class Stock {
  const Stock({
    required this.variantId,
    required this.sku,
    required this.productId,
    required this.productName,
    required this.onHand,
    required this.reserved,
    required this.safety,
    required this.available,
    this.lowStockThreshold,
    required this.allowBackorder,
    this.backorderLimit,
    required this.status,
  });

  final int variantId, productId;
  final String sku, productName;
  final int onHand, reserved, safety, available;
  final int? lowStockThreshold, backorderLimit;
  final bool allowBackorder;
  final StockStatus status;
}

enum AdjustmentType {
  receipt('RECEIPT', 'New stock arrived'),
  returned('RETURN', 'Goods came back'),
  adjustment('ADJUSTMENT', 'Correction (+ or −)'),
  count('COUNT', 'Counted on the shelf');

  const AdjustmentType(this.code, this.label);
  final String code, label;

  /// Why [quantity] cannot be sent with this type, or null.
  String? check(int quantity) => switch (this) {
    receipt || returned => quantity > 0 ? null : 'Must be above zero',
    adjustment => quantity != 0 ? null : 'Must not be zero',
    count => quantity >= 0 ? null : 'Cannot be below zero',
  };
}

class Adjustment {
  const Adjustment({
    required this.variantId,
    required this.type,
    required this.quantity,
    this.note,
  });
  final int variantId, quantity;
  final AdjustmentType type;
  final String? note;
}

class StockSettings {
  const StockSettings({
    this.safetyStock,
    this.lowStockThreshold,
    this.allowBackorder = false,
    this.backorderLimit,
  });
  final int? safetyStock, lowStockThreshold, backorderLimit;
  final bool allowBackorder;
}

class StockMovement {
  const StockMovement({
    required this.type,
    required this.onHandDelta,
    required this.reservedDelta,
    required this.safetyDelta,
    required this.onHandAfter,
    required this.reservedAfter,
    this.orderId,
    this.note,
    this.createdAt,
  });
  final String type;
  final int onHandDelta, reservedDelta, safetyDelta;
  final int onHandAfter, reservedAfter;
  final int? orderId;
  final String? note;
  final DateTime? createdAt;
}

class Reservation {
  const Reservation({
    required this.id,
    this.reference,
    required this.status,
    this.expiresAt,
    this.orderId,
    this.createdAt,
    required this.items,
  });
  final int id;
  final String? reference;
  final String status;
  final DateTime? expiresAt, createdAt;
  final int? orderId;
  final List<({int variantId, String sku, int quantity})> items;

  /// One held for an order is released by cancelling or editing the order.
  bool get releasable =>
      orderId == null && (status == 'PENDING' || status == 'CONFIRMED');
}
