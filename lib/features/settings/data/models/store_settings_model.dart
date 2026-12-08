import '../../domain/entities/store_settings.dart';

class StoreSettingsModel extends StoreSettings {
  const StoreSettingsModel({
    required super.orderMinimumSubtotal,
    required super.freeShippingOverAmount,
    required super.anonymousCheckoutAllowed,
    required super.codAdditionalFee,
  });

  factory StoreSettingsModel.fromJson(
    Map<String, dynamic> j,
  ) => StoreSettingsModel(
    orderMinimumSubtotal: (j['orderMinimumSubtotal'] as num).toDouble(),
    freeShippingOverAmount: (j['freeShippingOverAmount'] as num?)?.toDouble(),
    anonymousCheckoutAllowed: j['anonymousCheckoutAllowed'] as bool? ?? false,
    codAdditionalFee: (j['codAdditionalFee'] as num).toDouble(),
  );
}
