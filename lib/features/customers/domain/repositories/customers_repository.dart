import '../../../../core/result.dart';
import '../../../../core/api/paged.dart';
import '../entities/customer_summary.dart';

abstract class CustomersRepository {
  Future<Result<Paged<CustomerSummary>>> getCustomers(ListParams params);
}
