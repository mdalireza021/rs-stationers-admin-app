import '../../../../core/api/guard.dart';
import '../../../../core/result.dart';
import '../../../../core/api/paged.dart';
import '../../../addresses/data/models/address_input_model.dart';
import '../../../addresses/domain/entities/address_input.dart';
import '../../../addresses/domain/entities/address_settings.dart';
import '../../domain/entities/customer_address.dart';
import '../../domain/entities/customer_detail.dart';
import '../../domain/entities/customer_summary.dart';
import '../../domain/repositories/customers_repository.dart';
import '../datasources/customers_remote_data_source.dart';

class CustomersRepositoryImpl implements CustomersRepository {
  CustomersRepositoryImpl(this._remote);
  final CustomersRemoteDataSource _remote;

  @override
  Future<Result<Paged<CustomerSummary>>> getCustomers(ListParams params) =>
      guard(() => _remote.getCustomers(params));

  @override
  Future<Result<CustomerDetail>> getCustomer(int id) =>
      guard(() => _remote.getCustomer(id));

  @override
  Future<Result<CustomerAddress>> saveAddress(
    int customerId,
    AddressInput address,
    AddressSettings settings, {
    int? addressId,
  }) => guard(() {
    final body = addressInputToJson(address, settings);
    return addressId == null
        ? _remote.addAddress(customerId, body)
        : _remote.updateAddress(customerId, addressId, body);
  });

  @override
  Future<Result<void>> deleteAddress(int customerId, int addressId) =>
      guard(() => _remote.deleteAddress(customerId, addressId));
}
