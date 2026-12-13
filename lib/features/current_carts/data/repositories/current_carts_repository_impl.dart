import '../../../../core/api/guard.dart';
import '../../../../core/result.dart';
import '../../../../core/api/paged.dart';
import '../../domain/entities/cart_summary.dart';
import '../../domain/repositories/current_carts_repository.dart';
import '../datasources/current_carts_remote_data_source.dart';

class CurrentCartsRepositoryImpl implements CurrentCartsRepository {
  CurrentCartsRepositoryImpl(this._remote);
  final CurrentCartsRemoteDataSource _remote;

  @override
  Future<Result<Paged<CartSummary>>> getCarts(ListParams params) =>
      guard(() => _remote.getCarts(params));
}
