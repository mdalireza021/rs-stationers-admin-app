import '../../../../core/result.dart';
import '../../../addresses/domain/entities/address_input.dart';
import '../../../addresses/domain/entities/address_settings.dart';
import '../entities/customer_address.dart';
import '../entities/customer_detail.dart';
import '../repositories/customers_repository.dart';

class GetCustomerUseCase implements UseCase<CustomerDetail, int> {
  GetCustomerUseCase(this._repo);
  final CustomersRepository _repo;

  @override
  Future<Result<CustomerDetail>> call(int id) => _repo.getCustomer(id);
}

class SaveCustomerAddressParams {
  const SaveCustomerAddressParams(
    this.customerId,
    this.address,
    this.settings, {
    this.addressId,
  });
  final int customerId;

  /// Null adds a new address.
  final int? addressId;
  final AddressInput address;
  final AddressSettings settings;
}

class SaveCustomerAddressUseCase
    implements UseCase<CustomerAddress, SaveCustomerAddressParams> {
  SaveCustomerAddressUseCase(this._repo);
  final CustomersRepository _repo;

  @override
  Future<Result<CustomerAddress>> call(SaveCustomerAddressParams p) => _repo
      .saveAddress(p.customerId, p.address, p.settings, addressId: p.addressId);
}

class DeleteCustomerAddressParams {
  const DeleteCustomerAddressParams(this.customerId, this.addressId);
  final int customerId;
  final int addressId;
}

class DeleteCustomerAddressUseCase
    implements UseCase<void, DeleteCustomerAddressParams> {
  DeleteCustomerAddressUseCase(this._repo);
  final CustomersRepository _repo;

  @override
  Future<Result<void>> call(DeleteCustomerAddressParams p) =>
      _repo.deleteAddress(p.customerId, p.addressId);
}
