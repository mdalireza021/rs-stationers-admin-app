import '../../../../core/result.dart';
import '../entities/store_settings.dart';

abstract class SettingsRepository {
  Future<Result<StoreSettings>> getSettings();
}
