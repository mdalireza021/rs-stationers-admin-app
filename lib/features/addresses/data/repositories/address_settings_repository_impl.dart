import '../../../../core/api/guard.dart';
import '../../../../core/result.dart';
import '../../domain/entities/address_settings.dart';
import '../../domain/repositories/address_settings_repository.dart';
import '../datasources/address_settings_remote_data_source.dart';

class AddressSettingsRepositoryImpl implements AddressSettingsRepository {
  AddressSettingsRepositoryImpl(this._remote);
  final AddressSettingsRemoteDataSource _remote;

  @override
  Future<Result<AddressSettings>> load() => guard(_remote.get);

  @override
  Future<Result<AddressSettings>> save(AddressSettings settings) =>
      guard(() => _remote.put(settings));
}
