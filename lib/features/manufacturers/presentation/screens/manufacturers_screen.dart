import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/ui/paged_list.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/manufacturer_summary.dart';
import '../providers/manufacturers_providers.dart';

class ManufacturersScreen extends StatelessWidget {
  const ManufacturersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/manufacturers/new'),
        icon: const Icon(Icons.add),
        label: const Text('New brand'),
      ),
      body: SimpleListScreen<ManufacturerSummary>(
        provider: manufacturersListProvider,
        onRowTap: (m) => context.push('/manufacturers/${m.manufacturerId}'),
        columns: [
          TableColumnSpec.text<ManufacturerSummary>(
            'Name',
            (m) => m.name,
            flex: 4,
            strong: true,
          ),
          TableColumnSpec.text<ManufacturerSummary>(
            'Slug',
            (m) => '/${m.seName}',
            flex: 4,
          ),
          TableColumnSpec<ManufacturerSummary>(
            'State',
            (_, m) => StatusBadge(
              m.published ? 'Published' : 'Hidden',
              tone: m.published ? BadgeTone.success : BadgeTone.neutral,
            ),
            flex: 2,
          ),
        ],
        itemBuilder: (context, item) => ListCard(
          onTap: () => context.push('/manufacturers/${item.manufacturerId}'),
          title: item.name,
          subtitle: '/${item.seName}',

          trailing: StatusBadge(
            item.published ? 'Published' : 'Hidden',
            tone: item.published ? BadgeTone.success : BadgeTone.neutral,
          ),
        ),
      ),
    );
  }
}
