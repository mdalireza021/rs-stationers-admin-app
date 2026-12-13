import '../../../../core/result.dart';
import '../entities/store_settings.dart';

abstract class SettingsRepository {
  Future<Result<StoreSettings>> getSettings();

  /// Sends every field: the server replaces the whole group.
  Future<Result<StoreSettings>> saveSettings(StoreSettings settings);
}
