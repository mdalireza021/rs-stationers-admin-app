import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/ui/paged_list.dart';
import '../../domain/entities/attribute.dart';
import '../providers/attributes_providers.dart';

class AttributesScreen extends StatelessWidget {
  const AttributesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    void open(Attribute a) => context.push('/attributes/${a.id}');
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/attributes/new'),
        icon: const Icon(Icons.add),
        label: const Text('New attribute'),
      ),
      body: PagedListScreen<Attribute>(
        provider: attributesListProvider,
        searchHint: 'Search attributes',
        emptyMessage: 'No attributes yet',
        filters: [
          FilterSpec(
            key: 'scope',
            label: 'Used for',
            options: {for (final s in AttributeScope.values) s.code: s.label},
          ),
          FilterSpec(
            key: 'inputType',
            label: 'Type',
            compact: true,
            options: {
              for (final t in AttributeInputType.values) t.code: t.label,
            },
          ),
        ],
        onRowTap: open,
        columns: [
          TableColumnSpec.text<Attribute>(
            'Name',
            (a) => a.name,
            flex: 3,
            strong: true,
          ),
          TableColumnSpec.text<Attribute>('Key', (a) => a.key, flex: 3),
          TableColumnSpec.text<Attribute>(
            'Type',
            (a) => a.inputType.label,
            flex: 2,
          ),
          TableColumnSpec.text<Attribute>(
            'Used for',
            (a) => a.scope.label,
            flex: 3,
          ),
        ],
        itemBuilder: (context, a) => ListCard(
          onTap: () => open(a),
          title: a.name,
          subtitle: '${a.key} · ${a.inputType.label} · ${a.scope.label}',
        ),
      ),
    );
  }
}
