import 'package:intl/intl.dart';

/// Dhaka is UTC+06:00 with no daylight saving.
const dhakaOffset = Duration(hours: 6);

DateTime toDhaka(DateTime utc) => utc.toUtc().add(dhakaOffset);

String formatDhakaDateTime(DateTime? utc) =>
    utc == null ? '-' : DateFormat('d MMM y, h:mm a').format(toDhaka(utc));

String formatDhakaDate(DateTime? utc) =>
    utc == null ? '-' : DateFormat('d MMM y').format(toDhaka(utc));

/// The date-only form the API takes in filters: a whole day in Dhaka time.
String apiDate(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

final _taka = NumberFormat.currency(
  locale: 'en_IN',
  symbol: '৳',
  decimalDigits: 0,
);
final _takaExact = NumberFormat.currency(
  locale: 'en_IN',
  symbol: '৳',
  decimalDigits: 2,
);

String formatTaka(num? v, {bool exact = false}) =>
    v == null ? '-' : (exact ? _takaExact : _taka).format(v);

DateTime? parseDate(dynamic v) => v is String ? DateTime.tryParse(v) : null;
