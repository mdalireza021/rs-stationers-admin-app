import '../../../../core/result.dart';
import '../../../addresses/domain/entities/address_input.dart';
import '../../../addresses/domain/entities/address_settings.dart';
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

class UpdateOrderAddressesParams {
  const UpdateOrderAddressesParams(
    this.orderId, {
    required this.updatedAt,
    required this.settings,
    this.shipping,
    this.billing,
    this.recalculateShipping = false,
  });
  final int orderId;
  final DateTime updatedAt;
  final AddressSettings settings;
  final AddressInput? shipping;
  final AddressInput? billing;
  final bool recalculateShipping;
}

class UpdateOrderAddressesUseCase
    implements UseCase<void, UpdateOrderAddressesParams> {
  UpdateOrderAddressesUseCase(this._repo);
  final OrdersRepository _repo;

  @override
  Future<Result<void>> call(UpdateOrderAddressesParams p) =>
      _repo.updateAddresses(
        p.orderId,
        updatedAt: p.updatedAt,
        settings: p.settings,
        shipping: p.shipping,
        billing: p.billing,
        recalculateShipping: p.recalculateShipping,
      );
}
