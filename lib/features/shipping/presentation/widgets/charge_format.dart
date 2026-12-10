import '../../../../core/format.dart';

/// ৳150, or ৳150.50 when there are paisa.
String formatCharge(double charge) =>
    formatTaka(charge, exact: charge != charge.roundToDouble());

String formatDistrictCount(int n) => '$n ${n == 1 ? 'district' : 'districts'}';
