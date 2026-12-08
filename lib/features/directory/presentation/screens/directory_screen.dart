import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/ui/paged_list.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/district_summary.dart';
import '../providers/directory_providers.dart';

class DirectoryScreen extends StatelessWidget {
  const DirectoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    void open(DistrictSummary d) => context.push('/directory/${d.districtId}');
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/directory/new'),
        icon: const Icon(Icons.add),
        label: const Text('Add district'),
      ),
      body: PagedListScreen<DistrictSummary>(
        provider: directoryControllerProvider,
        searchHint: 'Search districts',
        filters: [
          FilterSpec(
            key: 'published',
            label: 'State',
            options: {'true': 'Published', 'false': 'Hidden'},
          ),
        ],
        onRowTap: open,
        itemBuilder: (context, item) => ListCard(
          title: item.name,
          subtitle: '${item.cityCount} cities',
          onTap: () => open(item),
          trailing: StatusBadge(
            item.published ? 'Published' : 'Hidden',
            tone: item.published ? BadgeTone.success : BadgeTone.neutral,
          ),
        ),
      ),
    );
  }
}
