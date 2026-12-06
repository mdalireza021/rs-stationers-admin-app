import '../../../../core/api/guard.dart';
import '../../../../core/result.dart';
import '../../domain/entities/shipping_method.dart';
import '../../domain/repositories/shipping_repository.dart';
import '../datasources/shipping_remote_data_source.dart';

class ShippingRepositoryImpl implements ShippingRepository {
  ShippingRepositoryImpl(this._remote);
  final ShippingRemoteDataSource _remote;

  @override
  Future<Result<List<ShippingMethod>>> getMethods() =>
      guard(() => _remote.getMethods());
}
