import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/result.dart';
import '../../../../core/ui/forms/forms.dart';
import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/language.dart';
import '../providers/languages_providers.dart';

final _resourceName = RegExp(r'^[a-z0-9_.-]{1,200}$');
const _valueMax = 5000;

/// The labels and the entity text of one language, in two tabs.
class LanguageTranslationsScreen extends ConsumerWidget {
  const LanguageTranslationsScreen({super.key, required this.languageId});
  final int languageId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Widget shell(String title, Widget body) => Scaffold(
      appBar: AppBar(title: Text(title)),
      body: body,
    );
    return ref
        .watch(languageProvider(languageId))
        .when(
          skipLoadingOnReload: true,
          loading: () => shell('Translations', const ListSkeleton()),
          error: (e, _) => shell(
            'Translations',
            ErrorState(
              error: e,
              onRetry: () => ref.invalidate(languageProvider(languageId)),
            ),
          ),
          data: (l) => DefaultTabController(
            length: 2,
            child: Scaffold(
              appBar: AppBar(
                title: Text('${l.name} translations'),
                bottom: const TabBar(
                  isScrollable: true,
                  tabs: [
                    Tab(text: 'Labels'),
                    Tab(text: 'Entity text'),
                  ],
                ),
              ),
              body: TabBarView(
                children: [
                  _LabelsTab(language: l),
                  _EntityTab(language: l),
                ],
              ),
            ),
          ),
        );
  }
}

// ---------------------------------------------------------------- labels

class _LabelsTab extends ConsumerStatefulWidget {
  const _LabelsTab({required this.language});
  final Language language;

  @override
  ConsumerState<_LabelsTab> createState() => _LabelsTabState();
}

class _LabelsTabState extends ConsumerState<_LabelsTab> {
  late ResourceStatus _status = widget.language.isDefault
      ? ResourceStatus.all
      : ResourceStatus.missing;
  String _search = '';
  int _pages = 1;

  Language get _lang => widget.language;
  ResourceQuery get _query => ResourceQuery(_lang.languageId, _status, _search);

  void _reset(VoidCallback change) => setState(() {
    change();
    _pages = 1;
  });

  void _refreshAll() {
    ref.invalidate(languageResourcesProvider);
    invalidateLanguages(ref, _lang.languageId);
  }

