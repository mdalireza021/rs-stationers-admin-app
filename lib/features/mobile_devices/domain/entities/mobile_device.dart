/// A phone registered by the storefront app. Read only.
class MobileDevice {
  const MobileDevice({
    required this.mobileDeviceId,
    required this.customerType,
    required this.customerId,
    required this.customerEmail,
    required this.deviceType,
    required this.deviceTypeName,
    required this.deviceId,
    required this.subscriptionId,
    required this.createdOn,
    required this.updatedOn,
  });

  final int mobileDeviceId;

  /// `Guest` or `Registered`.
  final String customerType;
  final int? customerId;

  /// `"Guest"` for guests; null if a customer has no email.
  final String? customerEmail;

  /// 5 Android, 10 iOS, 20 Others.
  final int deviceType;
  final String deviceTypeName;
  final String deviceId;

  /// The FCM token.
  final String subscriptionId;
  final DateTime? createdOn;
  final DateTime? updatedOn;

  bool get isGuest => customerType == 'Guest';
}
