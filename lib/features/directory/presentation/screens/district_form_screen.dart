import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/result.dart';
import '../../../../core/ui/forms/forms.dart';
import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/city.dart';
import '../../domain/entities/district_detail.dart';
import '../../domain/entities/place_input.dart';
import '../../domain/usecases/directory_use_cases.dart';
import '../providers/directory_providers.dart';
import '../widgets/city_dialog.dart';

/// Creates a district ([districtId] null) or edits one and its cities.
class DistrictFormScreen extends ConsumerWidget {
  const DistrictFormScreen({super.key, this.districtId});
  final int? districtId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = districtId;
    if (id == null) return const _DistrictForm();
    return ref
        .watch(districtDetailProvider(id))
        .when(
          loading: () => Scaffold(
            appBar: AppBar(title: const Text('Edit district')),
            body: const FormSkeleton(),
          ),
          error: (e, _) => Scaffold(
            appBar: AppBar(title: const Text('Edit district')),
            body: ErrorState(
              error: e,
              onRetry: () => ref.invalidate(districtDetailProvider(id)),
            ),
          ),
          data: (d) => _DistrictForm(existing: d),
        );
  }
}

class _DistrictForm extends ConsumerStatefulWidget {
  const _DistrictForm({this.existing});
  final DistrictDetail? existing;

  @override
  ConsumerState<_DistrictForm> createState() => _DistrictFormState();
}

