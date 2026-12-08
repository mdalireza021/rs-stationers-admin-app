/// Reusable form validators. Each returns null when the value is fine.
typedef FieldValidator = String? Function(String? value);

abstract final class Validators {
  static String? required(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Required' : null;

  /// Empty is allowed; otherwise a whole number, optionally within bounds.
  static FieldValidator wholeNumber({int? min, int? max, String? message}) =>
      (v) {
        final t = (v ?? '').trim();
        if (t.isEmpty) return null;
        final n = int.tryParse(t);
        if (n == null) return message ?? 'Whole number';
        if (min != null && n < min) return message ?? 'Not below $min';
        if (max != null && n > max) return message ?? 'Not above $max';
        return null;
      };

  /// Empty is allowed; otherwise a decimal, optionally within [min] and
  /// [max] and with at most [maxDecimals] digits after the point.
  static FieldValidator decimal({
    double? min,
    double? max,
    int? maxDecimals,
    String? message,
  }) => (v) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return null;
    final n = double.tryParse(t);
    if (n == null) return message ?? 'Enter a number';
    if (min != null && n < min) return message ?? 'Not below ${_fmt(min)}';
    if (max != null && n > max) return message ?? 'Not above ${_fmt(max)}';
    if (maxDecimals != null) {
      final dot = t.indexOf('.');
      if (dot >= 0 && t.length - dot - 1 > maxDecimals) {
        return message ??
            (maxDecimals == 0
                ? 'Whole number'
                : 'At most $maxDecimals decimal places');
      }
    }
    return null;
  };

  /// Empty is allowed; otherwise an http(s) address (https only when [httpsOnly]).
  static FieldValidator url({bool httpsOnly = false, String? message}) => (v) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return null;
    final u = Uri.tryParse(t);
    final ok =
        u != null &&
        u.host.isNotEmpty &&
        (u.scheme == 'https' || (!httpsOnly && u.scheme == 'http'));
    return ok
        ? null
        : message ??
              (httpsOnly ? 'Use an https:// address' : 'Use a web address');
  };

  static FieldValidator email({String? message}) => (v) {
    final t = (v ?? '').trim();
    if (t.isEmpty) return null;
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(t)
        ? null
        : message ?? 'Enter a valid email';
  };

  /// Empty is allowed; otherwise 7 to 15 digits, optionally starting with +.
  /// Spaces, `-`, `(`, `)` and `.` are ignored, as the server drops them.
  static FieldValidator phone({String? message}) => (v) {
    final t = (v ?? '').trim().replaceAll(RegExp(r'[\s\-().]'), '');
    if (t.isEmpty) return null;
    return RegExp(r'^\+?\d{7,15}$').hasMatch(t)
        ? null
        : message ?? '7 to 15 digits, optionally starting with +';
  };

  /// Runs [validators] in order and returns the first error.
  static FieldValidator compose(List<FieldValidator> validators) => (v) {
    for (final f in validators) {
      final e = f(v);
      if (e != null) return e;
    }
    return null;
  };

  static String _fmt(double n) =>
      n == n.roundToDouble() ? n.toInt().toString() : n.toString();
}
