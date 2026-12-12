import '../../../../core/api/paged.dart';
import '../../../../core/result.dart';
import '../entities/widget_zone.dart';

abstract class WidgetZonesRepository {
  /// Every zone in display order (the API holds at most 50).
  Future<Result<List<WidgetZone>>> list();
  Future<Result<WidgetZone>> get(int id);
  Future<Result<WidgetZone>> create(WidgetZoneDraft draft);

  /// Changes only the fields in [changes].
  Future<Result<WidgetZone>> update(int id, Map<String, dynamic> changes);
  Future<Result<WidgetZone>> setActive(int id, bool isActive);

  /// The products stay; only the zone and its list go.
  Future<Result<void>> delete(int id);

  /// [zoneIds] must list every zone once.
  Future<Result<List<WidgetZone>>> reorder(List<int> zoneIds);

  /// A zone's products in display order (a zone holds at most 100).
  Future<Result<List<ZoneProduct>>> products(int id);

  /// Adds at the end, in the order given.
  Future<Result<ZoneProducts>> addProducts(int id, List<int> productIds);

  /// The zone holds exactly [productIds], in that order.
  Future<Result<ZoneProducts>> replaceProducts(int id, List<int> productIds);
  Future<Result<ZoneProducts>> removeProducts(int id, List<int> productIds);

  /// [productIds] must be exactly what the zone holds, in the new order.
  Future<Result<ZoneProducts>> reorderProducts(int id, List<int> productIds);
  Future<Result<ZoneProducts>> removeProduct(int id, int productId);

  /// [position] counts from 0; past the end puts it last.
  Future<Result<ZoneProducts>> moveProduct(int id, int productId, int position);
  Future<Result<Paged<ProductCandidate>>> candidates(int id, ListParams params);
}
