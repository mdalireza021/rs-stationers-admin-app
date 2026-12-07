import '../../../../core/format.dart';
import '../../domain/entities/mobile_device.dart';

class MobileDeviceModel extends MobileDevice {
  const MobileDeviceModel({
    required super.mobileDeviceId,
    required super.customerType,
    required super.customerId,
    required super.customerEmail,
    required super.deviceType,
    required super.deviceTypeName,
    required super.deviceId,
    required super.subscriptionId,
    required super.createdOn,
    required super.updatedOn,
  });

  factory MobileDeviceModel.fromJson(Map<String, dynamic> j) =>
      MobileDeviceModel(
        mobileDeviceId: (j['mobileDeviceId'] as num).toInt(),
        customerType: j['customerType'] as String,
        customerId: (j['customerId'] as num?)?.toInt(),
        customerEmail: j['customerEmail'] as String?,
        deviceType: (j['deviceType'] as num).toInt(),
        deviceTypeName: j['deviceTypeName'] as String? ?? 'Others',
        deviceId: j['deviceId'] as String? ?? '',
        subscriptionId: j['subscriptionId'] as String? ?? '',
        createdOn: parseDate(j['createdOn']),
        updatedOn: parseDate(j['updatedOn']),
      );
}
