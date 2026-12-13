import '../../../../core/api/guard.dart';
import '../../../../core/result.dart';
import '../../domain/entities/mobile_config.dart';
import '../../domain/repositories/mobile_config_repository.dart';
import '../datasources/mobile_config_remote_data_source.dart';

class MobileConfigRepositoryImpl implements MobileConfigRepository {
  MobileConfigRepositoryImpl(this._remote);
  final MobileConfigRemoteDataSource _remote;

  @override
  Future<Result<MobileConfig>> load() => guard(() async {
    final app = await _remote.getAppLanding();
    return MobileConfig(app, await _remote.getStoreSwitches());
  });

  @override
  Future<Result<void>> save(MobileConfig config) => guard(() async {
    await _remote.putAppLanding(config.app);
    final store = config.store;
    if (store != null) await _remote.putStoreSwitches(store);
  });
}
