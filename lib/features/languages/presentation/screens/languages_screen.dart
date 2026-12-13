import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/result.dart';
import '../../../../core/ui/run_action.dart';
import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/language.dart';
import '../providers/languages_providers.dart';
import '../../../../core/ui/forms/forms.dart';

/// Asks before the default changes: nothing is rewritten, but every
/// language falls back to the existing text.
Future<bool> confirmMakeDefault(BuildContext context, Language l) =>
    confirmDialog(
      context,
      title: 'Make ${l.name} the default?',
      message:
          'Changing the default does not rewrite anything. Existing product, '
          'category and other text stays as stored and is still what every '
          'language falls back to. Change it only when setting the store up, '
          'or once the content itself is in ${l.name}.',
      confirm: 'Make default',
    );

/// Deletes [l]. Asks again, naming what is lost, when the server says it
/// still has translations. True when it was deleted.
Future<bool> deleteLanguage(
  BuildContext context,
  WidgetRef ref,
  Language l,
) async {
  final repo = ref.read(languagesRepositoryProvider);
  if (!await confirmDialog(
    context,
    title: 'Delete ${l.name}?',
    message: 'The language is removed from the store.',
    confirm: 'Delete',
    destructive: true,
  )) {
    return false;
  }
  var r = await repo.delete(l.languageId);
  if (!context.mounted) return false;
  if (r case Err(:final failure)
      when failure.code == 'LANGUAGE_HAS_TRANSLATIONS') {
    final ok = await confirmDialog(
      context,
      title: 'Delete its translations too?',
      message:
          '${failure.details.isEmpty ? failure.message : failure.details.join('\n')}'
          '\n\nThis cannot be undone. Deactivating keeps them.',
      confirm: 'Delete with translations',
      destructive: true,
    );
    if (!ok || !context.mounted) return false;
    r = await repo.delete(l.languageId, withTranslations: true);
    if (!context.mounted) return false;
  }
  switch (r) {
    case Ok():
      AppToast.success(context, 'Language deleted');
      invalidateLanguages(ref, l.languageId);
      return true;
    case Err(:final failure):
      AppToast.error(context, [failure.message, ...failure.details].join('\n'));
      return false;
  }
}

/// Switches a language on or off. True when it changed.
Future<bool> setLanguageActive(
  BuildContext context,
  WidgetRef ref,
  Language l,
  bool active,
) async {
  final ok = await runAction(
    context,
    ref.read(languagesRepositoryProvider).setActive(l.languageId, active),
    success: active ? '${l.name} is on' : '${l.name} is off',
  );
  if (ok) invalidateLanguages(ref, l.languageId);
  return ok;
}

/// Makes [l] the default after confirming. True when it changed.
Future<bool> setLanguageDefault(
  BuildContext context,
  WidgetRef ref,
  Language l,
) async {
  if (!await confirmMakeDefault(context, l) || !context.mounted) return false;
  final ok = await runAction(
    context,
    ref.read(languagesRepositoryProvider).makeDefault(l.languageId),
    success: '${l.name} is now the default',
  );
  if (ok) invalidateLanguages(ref);
  return ok;
}

/// The store's languages, with translation progress. Shown inside the shell.
class LanguagesScreen extends ConsumerStatefulWidget {
  const LanguagesScreen({super.key});

  @override
  ConsumerState<LanguagesScreen> createState() => _LanguagesScreenState();
}

