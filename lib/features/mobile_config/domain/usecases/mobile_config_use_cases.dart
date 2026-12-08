import '../../../../core/result.dart';
import '../entities/mobile_config.dart';
import '../repositories/mobile_config_repository.dart';

class LoadMobileConfigUseCase implements UseCase<MobileConfig, NoParams> {
  LoadMobileConfigUseCase(this._repo);
  final MobileConfigRepository _repo;

  @override
  Future<Result<MobileConfig>> call(NoParams params) => _repo.load();
}

class SaveMobileConfigUseCase implements UseCase<void, MobileConfig> {
  SaveMobileConfigUseCase(this._repo);
  final MobileConfigRepository _repo;

  @override
  Future<Result<void>> call(MobileConfig params) => _repo.save(params);
}
