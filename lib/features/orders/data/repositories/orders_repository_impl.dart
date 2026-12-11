import '../../../../core/api/guard.dart';
import '../../../../core/result.dart';
import '../../../../core/api/paged.dart';
import '../../../../core/files/domain/exported_file.dart';
import '../../../../core/files/domain/transfer_control.dart';
import '../../../addresses/data/models/address_input_model.dart';
import '../../../addresses/domain/entities/address_input.dart';
import '../../../addresses/domain/entities/address_settings.dart';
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

  @override
  Future<Result<void>> updateAddresses(
    int id, {
    required DateTime updatedAt,
    required AddressSettings settings,
    AddressInput? shipping,
    AddressInput? billing,
    bool recalculateShipping = false,
  }) => guard(
    () => _remote.updateAddresses(id, {
      'updatedAt': updatedAt.toUtc().toIso8601String(),
      if (shipping != null)
        'shippingAddress': addressInputToJson(
          shipping,
          settings,
          withDefault: false,
        ),
      if (billing != null)
        'billingAddress': addressInputToJson(
          billing,
          settings,
          withDefault: false,
        ),
      if (recalculateShipping) 'recalculateShipping': true,
    }),
  );

  @override
  Future<Result<void>> updateItems(int id, OrderItemsEdit edit) =>
      guard(() => _remote.updateItems(id, edit));

  @override
  Future<Result<ExportedFile>> downloadInvoice(
    int id,
    String orderNumber, {
    ProgressListener? onProgress,
  }) => guard(
    () => _remote.downloadInvoice(id, orderNumber, onProgress: onProgress),
  );
}
