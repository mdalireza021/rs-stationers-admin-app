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

/// Every field, `freeShippingOverAmount` included when null (that turns free
/// delivery off): the server replaces the whole group.
Map<String, dynamic> storeSettingsToJson(StoreSettings s) => {
  'orderMinimumSubtotal': s.orderMinimumSubtotal,
  'freeShippingOverAmount': s.freeShippingOverAmount,
  'anonymousCheckoutAllowed': s.anonymousCheckoutAllowed,
  'codAdditionalFee': s.codAdditionalFee,
};
