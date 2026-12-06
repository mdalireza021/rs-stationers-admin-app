import '../../../../core/result.dart';
import '../../../../core/api/paged.dart';
import '../entities/customer_summary.dart';
import '../repositories/customers_repository.dart';

class GetCustomersUseCase
    implements UseCase<Paged<CustomerSummary>, ListParams> {
  GetCustomersUseCase(this._repo);
  final CustomersRepository _repo;

  @override
  Future<Result<Paged<CustomerSummary>>> call(ListParams params) =>
      _repo.getCustomers(params);
}
