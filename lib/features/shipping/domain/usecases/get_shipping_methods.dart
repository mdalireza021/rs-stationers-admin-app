import '../../../../core/result.dart';
import '../entities/shipping_method.dart';
import '../repositories/shipping_repository.dart';

class GetShippingMethodsUseCase
    implements UseCase<List<ShippingMethod>, NoParams> {
  GetShippingMethodsUseCase(this._repo);
  final ShippingRepository _repo;

  @override
  Future<Result<List<ShippingMethod>>> call(NoParams params) =>
      _repo.getMethods();
}