class _DistrictFormState extends ConsumerState<_DistrictForm>
    with FormSubmitMixin<_DistrictForm> {
  late final _name = TextEditingController(text: widget.existing?.name ?? '');
  late final _order = TextEditingController(
    text: '${widget.existing?.displayOrder ?? 0}',
  );
  late bool _published = widget.existing?.published ?? true;

  bool get _editing => widget.existing != null;

  @override
  String get fallbackLocation => '/directory';

  @override
  Iterable<String> get serverFieldKeys => const [
    'name',
    'published',
    'displayOrder',
  ];

  @override
  void dispose() {
    _name.dispose();
    _order.dispose();
    super.dispose();
  }

  PlaceInput _build() => PlaceInput(
    name: _name.text.trim(),
    published: _published,
    displayOrder: int.tryParse(_order.text.trim()) ?? 0,
  );

  Future<void> _save() async {
    final id = widget.existing?.districtId;
    final saved = await submit(
      () => ref.read(saveDistrictUseCaseProvider)(
        SaveDistrictParams(_build(), id: id),
      ),
      successMessage: _editing ? 'District saved' : 'District created',
      // Stay: the cities of the district are edited on this screen.
      leaveOnSuccess: false,
      onSuccess: (d) => invalidateDirectory(ref, districtId: d.districtId),
    );
    // A new district opens in edit mode, so its cities can be added.
    if (saved != null && id == null && mounted) {
      context.pushReplacement('/directory/${saved.districtId}');
    }
  }

  Future<void> _delete() async {
    final d = widget.existing!;
    if (!d.deletable) {
      AppToast.error(
        context,
        d.published
            ? 'Unpublish the district and save it before deleting it.'
            : 'Delete the cities of the district first.',
      );
      return;
    }
    if (!await confirmDialog(
      context,
      title: 'Delete district',
      message: '"${d.name}" will be removed. This cannot be undone.',
      confirm: 'Delete',
      destructive: true,
      icon: Icons.delete_outline_rounded,
    )) {
      return;
    }
    final r = await runBusy(
      () => ref.read(deleteDistrictUseCaseProvider)(d.districtId),
    );
    if (!mounted || r == null) return;
    switch (r) {
      case Ok():
        invalidateDirectory(ref);
        AppToast.success(context, 'District deleted');
        context.go('/directory');
      case Err(:final failure):
        AppToast.error(context, _withDetails(failure.message, failure.details));
    }
  }

  /// Opens the city dialog: [city] null adds one.
  Future<void> _openCity(City? city) async {
    final d = widget.existing!;
    var current = city;
    if (city != null) {
      // Edit what the server has now, not what the list showed.
      final r = await runBusy(
        () => ref.read(getCityUseCaseProvider)(city.cityId),
      );
      if (!mounted) return;
      if (r case Ok(:final value)) current = value;
    }
    if (!mounted) return;
    final outcome = await showCityDialog(
      context,
      districtId: d.districtId,
      districtName: d.name,
      city: current,
    );
    if (outcome == null || !mounted) return;
    invalidateDirectory(ref, districtId: d.districtId);
    AppToast.success(context, switch (outcome) {
      CityDialogOutcome.created => 'City added',
      CityDialogOutcome.saved => 'City saved',
      CityDialogOutcome.deleted => 'City deleted',
    });
  }

  @override
  Widget build(BuildContext context) {
    final existing = widget.existing;
    return AppFormScaffold(
      section: 'Districts & cities',
      title: _editing ? existing!.name : 'New district',
      subtitle: _editing ? 'District #${existing!.districtId}' : null,
      formKey: formKey,
      saving: saving,
      uploading: uploading,
      dirty: dirty,
      failure: failure,
      onChanged: markDirty,
      onSave: _save,
      onLeave: leave,
      menu: [
        if (_editing)
          FormMenuAction(
            'Delete',
            _delete,
            icon: Icons.delete_outline_rounded,
            destructive: true,
          ),
      ],
      children: [
        FormSection(
          title: 'District',
          children: [
            FormFull(
              AppTextField(
                controller: _name,
                label: 'Name',
                required: true,
                maxLength: 100,
                helper: 'Unique among districts',
                serverError: fieldError('name'),
                onChanged: (_) => clearFieldError('name'),
              ),
            ),
            IntField(
              controller: _order,
              label: 'Display order',
              helper: 'Lowest first',
              serverError: fieldError('displayOrder'),
            ),
            SwitchField(
              label: 'Published',
              description: 'Hidden districts cannot be chosen for an address or a shipping rate',
              value: _published,
              onChanged: (v) {
                setState(() => _published = v);
                markDirty();
              },
            ),
          ],
        ),
        if (existing != null)
          _CitiesSection(
            cities: existing.cities,
            enabled: !saving,
            onAdd: () => _openCity(null),
            onOpen: _openCity,
          )
        else
          const FormSection(
            title: 'Cities',
            columns: 1,
            children: [Text('Save the district first, then add its cities.')],
          ),
      ],
    );
  }
}

String _withDetails(String message, List<String> details) =>
    details.isEmpty ? message : '$message ${details.join(' ')}';

class _CitiesSection extends StatelessWidget {
  const _CitiesSection({
    required this.cities,
    required this.enabled,
    required this.onAdd,
    required this.onOpen,
  });

  final List<City> cities;
  final bool enabled;
  final VoidCallback onAdd;
  final ValueChanged<City> onOpen;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return FormSection(
      title: 'Cities (${cities.length})',
      description: 'Areas customers choose within this district.',
      columns: 1,
      children: [
        if (cities.isEmpty)
          Text('No cities yet.', style: text.bodyMedium)
        else
          for (final c in cities)
            Card(
              key: ValueKey('city-${c.cityId}'),
              margin: EdgeInsets.zero,
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                enabled: enabled,
                title: Text(c.name),
                subtitle: Text('Display order ${c.displayOrder}'),
                trailing: StatusBadge(
                  c.published ? 'Published' : 'Hidden',
                  tone: c.published ? BadgeTone.success : BadgeTone.neutral,
                ),
                onTap: () => onOpen(c),
              ),
            ),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: enabled ? onAdd : null,
            icon: const Icon(Icons.add),
            label: const Text('Add city'),
          ),
        ),
        const SizedBox(height: Gap.xs),
      ],
    );
  }
}
