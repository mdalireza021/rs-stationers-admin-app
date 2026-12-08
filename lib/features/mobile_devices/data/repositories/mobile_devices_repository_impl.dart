import '../../../../core/api/guard.dart';
import '../../../../core/api/paged.dart';
import '../../../../core/result.dart';
import '../../domain/entities/mobile_device.dart';
import '../../domain/repositories/mobile_devices_repository.dart';
import '../datasources/mobile_devices_remote_data_source.dart';

class MobileDevicesRepositoryImpl implements MobileDevicesRepository {
  MobileDevicesRepositoryImpl(this._remote);
  final MobileDevicesRemoteDataSource _remote;

  @override
  Future<Result<Paged<MobileDevice>>> getMobileDevices(ListParams params) =>
      guard(() => _remote.getMobileDevices(params));

  @override
  Future<Result<MobileDevice>> getMobileDevice(int id) =>
      guard(() => _remote.getMobileDevice(id));
}
