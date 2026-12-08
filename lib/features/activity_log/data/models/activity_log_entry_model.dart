import '../../../../core/format.dart';
import '../../domain/entities/activity_log_entry.dart';

class ActivityLogEntryModel extends ActivityLogEntry {
  const ActivityLogEntryModel({
    required super.activityLogId,
    required super.customerId,
    required super.permission,
    required super.summary,
    required super.method,
    required super.route,
    required super.ipAddress,
    required super.createdAt,
  });

  factory ActivityLogEntryModel.fromJson(Map<String, dynamic> j) =>
      ActivityLogEntryModel(
        activityLogId: (j['activityLogId'] as num).toInt(),
        customerId: (j['customerId'] as num).toInt(),
        permission: j['permission'] as String,
        summary: j['summary'] as String?,
        method: j['method'] as String,
        route: j['route'] as String,
        ipAddress: j['ipAddress'] as String?,
        createdAt: parseDate(j['createdAt']),
      );
}
