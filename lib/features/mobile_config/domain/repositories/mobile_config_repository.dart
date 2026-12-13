import '../../../../core/result.dart';
import '../entities/mobile_config.dart';

abstract class MobileConfigRepository {
  Future<Result<MobileConfig>> load();

  /// Saves the app settings, then the store switches if there are any.
  Future<Result<void>> save(MobileConfig config);
}
