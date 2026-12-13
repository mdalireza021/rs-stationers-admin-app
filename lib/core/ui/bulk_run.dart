import 'package:material_ui/material_ui.dart';

import '../result.dart';
import 'dialogs.dart';
import 'feedback.dart';
import 'tokens.dart';

/// Runs [action] on each of [items] in turn, since the API has no bulk
/// endpoints, behind a progress dialog the user can stop. Afterwards shows a
/// toast, or a summary naming each item that failed and why.
///
/// Returns how many succeeded.
Future<int> runBulk<T>(
  BuildContext context, {
  required String title,
  required List<T> items,
  required String Function(T item) name,
  required Future<Result<void>> Function(T item) action,
  required String done,
}) async {
  final failures = await showDialog<List<(String, String)>>(
    context: context,
    barrierDismissible: false,
    builder: (_) =>
        _BulkDialog<T>(title: title, items: items, name: name, action: action),
  );
  if (failures == null || !context.mounted) return 0;
  final ok = items.length - failures.length;
  if (failures.isEmpty) {
    AppToast.success(context, '$done: $ok');
  } else {
    await showDialog<void>(
      context: context,
      builder: (c) => AppDialog(
        icon: Icons.error_outline_rounded,
        destructive: true,
        title: '$ok of ${items.length} done',
        subtitle: '${failures.length} could not be completed.',
        scrollable: false,
        content: SizedBox(
          width: 480,
          child: ListView(
            shrinkWrap: true,
            children: [
              for (final (n, why) in failures)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(n),
                  subtitle: Text(why),
                ),
            ],
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
  return ok;
}

class _BulkDialog<T> extends StatefulWidget {
  const _BulkDialog({
    required this.title,
    required this.items,
    required this.name,
    required this.action,
  });
  final String title;
  final List<T> items;
  final String Function(T) name;
  final Future<Result<void>> Function(T) action;

  @override
  State<_BulkDialog<T>> createState() => _BulkDialogState<T>();
}

class _BulkDialogState<T> extends State<_BulkDialog<T>> {
  int _done = 0;
  bool _stop = false;
  final List<(String, String)> _failures = [];

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    for (final item in widget.items) {
      if (_stop) {
        _failures.add((widget.name(item), 'Not done: stopped.'));
        continue;
      }
      final r = await widget.action(item);
      if (r case Err(:final failure)) {
        _failures.add((
          widget.name(item),
          failure.details.isEmpty ? failure.message : failure.details.join(' '),
        ));
      }
      if (!mounted) return;
      setState(() => _done++);
    }
    if (mounted) Navigator.of(context).pop(_failures);
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.items.length;
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LinearProgressIndicator(value: total == 0 ? null : _done / total),
            const SizedBox(height: Gap.sm),
            Text('$_done of $total'),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _stop ? null : () => setState(() => _stop = true),
          child: Text(_stop ? 'Stopping…' : 'Stop'),
        ),
      ],
    );
  }
}
