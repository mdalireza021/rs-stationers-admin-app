import '../../../../core/result.dart';
import '../../../../core/api/paged.dart';
import '../entities/discount_summary.dart';

abstract class DiscountsRepository {
  Future<Result<Paged<DiscountSummary>>> getDiscounts(ListParams params);
}
