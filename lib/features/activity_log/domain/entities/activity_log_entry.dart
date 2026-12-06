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
  });

  final int activityLogId;
  final int customerId;
  final String permission;
  final String? summary;
  final String method;
  final String route;
  final String? ipAddress;
  final DateTime? createdAt;
}
