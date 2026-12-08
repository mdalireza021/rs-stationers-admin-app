import '../../../../core/format.dart';
import '../../domain/entities/shipping_rate.dart';

/// ৳150, or ৳150.50 when there are paisa.
String formatCharge(double rate) =>
    formatTaka(rate, exact: rate != rate.roundToDouble());

/// "৳80 (district)", "৳150 (default)", "Not delivered".
String describeCharge(EffectiveCharge c) => switch (c.source) {
  ChargeSource.area => formatCharge(c.rate!),
  ChargeSource.district => formatCharge(c.rate!),
  ChargeSource.defaultRate => '${formatCharge(c.rate!)} (default)',
  ChargeSource.none => 'Not delivered',
};
