import 'package:material_ui/material_ui.dart';

import '../../../../core/ui/paged_list.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/district_summary.dart';
import '../providers/directory_providers.dart';

class DirectoryScreen extends StatelessWidget {
  const DirectoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PagedListScreen<DistrictSummary>(
      provider: directoryControllerProvider,
      searchHint: 'Search districts',
      filters: [
        FilterSpec(
          key: 'published',
          label: 'State',
          options: {'true': 'Published', 'false': 'Hidden'},
        ),
      ],
      itemBuilder: (context, item) => ListCard(
        title: item.name,
        subtitle: '${item.cityCount} cities',

        trailing: StatusBadge(
          item.published ? 'Published' : 'Hidden',
          tone: item.published ? BadgeTone.success : BadgeTone.neutral,
        ),
      ),
    );
  }
}
