import '../../../../core/result.dart';
import '../../../../core/api/paged.dart';
import '../../../addresses/domain/entities/address_input.dart';
import '../../../addresses/domain/entities/address_settings.dart';
import '../entities/customer_address.dart';
import '../entities/customer_detail.dart';
import '../entities/customer_summary.dart';

abstract class CustomersRepository {
  Future<Result<Paged<CustomerSummary>>> getCustomers(ListParams params);

  Future<Result<CustomerDetail>> getCustomer(int id);

  /// Adds an address ([addressId] null) or replaces one. [settings] decide
  /// which fields are sent.
  Future<Result<CustomerAddress>> saveAddress(
    int customerId,
    AddressInput address,
    AddressSettings settings, {
    int? addressId,
  });

  Future<Result<void>> deleteAddress(int customerId, int addressId);
}
