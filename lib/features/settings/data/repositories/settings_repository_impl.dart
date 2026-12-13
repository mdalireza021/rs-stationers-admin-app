import '../../../../core/api/guard.dart';
import '../../../../core/result.dart';
import '../../domain/entities/store_settings.dart';
import '../../domain/repositories/settings_repository.dart';
import '../datasources/settings_remote_data_source.dart';

class SettingsRepositoryImpl implements SettingsRepository {
  SettingsRepositoryImpl(this._remote);
  final SettingsRemoteDataSource _remote;

  @override
  Future<Result<StoreSettings>> getSettings() =>
      guard(() => _remote.getSettings());

  @override
  Future<Result<StoreSettings>> saveSettings(StoreSettings settings) =>
      guard(() => _remote.putSettings(settings));
}
