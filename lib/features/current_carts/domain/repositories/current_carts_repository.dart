import '../../../../core/result.dart';
import '../../../../core/api/paged.dart';
import '../entities/cart_summary.dart';

abstract class CurrentCartsRepository {
  Future<Result<Paged<CartSummary>>> getCarts(ListParams params);
}
