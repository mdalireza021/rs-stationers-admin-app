import '../../../../core/result.dart';
import '../entities/store_settings.dart';
import '../repositories/settings_repository.dart';

class GetStoreSettingsUseCase implements UseCase<StoreSettings, NoParams> {
  GetStoreSettingsUseCase(this._repo);
  final SettingsRepository _repo;

  @override
  Future<Result<StoreSettings>> call(NoParams params) => _repo.getSettings();
}
