import '../../../../core/result.dart';
import '../entities/order_detail.dart';
import '../repositories/orders_repository.dart';

class GetOrderUseCase implements UseCase<OrderDetail, int> {
  GetOrderUseCase(this._repo);
  final OrdersRepository _repo;

  @override
  Future<Result<OrderDetail>> call(int id) => _repo.getOrder(id);
}

class RunOrderActionParams {
  const RunOrderActionParams(this.orderId, this.action);
  final int orderId;
  final OrderAction action;
}

class RunOrderActionUseCase
    implements UseCase<OrderDetail, RunOrderActionParams> {
  RunOrderActionUseCase(this._repo);
  final OrdersRepository _repo;

  @override
  Future<Result<OrderDetail>> call(RunOrderActionParams p) =>
      _repo.runAction(p.orderId, p.action);
}

class AddOrderNoteParams {
  const AddOrderNoteParams(
    this.orderId,
    this.note, {
    this.displayToCustomer = false,
  });
  final int orderId;
  final String note;
  final bool displayToCustomer;
}

class AddOrderNoteUseCase implements UseCase<OrderDetail, AddOrderNoteParams> {
  AddOrderNoteUseCase(this._repo);
  final OrdersRepository _repo;

  @override
  Future<Result<OrderDetail>> call(AddOrderNoteParams p) =>
      _repo.addNote(p.orderId, p.note, displayToCustomer: p.displayToCustomer);
}
