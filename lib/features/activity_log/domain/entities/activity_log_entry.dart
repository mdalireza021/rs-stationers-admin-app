class ActivityLogEntry {
  const ActivityLogEntry({
    required this.activityLogId,
    required this.customerId,
    required this.permission,
    required this.summary,
    required this.method,
    required this.route,
    required this.ipAddress,
    required this.createdAt,
    this.params = const {},
    this.query = const {},
  });

  final int activityLogId;
  final int customerId;
  final String permission;
  final String? summary;
  final String method;
  final String route;
  final String? ipAddress;
  final DateTime? createdAt;

  /// Route parameters, e.g. `orderId: "7"`.
  final Map<String, String> params;

  /// Filled only for logged reads such as CSV exports.
  final Map<String, dynamic> query;

  /// What a row shows: the summary, else `method route`.
  String get title => summary ?? '$method $route';
}

/// The administrator who made the change.
class ActivityLogAdmin {
  const ActivityLogAdmin({
    required this.customerId,
    required this.email,
    required this.firstName,
    required this.lastName,
  });

  final int customerId;
  final String? email;
  final String? firstName;
  final String? lastName;

  String? get fullName {
    final name = [firstName, lastName].whereType<String>().join(' ').trim();
    return name.isEmpty ? null : name;
  }
}

/// One entry with its administrator. [admin] is null when that account has
/// since been deleted.
class ActivityLogDetail extends ActivityLogEntry {
  const ActivityLogDetail({
    required super.activityLogId,
    required super.customerId,
    required super.permission,
    required super.summary,
    required super.method,
    required super.route,
    required super.ipAddress,
    required super.createdAt,
    super.params,
    super.query,
    required this.admin,
  });

  final ActivityLogAdmin? admin;
}
