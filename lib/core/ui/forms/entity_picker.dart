import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../error/failures.dart';
import '../dialogs.dart';
import '../tokens.dart';
import 'search_field.dart';

/// One row of [showEntityPicker].
class EntityOption {
  const EntityOption(this.id, this.name, {this.subtitle});
  final int id;
  final String name;
  final String? subtitle;
}

/// Finds options for [showEntityPicker]; an empty query lists the first ones.
typedef EntitySearch = Future<List<EntityOption>> Function(String query);

/// A search dialog that returns the chosen option, or null when dismissed.
///
/// [search] runs as the user types (debounced). It may throw a [Failure],
/// which shows in the dialog.
Future<EntityOption?> showEntityPicker(
  BuildContext context, {
  required String title,
  required EntitySearch search,
  int? selectedId,
  String hint = 'Search',
}) => showAppDialog<EntityOption>(
  context: context,
  builder: (_) => _EntityPickerDialog(
    title: title,
    search: search,
    selectedId: selectedId,
    hint: hint,
  ),
);

class _EntityPickerDialog extends StatefulWidget {
  const _EntityPickerDialog({
    required this.title,
    required this.search,
    required this.selectedId,
    required this.hint,
  });

  final String title;
  final EntitySearch search;
  final int? selectedId;
  final String hint;

  @override
  State<_EntityPickerDialog> createState() => _EntityPickerDialogState();
}

class _EntityPickerDialogState extends State<_EntityPickerDialog> {
  final _query = TextEditingController();
  Timer? _debounce;
  List<EntityOption>? _items;
  String? _error;
  int _run = 0;

  @override
  void initState() {
    super.initState();
    _load('');
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _query.dispose();
    super.dispose();
  }

  Future<void> _load(String q) async {
    final run = ++_run;
    setState(() => _error = null);
    try {
      final items = await widget.search(q.trim());
      if (mounted && run == _run) setState(() => _items = items);
    } on Failure catch (f) {
      if (mounted && run == _run) setState(() => _error = f.message);
    } catch (_) {
      if (mounted && run == _run) setState(() => _error = 'Could not load.');
    }
  }

  void _changed(String q) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () => _load(q));
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final items = _items;
    Widget body;
    if (_error != null) {
      body = Center(
        child: Text(_error!, style: TextStyle(color: s.error)),
      );
    } else if (items == null) {
      body = const Center(child: CircularProgressIndicator());
    } else if (items.isEmpty) {
      body = const Center(child: Text('Nothing found'));
    } else {
      body = ListView.builder(
        itemCount: items.length,
        itemBuilder: (_, i) {
          final o = items[i];
          final on = o.id == widget.selectedId;
          return ListTile(
            selected: on,
            title: Text(o.name),
            subtitle: Text(
              [if (o.subtitle != null) o.subtitle!, 'id ${o.id}'].join(' · '),
            ),
            trailing: on ? const Icon(Icons.check_rounded) : null,
            onTap: () => Navigator.of(context).pop(o),
          );
        },
      );
    }
    final h = Breakpoints.isCompact(context)
        ? MediaQuery.sizeOf(context).height * 0.6
        : 420.0;
    return AppDialog(
      title: widget.title,
      scrollable: false,
      flush: true,
      maxWidth: 520,
      content: SizedBox(
        width: 520,
        height: h,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Gap.md),
              child: AppSearchField(
                controller: _query,
                autofocus: !Breakpoints.isCompact(context),
                onChanged: _changed,
                hint: widget.hint,
              ),
            ),
            const SizedBox(height: Gap.sm),
            Expanded(child: body),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
      ],
    );
  }
}
