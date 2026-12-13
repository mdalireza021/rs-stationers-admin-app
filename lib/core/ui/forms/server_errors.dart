import '../../error/failures.dart';

/// Splits a 400's `errors` list into messages per form field.
///
/// The API words each error after the field it is about ("name should not be
/// empty", "logoUrl must be an https URL"), so a message belongs to the first
/// of [fields] it starts with. Matching ignores case. Messages that match no
/// field stay in the banner only.
Map<String, String> fieldErrorsFrom(Failure failure, Iterable<String> fields) {
  if (failure is! ValidationFailure) return const {};
  // Longest names first so "seName" is not taken by "name"-like prefixes.
  final keys = fields.toList()..sort((a, b) => b.length.compareTo(a.length));
  final out = <String, String>{};
  for (final d in [failure.message, ...failure.details]) {
    final lower = d.toLowerCase().trimLeft();
    for (final k in keys) {
      final key = k.toLowerCase();
      if (lower.startsWith(key) &&
          (lower.length == key.length || !_isWordChar(lower[key.length]))) {
        out.putIfAbsent(k, () => _sentence(d.trim()));
        break;
      }
    }
  }
  return out;
}

bool _isWordChar(String c) => RegExp(r'[a-z0-9_]').hasMatch(c);

String _sentence(String s) =>
    s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';
