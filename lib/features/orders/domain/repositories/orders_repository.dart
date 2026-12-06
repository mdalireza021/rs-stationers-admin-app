import '../../../../core/result.dart';
import '../../../../core/api/paged.dart';
import '../entities/order_detail.dart';
import '../entities/order_summary.dart';

abstract class OrdersRepository {
  Future<Result<Paged<OrderSummary>>> getOrders(ListParams params);
  Future<Result<OrderDetail>> getOrder(int id);
  Future<Result<OrderDetail>> runAction(int id, OrderAction action);
  Future<Result<OrderDetail>> addNote(
    int id,
    String note, {
    required bool displayToCustomer,
  });
}
