import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../providers/system_providers.dart';
import '../widgets/system_widgets.dart';
import 'system_application_tab.dart';
import 'system_backups_tab.dart';
import 'system_jobs_tab.dart';
import 'system_overview_tab.dart';
import 'system_recovery_tab.dart';

/// System management of the development environment: backups, recovery
/// points, restore, job history and redeploy.
class SystemScreen extends ConsumerWidget {
  const SystemScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overview = ref.watch(systemOverviewProvider);
    // The overview decides whether the feature is on at all (503 when off).
    if (overview.hasError && !overview.hasValue) {
      final error = overview.error!;
      final off = systemDisabledMessage(error);
      return off != null
          ? StateView(
              icon: Icons.power_settings_new_rounded,
              title: 'Not available here',
              message: off,
            )
          : ErrorState(
              error: error,
              onRetry: () => ref.invalidate(systemOverviewProvider),
            );
    }
    if (!overview.hasValue) return const ListSkeleton();
    return DefaultTabController(
      length: 5,
      child: Column(
        children: [
          const Align(
            alignment: Alignment.centerLeft,
            child: TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              tabs: [
                Tab(text: 'Overview'),
                Tab(text: 'Backups'),
                Tab(text: 'Recovery points'),
                Tab(text: 'Jobs'),
                Tab(text: 'Application'),
              ],
            ),
          ),
          const SizedBox(height: Gap.xs),
          const Expanded(
            child: TabBarView(
              children: [
                SystemOverviewTab(),
                SystemBackupsTab(),
                SystemRecoveryTab(),
                SystemJobsTab(),
                SystemApplicationTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
