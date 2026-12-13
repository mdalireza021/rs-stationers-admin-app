import '../../../../core/result.dart';
import '../entities/address_settings.dart';

abstract class AddressSettingsRepository {
  Future<Result<AddressSettings>> load();

  /// Saves all nine settings and returns what the server stored.
  Future<Result<AddressSettings>> save(AddressSettings settings);
}
