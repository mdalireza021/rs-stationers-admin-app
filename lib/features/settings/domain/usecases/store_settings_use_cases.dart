import '../../../../core/result.dart';
import '../entities/store_settings.dart';
import '../repositories/settings_repository.dart';

class GetStoreSettingsUseCase implements UseCase<StoreSettings, NoParams> {
  GetStoreSettingsUseCase(this._repo);
  final SettingsRepository _repo;

  @override
  Future<Result<StoreSettings>> call(NoParams params) => _repo.getSettings();
}

/// Replaces the whole group and returns what the server saved.
class SaveStoreSettingsUseCase
    implements UseCase<StoreSettings, StoreSettings> {
  SaveStoreSettingsUseCase(this._repo);
  final SettingsRepository _repo;

  @override
  Future<Result<StoreSettings>> call(StoreSettings params) =>
      _repo.saveSettings(params);
}
