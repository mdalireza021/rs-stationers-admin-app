import '../../../../core/result.dart';
import '../../../../core/api/paged.dart';
import '../../../addresses/domain/entities/address_input.dart';
import '../../../addresses/domain/entities/address_settings.dart';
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

  /// Replaces the order's shipping and/or billing address (null leaves it).
  /// The server refuses (409) when the order changed since [updatedAt].
  Future<Result<void>> updateAddresses(
    int id, {
    required DateTime updatedAt,
    required AddressSettings settings,
    AddressInput? shipping,
    AddressInput? billing,
    bool recalculateShipping = false,
  });
}
