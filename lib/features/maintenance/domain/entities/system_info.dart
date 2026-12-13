class SystemInfo {
  const SystemInfo({
    required this.application,
    required this.environment,
    required this.region,
    required this.commit,
    required this.nodeVersion,
    required this.uptimeSeconds,
    required this.memoryMb,
    required this.serverTimeDhaka,
  });

  final String application;
  final String environment;
  final String? region;
  final String? commit;
  final String nodeVersion;
  final int uptimeSeconds;
  final double memoryMb;
  final String serverTimeDhaka;
}
