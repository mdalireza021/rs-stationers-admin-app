import '../../../../core/api/paged.dart';
import '../../../../core/result.dart';
import '../entities/mobile_device.dart';

abstract class MobileDevicesRepository {
  Future<Result<Paged<MobileDevice>>> getMobileDevices(ListParams params);
  Future<Result<MobileDevice>> getMobileDevice(int id);
}
