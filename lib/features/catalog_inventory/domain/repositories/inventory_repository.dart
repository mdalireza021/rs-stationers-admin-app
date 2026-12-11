import '../../../../core/api/paged.dart';
import '../../../../core/result.dart';
import '../entities/stock.dart';

abstract class InventoryRepository {
  /// [lowOnly] lists what needs restocking.
  Future<Result<Paged<Stock>>> list(ListParams params, {bool lowOnly = false});
  Future<Result<Stock>> get(int variantId);

  /// All saved or none. The same [requestId] adds nothing twice.
  Future<Result<void>> adjust(String requestId, List<Adjustment> items);
  Future<Result<Stock>> saveSettings(int variantId, StockSettings settings);

  /// Newest first.
  Future<Result<Paged<StockMovement>>> movements(
    int variantId,
    ListParams params,
  );

  Future<Result<Paged<Reservation>>> reservations(ListParams params);
  Future<Result<Reservation>> reservation(int id);
  Future<Result<Reservation>> release(int id);
}
