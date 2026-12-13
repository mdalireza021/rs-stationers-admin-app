import '../../../orders/domain/entities/order_summary.dart';

class DayTotals {
  const DayTotals({required this.orderCount, required this.orderTotal});
  final int orderCount;
  final double orderTotal;
}

class Dashboard {
  const Dashboard({
    required this.today,
    required this.pendingOrders,
    required this.unpaidOrders,
    required this.notYetShippedOrders,
    required this.newCustomersToday,
    required this.lowStockProducts,
    required this.lowStockThreshold,
    required this.latestOrders,
  });

  final DayTotals today;
  final int pendingOrders;
  final int unpaidOrders;
  final int notYetShippedOrders;
  final int newCustomersToday;
  final int lowStockProducts;
  final int lowStockThreshold;
  final List<OrderSummary> latestOrders;
}
