import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/format.dart';
import '../../../../core/ui/paged_list.dart';
import '../../domain/entities/push.dart';
import '../providers/push_providers.dart';

/// Saved campaign messages, by name.
class PushTemplatesTab extends ConsumerWidget {
  const PushTemplatesTab({super.key});

  static void _open(BuildContext context, PushTemplate t) =>
      context.push('/push/templates/${t.templateId}');

  static String _opens(PushTemplate t) {
    final type = PushItemType.of(t.input.itemType);
    final id = t.input.itemId;
    return id == null ? type.label : '${type.label} #$id';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    backgroundColor: Colors.transparent,
    floatingActionButton: FloatingActionButton.extended(
      heroTag: 'push-template-new',
      onPressed: () => context.push('/push/templates/new'),
      icon: const Icon(Icons.add),
      label: const Text('New template'),
    ),
    body: SimpleListScreen<PushTemplate>(
      provider: pushTemplatesProvider,
      emptyMessage:
          'No templates yet. Save a message to reuse it when sending.',
      emptyIcon: Icons.bookmarks_outlined,
      onRowTap: (t) => _open(context, t),
      columns: [
        TableColumnSpec.text<PushTemplate>(
          'Name',
          (t) => t.input.name,
          flex: 3,
          strong: true,
        ),
        TableColumnSpec.text<PushTemplate>(
          'Title',
          (t) => t.input.title,
          flex: 3,
        ),
        TableColumnSpec.text<PushTemplate>('Opens', _opens, flex: 2),
        TableColumnSpec.text<PushTemplate>(
          'Updated',
          (t) => formatDhakaDateTime(t.updatedAt),
          flex: 2,
        ),
      ],
      itemBuilder: (context, t) => ListCard(
        onTap: () => _open(context, t),
        title: t.input.name,
        subtitle: '${t.input.title}\nOpens: ${_opens(t)}',
        trailing: const Icon(Icons.chevron_right_rounded),
      ),
    ),
  );
}
