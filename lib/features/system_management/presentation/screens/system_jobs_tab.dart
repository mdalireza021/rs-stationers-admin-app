import 'package:material_ui/material_ui.dart';

import '../../../../core/ui/paged_list.dart';
import '../../domain/entities/system_job.dart';
import '../providers/system_providers.dart';
import '../widgets/system_widgets.dart';

/// Every backup, restore, recovery point and redeploy, newest first.
class SystemJobsTab extends StatelessWidget {
  const SystemJobsTab({super.key});

  @override
  Widget build(BuildContext context) => PagedListScreen<SystemJob>(
    provider: jobsControllerProvider,
    emptyMessage: 'No jobs yet.',
    emptyIcon: Icons.work_history_outlined,
    filters: [
      FilterSpec(
        key: jobTypeFilter,
        label: 'Type',
        compact: true,
        options: {for (final t in JobType.filterable) t.api: t.label},
      ),
      FilterSpec(
        key: jobStatusFilter,
        label: 'Status',
        compact: true,
        options: {for (final s in JobStatus.values) s.api: s.label},
      ),
    ],
    itemBuilder: (context, job) => JobTile(
      job: job,
      onTap: () => openJob(context, job.jobId, JobSource.job),
    ),
  );
}
