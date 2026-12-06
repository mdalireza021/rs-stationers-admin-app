import '../../../../core/api/guard.dart';
import '../../../../core/result.dart';
import '../../../../core/api/paged.dart';
import '../../domain/entities/order_detail.dart';
import '../../domain/entities/order_summary.dart';
import '../../domain/repositories/orders_repository.dart';
import '../datasources/orders_remote_data_source.dart';

class OrdersRepositoryImpl implements OrdersRepository {
  OrdersRepositoryImpl(this._remote);
  final OrdersRemoteDataSource _remote;

  @override
  Future<Result<Paged<OrderSummary>>> getOrders(ListParams params) =>
      guard(() => _remote.getOrders(params));

  @override
  Future<Result<OrderDetail>> getOrder(int id) =>
      guard(() => _remote.getOrder(id));

  @override
  Future<Result<OrderDetail>> runAction(int id, OrderAction action) =>
      guard(() => _remote.runAction(id, action));

  @override
  Future<Result<OrderDetail>> addNote(
    int id,
    String note, {
    required bool displayToCustomer,
  }) => guard(() => _remote.addNote(id, note, displayToCustomer));
}
