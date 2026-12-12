import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/ui/forms/forms.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/widget_zone.dart';
import '../providers/widget_zones_providers.dart';

final _systemName = RegExp(r'^[a-z0-9]+(-[a-z0-9]+)*$');

/// Creates a widget zone ([id] null) or edits one.
class WidgetZoneFormScreen extends ConsumerWidget {
  const WidgetZoneFormScreen({super.key, this.id});
  final int? id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = this.id;
    if (id == null) return const _ZoneForm();
    Widget shell(Widget body) => Scaffold(
      appBar: AppBar(title: const Text('Edit widget zone')),
      body: body,
    );
    return ref
        .watch(widgetZoneProvider(id))
        .when(
          skipLoadingOnReload: true,
          loading: () => shell(const FormSkeleton()),
          error: (e, _) => shell(
            ErrorState(
              error: e,
              onRetry: () => ref.invalidate(widgetZoneProvider(id)),
            ),
          ),
          data: (z) => _ZoneForm(key: ValueKey(z.zoneId), existing: z),
        );
  }
}

class _ZoneForm extends ConsumerStatefulWidget {
  const _ZoneForm({super.key, this.existing});
  final WidgetZone? existing;

  @override
  ConsumerState<_ZoneForm> createState() => _ZoneFormState();
}

class _ZoneFormState extends ConsumerState<_ZoneForm>
    with FormSubmitMixin<_ZoneForm> {
  WidgetZone? get _old => widget.existing;
  bool get _editing => _old != null;

  late final _name = TextEditingController(text: _old?.name);
  late final _key = TextEditingController(text: _old?.systemName);
  late final _description = TextEditingController(text: _old?.description);
  late final _order = TextEditingController(
    text: (_old?.displayOrder ?? 0).toString(),
  );
  late DateTime? _startsAt = _old?.startsAt;
  late DateTime? _endsAt = _old?.endsAt;
  bool _active = true;
  Map<String, String> _local = const {};

  @override
  String get fallbackLocation =>
      _editing ? '/widget-zones/${_old!.zoneId}' : '/widget-zones';

  @override
  Iterable<String> get serverFieldKeys => const [
    'name',
    'systemName',
    'description',
    'displayOrder',
    'startsAt',
    'endsAt',
  ];

  @override
  void dispose() {
    for (final c in [_name, _key, _description, _order]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _text(TextEditingController c) {
    final t = c.text.trim();
    return t.isEmpty ? null : t;
  }

  String? _error(String key) => _local[key] ?? fieldError(key);

  void _set(VoidCallback change) {
    setState(change);
    markDirty();
  }

  WidgetZoneDraft _build() => WidgetZoneDraft(
    name: _name.text.trim(),
    systemName: _text(_key),
    description: _text(_description),
    displayOrder: int.tryParse(_order.text.trim()) ?? 0,
    startsAt: _startsAt,
    endsAt: _endsAt,
    isActive: _active,
  );

  /// Rules that span several fields. They only save a round trip: the server
  /// checks them again.
  Map<String, String> _crossChecks() => {
    if (_startsAt != null && _endsAt != null && !_endsAt!.isAfter(_startsAt!))
      'endsAt': 'Must be after the start',
  };

  Future<void> _save() async {
    final problems = _crossChecks();
    setState(() => _local = problems);
    if (problems.isNotEmpty) {
      // Still run the field validators so every problem shows at once.
      await validateAndReveal();
      return;
    }
    final draft = _build();
    final repo = ref.read(widgetZonesRepositoryProvider);
    if (!_editing) {
      final created = await submit<WidgetZone>(
        () => repo.create(draft),
        successMessage: 'Widget zone created',
        onSuccess: (_) => invalidateWidgetZones(ref),
        leaveOnSuccess: false,
      );
      if (created != null && mounted) {
        context.go('/widget-zones/${created.zoneId}');
      }
      return;
    }
    final changes = draft.changesFrom(_old!);
    if (changes.isEmpty) {
      AppToast.info(context, 'Nothing was changed');
      leave(force: true);
      return;
    }
    await submit<WidgetZone>(
      () => repo.update(_old!.zoneId, changes),
      successMessage: 'Widget zone saved',
      onSuccess: (z) => invalidateWidgetZones(ref, z.zoneId),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppFormScaffold(
      section: 'Widget zones',
      title: _editing ? _old!.name : 'New widget zone',
      formKey: formKey,
      saving: saving,
      dirty: dirty,
      failure: failure,
      onChanged: markDirty,
      saveLabel: _editing ? 'Save changes' : 'Create zone',
      onSave: _save,
      onLeave: leave,
      children: [
        FormSection(
          title: 'Zone',
          children: [
            AppTextField(
              controller: _name,
              label: 'Name',
              required: true,
              maxLength: 100,
              serverError: fieldError('name'),
              onChanged: (_) => clearFieldError('name'),
            ),
            AppTextField(
              controller: _key,
              label: 'System name',
              maxLength: 100,
              autocorrect: false,
              helper:
                  'Lower-case letters and digits, with single hyphens. '
                  'Blank makes it from the name.',
              serverError: fieldError('systemName'),
              onChanged: (_) => clearFieldError('systemName'),
              validator: (v) {
                final t = (v ?? '').trim();
                if (t.isEmpty || _systemName.hasMatch(t)) return null;
                return 'Lower-case letters, digits and single hyphens only';
              },
            ),
            FormFull(
              AppTextField(
                controller: _description,
                label: 'Description',
                maxLength: 1000,
                maxLines: 3,
                serverError: fieldError('description'),
                onChanged: (_) => clearFieldError('description'),
              ),
            ),
            IntField(
              controller: _order,
              label: 'Display order',
              helper: 'Lowest first',
              min: 0,
              max: 1000000,
              serverError: fieldError('displayOrder'),
              onChanged: (_) => clearFieldError('displayOrder'),
            ),
          ],
        ),
        FormSection(
          title: 'Dates',
          children: [
            DateTimeField(
              label: 'Shown from',
              value: _startsAt,
              helper: 'Blank means from when it is active',
              errorText: _error('startsAt'),
              onChanged: (d) {
                clearFieldError('startsAt');
                _set(() => _startsAt = d);
              },
            ),
            DateTimeField(
              label: 'Shown until',
              value: _endsAt,
              helper: 'Blank means until it is switched off',
              errorText: _error('endsAt'),
              defaultTime: const TimeOfDay(hour: 23, minute: 59),
              onChanged: (d) {
                clearFieldError('endsAt');
                _set(() => _endsAt = d);
              },
            ),
          ],
        ),
        if (!_editing)
          FormSection(
            title: 'Availability',
            columns: 1,
            children: [
              SwitchField(
                label: 'Active',
                description: 'Off keeps it hidden from customers for now',
                value: _active,
                onChanged: (v) => _set(() => _active = v),
              ),
            ],
          ),
      ],
    );
  }
}