  Future<void> _edit(LanguageResource r) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _LabelSheet(language: _lang, resource: r),
    );
    if (saved == true) _refreshAll();
  }

  Future<void> _add() async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _LabelSheet(language: _lang),
    );
    if (saved == true) _refreshAll();
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      for (var p = 1; p <= _pages; p++)
        ref.watch(languageResourcesProvider((_query, p))),
    ];
    final firstError = pages.where((p) => p.hasError).firstOrNull;
    final loaded = [
      for (final p in pages)
        if (p.value != null) ...p.value!.items,
    ];
    final first = pages.first.value;
    final more = pages.last.value?.hasMore ?? false;
    final loadingMore = pages.any((p) => p.isLoading);

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: _lang.isDefault
          ? FloatingActionButton.extended(
              onPressed: _add,
              icon: const Icon(Icons.add),
              label: const Text('New label'),
            )
          : null,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: ContentWidth.list),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(Gap.md, Gap.md, Gap.md, 0),
                child: AppSearchField(
                  hint: 'Search name or text',
                  onChanged: (v) => _reset(() => _search = v),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(Gap.md, Gap.md, Gap.md, 0),
                child: Wrap(
                  spacing: Gap.sm,
                  children: [
                    for (final s in ResourceStatus.values)
                      ChoiceChip(
                        label: Text(s.label),
                        selected: _status == s,
                        onSelected: (_) => _reset(() => _status = s),
                      ),
                  ],
                ),
              ),
              if (first != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(Gap.md, Gap.sm, Gap.md, 0),
                  child: Text(
                    _lang.isDefault
                        ? '${first.totalCount} labels'
                        : '${_lang.translatedResourceCount} of '
                              '${_lang.translatedResourceCount + _lang.missingResourceCount} '
                              'labels translated',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              Expanded(
                child: firstError != null && loaded.isEmpty
                    ? ErrorState(error: firstError.error!, onRetry: _refreshAll)
                    : first == null
                    ? const ListSkeleton()
                    : loaded.isEmpty
                    ? EmptyState(
                        message: _status == ResourceStatus.missing
                            ? 'Nothing left to translate'
                            : 'No labels match',
                        icon: Icons.translate,
                      )
                    : RefreshIndicator(
                        onRefresh: () async => _refreshAll(),
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(
                            Gap.md,
                            Gap.md,
                            Gap.md,
                            96,
                          ),
                          itemCount: loaded.length + 1,
                          itemBuilder: (_, i) {
                            if (i == loaded.length) {
                              if (loadingMore) {
                                return const Padding(
                                  padding: EdgeInsets.all(Gap.md),
                                  child: Center(
                                    child: CircularProgressIndicator(),
                                  ),
                                );
                              }
                              return more
                                  ? TextButton(
                                      onPressed: () => setState(() => _pages++),
                                      child: const Text('Load more'),
                                    )
                                  : const SizedBox.shrink();
                            }
                            return _LabelRow(
                              resource: loaded[i],
                              onTap: () => _edit(loaded[i]),
                            );
                          },
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LabelRow extends StatelessWidget {
  const _LabelRow({required this.resource, required this.onTap});
  final LanguageResource resource;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final r = resource;
    return Card(
      margin: const EdgeInsets.only(bottom: Gap.sm),
      child: InkWell(
        borderRadius: BorderRadius.circular(Radii.md),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(Gap.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      r.resourceName,
                      style: theme.textTheme.labelMedium,
                    ),
                  ),
                  StatusBadge(
                    r.isTranslated ? 'Translated' : 'Missing',
                    tone: r.isTranslated
                        ? BadgeTone.success
                        : BadgeTone.warning,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(r.value ?? r.defaultValue),
              if (r.isTranslated && r.value != r.defaultValue)
                Text(
                  r.defaultValue,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Edits one label, or adds one when no [resource] is given (default
/// language only). Pops true after a change.
class _LabelSheet extends ConsumerStatefulWidget {
  const _LabelSheet({required this.language, this.resource});
  final Language language;
  final LanguageResource? resource;

  @override
  ConsumerState<_LabelSheet> createState() => _LabelSheetState();
}

class _LabelSheetState extends ConsumerState<_LabelSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.resource?.resourceName);
  late final _value = TextEditingController(text: widget.resource?.value);
  bool _busy = false;

  LanguageResource? get _r => widget.resource;

  @override
  void dispose() {
    _name.dispose();
    _value.dispose();
    super.dispose();
  }

  Future<void> _run(
    Future<Result<Object?>> Function() action,
    String ok,
  ) async {
    if (_busy) return;
    setState(() => _busy = true);
    final r = await action();
    if (!mounted) return;
    setState(() => _busy = false);
    switch (r) {
      case Ok():
        AppToast.success(context, ok);
        Navigator.of(context).pop(true);
      case Err(:final failure):
        AppToast.error(
          context,
          [failure.message, ...failure.details].join('\n'),
        );
    }
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final repo = ref.read(languagesRepositoryProvider);
    final value = _value.text.trim();
    final id = _r?.resourceId;
    if (id != null) {
      _run(() => repo.updateResource(id, value), 'Label saved');
    } else {
      final name = (_r?.resourceName ?? _name.text).trim().toLowerCase();
      _run(
        () => repo.addResource(widget.language.languageId, name, value),
        'Label saved',
      );
    }
  }

  Future<void> _delete() async {
    final id = _r?.resourceId;
    if (id == null) return;
    final ok = await confirmDialog(
      context,
      title: 'Delete this label?',
      message: widget.language.isDefault
          ? 'Other languages lose the key too. The app may need it.'
          : 'The app falls back to the default text.',
      confirm: 'Delete',
      destructive: true,
    );
    if (!ok || !mounted) return;
    await _run(
      () => ref.read(languagesRepositoryProvider).deleteResource(id),
      'Label deleted',
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final adding = _r == null;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        Gap.md,
        0,
        Gap.md,
        MediaQuery.viewInsetsOf(context).bottom + Gap.md,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (adding)
                AppTextField(
                  controller: _name,
                  label: 'Label name',
                  required: true,
                  autocorrect: false,
                  helper: 'Lower case, like cart.checkout',
                  validator: (v) =>
                      _resourceName.hasMatch((v ?? '').trim().toLowerCase())
                      ? null
                      : 'Use a-z, 0-9, dot, dash or underscore (up to 200)',
                )
              else ...[
                Text(_r!.resourceName, style: theme.textTheme.titleSmall),
                const SizedBox(height: 4),
                Text(
                  'Default: ${_r!.defaultValue}',
                  style: theme.textTheme.bodySmall,
                ),
              ],
              const SizedBox(height: Gap.md),
              AppTextField(
                controller: _value,
                label: 'Text in ${widget.language.name}',
                required: true,
                autofocus: true,
                minLines: 2,
                maxLines: 6,
                maxLength: _valueMax,
              ),
              const SizedBox(height: Gap.sm),
              Row(
                children: [
                  if (!adding && _r!.isTranslated)
                    TextButton(
                      onPressed: _busy ? null : _delete,
                      child: const Text('Delete'),
                    ),
                  const Spacer(),
                  TextButton(
                    onPressed: _busy ? null : () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: Gap.sm),
                  FilledButton(
                    onPressed: _busy ? null : _save,
                    child: _busy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Save'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ----------------------------------------------------------- entity text

class _EntityTab extends ConsumerStatefulWidget {
  const _EntityTab({required this.language});
  final Language language;

  @override
  ConsumerState<_EntityTab> createState() => _EntityTabState();
}

class _EntityTabState extends ConsumerState<_EntityTab> {
  TranslatableEntity _entity = TranslatableEntity.product;
  late String _property = _entity.properties.first;
  int _pages = 1;
  final _id = TextEditingController();

  Language get _lang => widget.language;

  @override
  void dispose() {
    _id.dispose();
    super.dispose();
  }

  void _open(int entityId) => context.push(
    '/languages/${_lang.languageId}/translate/${_entity.wire}/$entityId',
  );

  @override
  Widget build(BuildContext context) {
    if (_lang.isDefault) {
      return const EmptyState(
        message:
            'The default language holds the original text. Edit it on the '
            'product, category or other item itself.',
        icon: Icons.info_outline,
      );
    }
    final query = MissingQuery(_entity, _lang.languageId, _property);
    final pages = [
      for (var p = 1; p <= _pages; p++)
        ref.watch(missingTranslationsProvider((query, p))),
    ];
    final firstError = pages.where((p) => p.hasError).firstOrNull;
    final loaded = [
      for (final p in pages)
        if (p.value != null) ...p.value!.items,
    ];
    final first = pages.first.value;
    final more = pages.last.value?.hasMore ?? false;
    final loadingMore = pages.any((p) => p.isLoading);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: ContentWidth.list),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(Gap.md),
              child: Wrap(
                spacing: Gap.md,
                runSpacing: Gap.md,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: 200,
                    child: AppSelectField<TranslatableEntity>(
                      value: _entity,
                      label: 'Kind',
                      options: [
                        for (final e in TranslatableEntity.values)
                          SelectOption(e, e.label),
                      ],
                      onChanged: (e) => setState(() {
                        _entity = e;
                        _property = e.properties.first;
                        _pages = 1;
                      }),
                    ),
                  ),
                  SizedBox(
                    width: 200,
                    child: AppSelectField<String>(
                      key: ValueKey(_entity),
                      value: _property,
                      label: 'Text',
                      options: [
                        for (final p in _entity.properties)
                          SelectOption(p, propertyLabel(p)),
                      ],
                      onChanged: (p) => setState(() {
                        _property = p;
                        _pages = 1;
                      }),
                    ),
                  ),
                  SizedBox(
                    width: 200,
                    child: AppTextField(
                      controller: _id,
                      label: 'Open by ${_entity.label.toLowerCase()} id',
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.go,
                      suffix: IconButton(
                        tooltip: 'Open',
                        icon: const Icon(Icons.arrow_forward_rounded),
                        onPressed: () {
                          final id = int.tryParse(_id.text.trim());
                          if (id != null && id > 0) _open(id);
                        },
                      ),
                      onFieldSubmitted: (v) {
                        final id = int.tryParse(v.trim());
                        if (id != null && id > 0) _open(id);
                      },
                    ),
                  ),
                ],
              ),
            ),
            if (first != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Gap.md),
                child: Text(
                  '${first.totalCount} still to translate',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            Expanded(
              child: firstError != null && loaded.isEmpty
                  ? ErrorState(
                      error: firstError.error!,
                      onRetry: () =>
                          ref.invalidate(missingTranslationsProvider),
                    )
                  : first == null
                  ? const ListSkeleton()
                  : loaded.isEmpty
                  ? const EmptyState(
                      message: 'Nothing left to translate here',
                      icon: Icons.check_circle_outline,
                    )
                  : RefreshIndicator(
                      onRefresh: () async =>
                          ref.invalidate(missingTranslationsProvider),
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(
                          Gap.md,
                          Gap.sm,
                          Gap.md,
                          Gap.xl,
                        ),
                        itemCount: loaded.length + 1,
                        itemBuilder: (_, i) {
                          if (i == loaded.length) {
                            if (loadingMore) {
                              return const Padding(
                                padding: EdgeInsets.all(Gap.md),
                                child: Center(
                                  child: CircularProgressIndicator(),
                                ),
                              );
                            }
                            return more
                                ? TextButton(
                                    onPressed: () => setState(() => _pages++),
                                    child: const Text('Load more'),
                                  )
                                : const SizedBox.shrink();
                          }
                          final m = loaded[i];
                          return Card(
                            margin: const EdgeInsets.only(bottom: Gap.sm),
                            child: ListTile(
                              title: Text(m.label),
                              subtitle: Text(
                                m.defaultValue ?? '',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () => _open(m.entityId),
                            ),
                          );
                        },
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
