import '../../../../core/api/paged.dart';
import '../../../../core/result.dart';
import '../entities/mobile_device.dart';
import '../repositories/mobile_devices_repository.dart';

class GetMobileDevicesUseCase
    implements UseCase<Paged<MobileDevice>, ListParams> {
  GetMobileDevicesUseCase(this._repo);
  final MobileDevicesRepository _repo;

  @override
  Future<Result<Paged<MobileDevice>>> call(ListParams params) =>
      _repo.getMobileDevices(params);
}

class GetMobileDeviceUseCase implements UseCase<MobileDevice, int> {
  GetMobileDeviceUseCase(this._repo);
  final MobileDevicesRepository _repo;

  @override
  Future<Result<MobileDevice>> call(int id) => _repo.getMobileDevice(id);
}
