import '../../../../core/result.dart';
import '../../../../core/api/paged.dart';
import '../entities/cart_summary.dart';
import '../repositories/current_carts_repository.dart';

class GetCartsUseCase implements UseCase<Paged<CartSummary>, ListParams> {
  GetCartsUseCase(this._repo);
  final CurrentCartsRepository _repo;

  @override
  Future<Result<Paged<CartSummary>>> call(ListParams params) =>
      _repo.getCarts(params);
}
