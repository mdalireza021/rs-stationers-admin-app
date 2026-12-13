import '../../../../core/result.dart';
import '../../../../core/api/paged.dart';
import '../entities/discount_summary.dart';
import '../repositories/discounts_repository.dart';

class GetDiscountsUseCase
    implements UseCase<Paged<DiscountSummary>, ListParams> {
  GetDiscountsUseCase(this._repo);
  final DiscountsRepository _repo;

  @override
  Future<Result<Paged<DiscountSummary>>> call(ListParams params) =>
      _repo.getDiscounts(params);
}
