import '../../../../core/api/guard.dart';
import '../../../../core/result.dart';
import '../../../../core/api/paged.dart';
import '../../domain/entities/discount_summary.dart';
import '../../domain/repositories/discounts_repository.dart';
import '../datasources/discounts_remote_data_source.dart';

class DiscountsRepositoryImpl implements DiscountsRepository {
  DiscountsRepositoryImpl(this._remote);
  final DiscountsRemoteDataSource _remote;

  @override
  Future<Result<Paged<DiscountSummary>>> getDiscounts(ListParams params) =>
      guard(() => _remote.getDiscounts(params));
}
