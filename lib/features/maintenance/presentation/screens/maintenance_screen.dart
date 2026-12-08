import 'package:material_ui/material_ui.dart';

import '../../../../core/ui/paged_list.dart';
import '../../domain/entities/system_info.dart';
import '../providers/maintenance_providers.dart';

class MaintenanceScreen extends StatelessWidget {
  const MaintenanceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DetailRowsScreen<SystemInfo>(
      provider: maintenanceDetailProvider,
      rows: (v) => [
        ('Application', v.application),
        ('Environment', v.environment),
        ('Region', v.region ?? '-'),
        ('Commit', v.commit ?? '-'),
        ('Node', v.nodeVersion),
        ('Uptime', '${(v.uptimeSeconds / 60).floor()} min'),
        ('Memory', '${v.memoryMb.toStringAsFixed(0)} MB'),
        ('Server time (Dhaka)', v.serverTimeDhaka),
      ],
    );
  }
}
