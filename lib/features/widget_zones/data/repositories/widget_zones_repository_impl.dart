import '../../../../core/api/guard.dart';
import '../../../../core/api/paged.dart';
import '../../../../core/result.dart';
import '../../domain/entities/widget_zone.dart';
import '../../domain/repositories/widget_zones_repository.dart';
import '../datasources/widget_zones_remote_data_source.dart';

class WidgetZonesRepositoryImpl implements WidgetZonesRepository {
  WidgetZonesRepositoryImpl(this._remote);
  final WidgetZonesRemoteDataSource _remote;

  @override
  Future<Result<List<WidgetZone>>> list() => guard(_remote.list);

  @override
  Future<Result<WidgetZone>> get(int id) => guard(() => _remote.get(id));

  @override
  Future<Result<WidgetZone>> create(WidgetZoneDraft draft) =>
      guard(() => _remote.create(draft));

  @override
  Future<Result<WidgetZone>> update(int id, Map<String, dynamic> changes) =>
      guard(() => _remote.update(id, changes));

  @override
  Future<Result<WidgetZone>> setActive(int id, bool isActive) =>
      guard(() => _remote.setActive(id, isActive));

  @override
  Future<Result<void>> delete(int id) => guard(() => _remote.delete(id));

  @override
  Future<Result<List<WidgetZone>>> reorder(List<int> zoneIds) =>
      guard(() => _remote.reorder(zoneIds));

  @override
  Future<Result<List<ZoneProduct>>> products(int id) =>
      guard(() => _remote.products(id));

  @override
  Future<Result<ZoneProducts>> addProducts(int id, List<int> productIds) =>
      guard(() => _remote.addProducts(id, productIds));

  @override
  Future<Result<ZoneProducts>> replaceProducts(int id, List<int> productIds) =>
      guard(() => _remote.replaceProducts(id, productIds));

  @override
  Future<Result<ZoneProducts>> removeProducts(int id, List<int> productIds) =>
      guard(() => _remote.removeProducts(id, productIds));

  @override
  Future<Result<ZoneProducts>> reorderProducts(int id, List<int> productIds) =>
      guard(() => _remote.reorderProducts(id, productIds));

  @override
  Future<Result<ZoneProducts>> removeProduct(int id, int productId) =>
      guard(() => _remote.removeProduct(id, productId));

  @override
  Future<Result<ZoneProducts>> moveProduct(
    int id,
    int productId,
    int position,
  ) => guard(() => _remote.moveProduct(id, productId, position));

  @override
  Future<Result<Paged<ProductCandidate>>> candidates(
    int id,
    ListParams params,
  ) => guard(() => _remote.candidates(id, params));
}
