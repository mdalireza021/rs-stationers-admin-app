import '../../../../core/ui/widgets.dart';

/// Where an order is in its life, as the admin sees it. Worked out from
/// `orderStatus` and `shippingStatus` together (see docs/admin-order-status-api.md).
enum OrderStep {
  placed('Order Placed'),
  confirmed('Confirmed'),
  processing('Processing'),
  delivering('Delivering'),
  delivered('Delivered'),
  cancelled('Cancelled');

  const OrderStep(this.label);
  final String label;

  /// The steps of an order that goes through, in order (Cancelled is off to the side).
  static const flow = [placed, confirmed, processing, delivering, delivered];

  BadgeTone get tone => switch (this) {
    placed => BadgeTone.warning,
    confirmed || processing || delivering => BadgeTone.info,
    delivered => BadgeTone.success,
    cancelled => BadgeTone.danger,
  };
}

OrderStep orderStepOf(String orderStatus, String shippingStatus) {
  if (orderStatus == 'Cancelled') return OrderStep.cancelled;
  if (orderStatus == 'Complete' || shippingStatus == 'Delivered') {
    return OrderStep.delivered;
  }
  if (shippingStatus == 'Shipped') return OrderStep.delivering;
  return switch (orderStatus) {
    'Processing' => OrderStep.processing,
    'Confirmed' => OrderStep.confirmed,
    _ => OrderStep.placed,
  };
}
