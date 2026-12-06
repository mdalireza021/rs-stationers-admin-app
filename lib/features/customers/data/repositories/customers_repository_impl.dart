import '../../../../core/api/guard.dart';
import '../../../../core/result.dart';
import '../../../../core/api/paged.dart';
import '../../domain/entities/customer_summary.dart';
import '../../domain/repositories/customers_repository.dart';
import '../datasources/customers_remote_data_source.dart';

class CustomersRepositoryImpl implements CustomersRepository {
  CustomersRepositoryImpl(this._remote);
  final CustomersRemoteDataSource _remote;

  @override
  Future<Result<Paged<CustomerSummary>>> getCustomers(ListParams params) =>
      guard(() => _remote.getCustomers(params));
}