class _LanguagesScreenState extends ConsumerState<LanguagesScreen> {
  String _search = '';
  bool? _active;

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(languagesProvider);
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/languages/new'),
        icon: const Icon(Icons.add),
        label: const Text('New language'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: ContentWidth.list),
          child: async.when(
            skipLoadingOnReload: true,
            loading: () => const ListSkeleton(),
            error: (e, _) => ErrorState(
              error: e,
              onRetry: () => ref.invalidate(languagesProvider),
            ),
            data: _body,
          ),
        ),
      ),
    );
  }

  Widget _body(List<Language> all) {
    if (all.isEmpty) {
      return const EmptyState(
        message: 'No languages yet. Add one to translate the app.',
        icon: Icons.translate,
      );
    }
    final q = _search.trim().toLowerCase();
    final shown = [
      for (final l in all)
        if ((_active == null || l.isActive == _active) &&
            (q.isEmpty ||
                l.name.toLowerCase().contains(q) ||
                l.nativeName.toLowerCase().contains(q) ||
                l.languageCode.contains(q)))
          l,
    ];
    final on = all.where((l) => l.isActive).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Gap.md, Gap.md, Gap.md, 0),
          child: AppSearchField(
            hint: 'Search by name or code',
            onChanged: (v) => setState(() => _search = v),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(Gap.md, Gap.md, Gap.md, 0),
          child: Wrap(
            spacing: Gap.sm,
            runSpacing: Gap.sm,
            children: [
              ChoiceChip(
                label: Text('All ${all.length}'),
                selected: _active == null,
                onSelected: (_) => setState(() => _active = null),
              ),
              ChoiceChip(
                label: Text('Active $on'),
                selected: _active == true,
                onSelected: (_) => setState(() => _active = true),
              ),
              ChoiceChip(
                label: Text('Inactive ${all.length - on}'),
                selected: _active == false,
                onSelected: (_) => setState(() => _active = false),
              ),
            ],
          ),
        ),
        Expanded(
          child: shown.isEmpty
              ? const EmptyState(
                  message: 'No languages match',
                  icon: Icons.search_off_rounded,
                )
              : RefreshIndicator(
                  onRefresh: () => ref.refresh(languagesProvider.future),
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      Gap.md,
                      Gap.md,
                      Gap.md,
                      96,
                    ),
                    itemCount: shown.length,
                    separatorBuilder: (_, _) => const SizedBox(height: Gap.sm),
                    itemBuilder: (_, i) => LanguageRow(shown[i]),
                  ),
                ),
        ),
      ],
    );
  }
}

/// "N of M labels translated" or what is missing, for the row subtitle.
String languageProgress(Language l) {
  if (l.isDefault) return '${l.resourceCount} labels';
  if (l.missingResourceCount == 0) return 'All labels translated';
  return '${l.missingResourceCount} labels missing';
}

class LanguageRow extends ConsumerStatefulWidget {
  const LanguageRow(this.language, {super.key});
  final Language language;

  @override
  ConsumerState<LanguageRow> createState() => _LanguageRowState();
}

class _LanguageRowState extends ConsumerState<LanguageRow> {
  bool _busy = false;

  Future<void> _run(Future<bool> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    await action();
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.language;
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(Radii.md),
        onTap: () => context.push('/languages/${l.languageId}/translations'),
        child: Padding(
          padding: const EdgeInsets.all(Gap.md),
          child: Row(
            children: [
              CircleAvatar(
                child: Text(l.languageCode.split('-').first.toUpperCase()),
              ),
              const SizedBox(width: Gap.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: Gap.sm,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          l.name == l.nativeName
                              ? l.name
                              : '${l.name} · ${l.nativeName}',
                          style: theme.textTheme.titleSmall,
                        ),
                        if (l.isDefault)
                          const StatusBadge('Default', tone: BadgeTone.info),
                        if (l.isRtl) const StatusBadge('RTL'),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${l.languageCode} · ${languageProgress(l)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: !l.isDefault && l.missingResourceCount > 0
                            ? theme.colorScheme.error
                            : null,
                      ),
                    ),
                  ],
                ),
              ),
              Switch(
                value: l.isActive,
                onChanged: l.isDefault || _busy
                    ? null
                    : (v) => _run(() => setLanguageActive(context, ref, l, v)),
              ),
              PopupMenuButton<String>(
                tooltip: 'More',
                onSelected: (v) {
                  switch (v) {
                    case 'edit':
                      context.push('/languages/${l.languageId}/edit');
                    case 'translate':
                      context.push('/languages/${l.languageId}/translations');
                    case 'default':
                      _run(() => setLanguageDefault(context, ref, l));
                    case 'delete':
                      _run(() => deleteLanguage(context, ref, l));
                  }
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: 'translate',
                    child: Text('Translations'),
                  ),
                  const PopupMenuItem(value: 'edit', child: Text('Edit')),
                  if (!l.isDefault)
                    PopupMenuItem(
                      value: 'default',
                      enabled: l.isActive,
                      child: const Text('Make default'),
                    ),
                  if (!l.isDefault)
                    PopupMenuItem(
                      value: 'delete',
                      enabled: !l.isActive,
                      child: const Text('Delete'),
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
