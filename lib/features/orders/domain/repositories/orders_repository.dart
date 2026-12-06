import '../../../../core/result.dart';
import '../../../../core/api/paged.dart';
import '../entities/order_summary.dart';

abstract class OrdersRepository {
  Future<Result<Paged<OrderSummary>>> getOrders(ListParams params);
}
