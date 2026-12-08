import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/result.dart';
import '../../../../core/ui/feedback.dart';
import '../../../../core/ui/forms/forms.dart';
import '../../../../core/ui/tokens.dart';
import '../../domain/entities/city.dart';
import '../../domain/entities/place_input.dart';
import '../../domain/usecases/directory_use_cases.dart';
import '../providers/directory_providers.dart';

enum CityDialogOutcome { created, saved, deleted }

/// Adds a city to [districtId] ([city] null) or edits or deletes [city].
/// Returns what happened, or null when the dialog was dismissed.
Future<CityDialogOutcome?> showCityDialog(
  BuildContext context, {
  required int districtId,
  required String districtName,
  City? city,
}) => showDialog<CityDialogOutcome>(
  context: context,
  builder: (_) => CityDialog(
    districtId: districtId,
    districtName: districtName,
    city: city,
  ),
);

class CityDialog extends ConsumerStatefulWidget {
  const CityDialog({
    super.key,
    required this.districtId,
    required this.districtName,
    this.city,
  });

  final int districtId;
  final String districtName;
  final City? city;

  @override
  ConsumerState<CityDialog> createState() => _CityDialogState();
}

class _CityDialogState extends ConsumerState<CityDialog> {
  final _key = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.city?.name ?? '');
  late final _order = TextEditingController(
    text: '${widget.city?.displayOrder ?? 0}',
  );
  late bool _published = widget.city?.published ?? true;
  bool _busy = false;
  String? _error;
  Map<String, String> _fieldErrors = const {};

  bool get _editing => widget.city != null;

  /// The API deletes only a city that is unpublished on the server.
  bool get _deletable => _editing && !widget.city!.published;

  @override
  void dispose() {
    _name.dispose();
    _order.dispose();
    super.dispose();
  }

  Future<void> _run(
    Future<Result<Object?>> Function() action,
    CityDialogOutcome outcome,
  ) async {
    setState(() {
      _busy = true;
      _error = null;
      _fieldErrors = const {};
    });
    final r = await action();
    if (!mounted) return;
    switch (r) {
      case Ok():
        Navigator.pop(context, outcome);
      case Err(:final failure):
        setState(() {
          _busy = false;
          _fieldErrors = fieldErrorsFrom(failure, const [
            'name',
            'published',
            'displayOrder',
          ]);
          _error = [failure.message, ...failure.details].join('\n');
        });
    }
  }

  Future<void> _save() async {
    if (_busy) return;
    if (_fieldErrors.isNotEmpty) setState(() => _fieldErrors = const {});
    if (!(_key.currentState?.validate() ?? true)) return;
    final input = PlaceInput(
      name: _name.text.trim(),
      published: _published,
      displayOrder: int.tryParse(_order.text.trim()) ?? 0,
    );
    await _run(
      () => ref.read(saveCityUseCaseProvider)(
        SaveCityParams(
          districtId: widget.districtId,
          cityId: widget.city?.cityId,
          input: input,
        ),
      ),
      _editing ? CityDialogOutcome.saved : CityDialogOutcome.created,
    );
  }

  Future<void> _delete() async {
    final c = widget.city!;
    if (_busy) return;
    if (!await confirmDialog(
      context,
      title: 'Delete city',
      message: '"${c.name}" will be removed. This cannot be undone.',
      confirm: 'Delete',
      destructive: true,
      icon: Icons.delete_outline_rounded,
    )) {
      return;
    }
    if (!mounted) return;
    await _run(
      () => ref.read(deleteCityUseCaseProvider)(c.cityId),
      CityDialogOutcome.deleted,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return AlertDialog(
      title: Text(_editing ? 'Edit city' : 'Add a city'),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _key,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('In ${widget.districtName}', style: t.textTheme.bodySmall),
                const SizedBox(height: Gap.md),
                AppTextField(
                  controller: _name,
                  label: 'Name',
                  required: true,
                  maxLength: 100,
                  enabled: !_busy,
                  helper: 'Unique among the cities of the district',
                  serverError: _fieldErrors['name'],
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _save(),
                ),
                const SizedBox(height: Gap.sm),
                IntField(
                  controller: _order,
                  label: 'Display order',
                  helper: 'Lowest first',
                  serverError: _fieldErrors['displayOrder'],
                ),
                const SizedBox(height: Gap.sm),
                SwitchField(
                  label: 'Published',
                  value: _published,
                  onChanged: (v) {
                    if (!_busy) setState(() => _published = v);
                  },
                ),
                if (_editing && !_deletable)
                  Padding(
                    padding: const EdgeInsets.only(top: Gap.sm),
                    child: Text(
                      'To delete this city, unpublish it and save first.',
                      style: t.textTheme.bodySmall,
                    ),
                  ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: Gap.sm),
                    child: Text(
                      _error!,
                      style: t.textTheme.bodySmall?.copyWith(
                        color: t.colorScheme.error,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        if (_editing)
          TextButton(
            onPressed: _busy || !_deletable ? null : _delete,
            style: TextButton.styleFrom(foregroundColor: t.colorScheme.error),
            child: const Text('Delete'),
          ),
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _busy ? null : _save,
          child: Text(_editing ? 'Save' : 'Add'),
        ),
      ],
    );
  }
}
