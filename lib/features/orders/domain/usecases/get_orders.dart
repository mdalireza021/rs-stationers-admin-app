import '../../../../core/result.dart';
import '../../../../core/api/paged.dart';
import '../entities/order_summary.dart';
import '../repositories/orders_repository.dart';

class GetOrdersUseCase implements UseCase<Paged<OrderSummary>, ListParams> {
  GetOrdersUseCase(this._repo);
  final OrdersRepository _repo;

  @override
  Future<Result<Paged<OrderSummary>>> call(ListParams params) =>
      _repo.getOrders(params);
}
