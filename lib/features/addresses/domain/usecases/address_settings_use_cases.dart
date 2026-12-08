import '../../../../core/result.dart';
import '../entities/address_settings.dart';
import '../repositories/address_settings_repository.dart';

class LoadAddressSettingsUseCase implements UseCase<AddressSettings, NoParams> {
  LoadAddressSettingsUseCase(this._repo);
  final AddressSettingsRepository _repo;

  @override
  Future<Result<AddressSettings>> call(NoParams params) => _repo.load();
}

class SaveAddressSettingsUseCase
    implements UseCase<AddressSettings, AddressSettings> {
  SaveAddressSettingsUseCase(this._repo);
  final AddressSettingsRepository _repo;

  @override
  Future<Result<AddressSettings>> call(AddressSettings params) =>
      _repo.save(params);
}
