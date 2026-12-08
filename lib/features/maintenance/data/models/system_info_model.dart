import '../../domain/entities/system_info.dart';

class SystemInfoModel extends SystemInfo {
  const SystemInfoModel({
    required super.application,
    required super.environment,
    required super.region,
    required super.commit,
    required super.nodeVersion,
    required super.uptimeSeconds,
    required super.memoryMb,
    required super.serverTimeDhaka,
  });

  factory SystemInfoModel.fromJson(Map<String, dynamic> j) => SystemInfoModel(
    application: j['application'] as String,
    environment: j['environment'] as String,
    region: j['region'] as String?,
    commit: j['commit'] as String?,
    nodeVersion: j['nodeVersion'] as String,
    uptimeSeconds: (j['uptimeSeconds'] as num).toInt(),
    memoryMb: (j['memoryMb'] as num).toDouble(),
    serverTimeDhaka: j['serverTimeDhaka'] as String,
  );
}
