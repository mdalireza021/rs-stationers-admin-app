import '../../../orders/data/models/order_summary_model.dart';
import '../../domain/entities/dashboard.dart';

class DashboardModel extends Dashboard {
  const DashboardModel({
    required super.today,
    required super.pendingOrders,
    required super.unpaidOrders,
    required super.notYetShippedOrders,
    required super.newCustomersToday,
    required super.lowStockProducts,
    required super.lowStockThreshold,
    required super.latestOrders,
  });

  factory DashboardModel.fromJson(Map<String, dynamic> j) {
    int n(String k) => (j[k] as num?)?.toInt() ?? 0;
    final today = (j['today'] as Map?) ?? const {};
    return DashboardModel(
      today: DayTotals(
        orderCount: (today['orderCount'] as num?)?.toInt() ?? 0,
        orderTotal: (today['orderTotal'] as num?)?.toDouble() ?? 0,
      ),
      pendingOrders: n('pendingOrders'),
      unpaidOrders: n('unpaidOrders'),
      notYetShippedOrders: n('notYetShippedOrders'),
      newCustomersToday: n('newCustomersToday'),
      lowStockProducts: n('lowStockProducts'),
      lowStockThreshold: n('lowStockThreshold'),
      latestOrders: (j['latestOrders'] as List? ?? const [])
          .map((e) => OrderSummaryModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
