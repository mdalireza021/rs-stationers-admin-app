import '../../../../core/api/guard.dart';
import '../../../../core/api/paged.dart';
import '../../../../core/result.dart';
import '../../domain/entities/stock.dart';
import '../../domain/repositories/inventory_repository.dart';
import '../datasources/inventory_remote_data_source.dart';

class InventoryRepositoryImpl implements InventoryRepository {
  InventoryRepositoryImpl(this._remote);
  final InventoryRemoteDataSource _remote;

  @override
  Future<Result<Paged<Stock>>> list(
    ListParams params, {
    bool lowOnly = false,
  }) => guard(() => _remote.list(params, lowOnly));

  @override
  Future<Result<Stock>> get(int variantId) =>
      guard(() => _remote.get(variantId));

  @override
  Future<Result<void>> adjust(String requestId, List<Adjustment> items) =>
      guard(() => _remote.adjust(requestId, items));

  @override
  Future<Result<Stock>> saveSettings(int variantId, StockSettings settings) =>
      guard(() => _remote.saveSettings(variantId, settings));

  @override
  Future<Result<Paged<StockMovement>>> movements(
    int variantId,
    ListParams params,
  ) => guard(() => _remote.movements(variantId, params));

  @override
  Future<Result<Paged<Reservation>>> reservations(ListParams params) =>
      guard(() => _remote.reservations(params));

  @override
  Future<Result<Reservation>> reservation(int id) =>
      guard(() => _remote.reservation(id));

  @override
  Future<Result<Reservation>> release(int id) =>
      guard(() => _remote.release(id));
}
