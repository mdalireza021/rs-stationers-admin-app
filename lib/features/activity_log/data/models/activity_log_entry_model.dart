import '../../../../core/format.dart';
import '../../domain/entities/activity_log_entry.dart';

Map<String, String> _params(Object? v) =>
    v is Map ? {for (final e in v.entries) '${e.key}': '${e.value}'} : const {};

/// A blank name reads as no name.
String? _name(Object? v) {
  final name = (v as String?)?.trim() ?? '';
  return name.isEmpty ? null : name;
}

Map<String, dynamic> _query(Object? v) =>
    v is Map ? {for (final e in v.entries) '${e.key}': e.value} : const {};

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
    super.params,
    super.query,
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
        params: _params(j['params']),
        query: _query(j['query']),
      );
}

class ActivityLogDetailModel extends ActivityLogDetail {
  const ActivityLogDetailModel({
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
    required super.admin,
  });

  factory ActivityLogDetailModel.fromJson(Map<String, dynamic> j) {
    final a = j['admin'];
    return ActivityLogDetailModel(
      activityLogId: (j['activityLogId'] as num).toInt(),
      customerId: (j['customerId'] as num).toInt(),
      permission: j['permission'] as String,
      summary: j['summary'] as String?,
      method: j['method'] as String,
      route: j['route'] as String,
      ipAddress: j['ipAddress'] as String?,
      createdAt: parseDate(j['createdAt']),
      params: _params(j['params']),
      query: _query(j['query']),
      admin: a is Map<String, dynamic>
          ? ActivityLogAdmin(
              customerId: (a['customerId'] as num).toInt(),
              email: a['email'] as String?,
              fullName: _name(a['fullName']),
            )
          : null,
    );
  }
}
