import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/ui/forms/forms.dart';
import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/language.dart';
import '../providers/languages_providers.dart';

const _textMax = 100000;

/// The text of one product, category or other item in one language, beside
/// the original. Only edited properties are sent; an emptied one is removed.
class EntityTranslationScreen extends ConsumerWidget {
  const EntityTranslationScreen({super.key, required this.keyOf});
  final TranslationKey keyOf;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final language = ref.watch(languageProvider(keyOf.languageId));
    final async = ref.watch(entityTranslationProvider(keyOf));
    Widget shell(Widget body) => Scaffold(
      appBar: AppBar(title: Text('${keyOf.entity.label} ${keyOf.entityId}')),
      body: body,
    );
    final failed = language.error ?? async.error;
    if (failed != null) {
      return shell(
        ErrorState(
          error: failed,
          onRetry: () {
            ref.invalidate(languageProvider(keyOf.languageId));
            ref.invalidate(entityTranslationProvider(keyOf));
          },
        ),
      );
    }
    final l = language.value;
    final t = async.value;
    if (l == null || t == null) return shell(const FormSkeleton());
    if (l.isDefault) {
      return shell(
        const EmptyState(
          message:
              'The default language holds the original text. Edit it on the '
              'item itself.',
          icon: Icons.info_outline,
        ),
      );
    }
    return _TranslationForm(
      key: ValueKey(keyOf),
      keyOf: keyOf,
      language: l,
      translation: t,
    );
  }
}

class _TranslationForm extends ConsumerStatefulWidget {
  const _TranslationForm({
    super.key,
    required this.keyOf,
    required this.language,
    required this.translation,
  });
  final TranslationKey keyOf;
  final Language language;
  final EntityTranslation translation;

  @override
  ConsumerState<_TranslationForm> createState() => _TranslationFormState();
}

class _TranslationFormState extends ConsumerState<_TranslationForm>
    with FormSubmitMixin<_TranslationForm> {
  late final Map<String, TextEditingController> _controllers = {
    for (final p in widget.translation.properties)
      p.property: TextEditingController(text: p.value),
  };

  @override
  String get fallbackLocation =>
      '/languages/${widget.language.languageId}/translations';

  @override
  Iterable<String> get serverFieldKeys => _controllers.keys;

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  /// Properties whose text differs from what is saved; empty means remove.
  Map<String, String?> _changes() => {
    for (final p in widget.translation.properties)
      if (_controllers[p.property]!.text.trim() != (p.value ?? ''))
        p.property: _controllers[p.property]!.text.trim().isEmpty
            ? null
            : _controllers[p.property]!.text.trim(),
  };

  Future<void> _save() async {
    final changes = _changes();
    if (changes.isEmpty) {
      AppToast.info(context, 'Nothing was changed');
      leave(force: true);
      return;
    }
    await submit<EntityTranslation>(
      () => ref
          .read(languagesRepositoryProvider)
          .saveTranslation(widget.keyOf, changes),
      successMessage: 'Translation saved',
      onSuccess: (_) {
        ref.invalidate(entityTranslationProvider(widget.keyOf));
        ref.invalidate(missingTranslationsProvider);
        invalidateLanguages(ref, widget.language.languageId);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final key = widget.keyOf;
    return AppFormScaffold(
      section: '${widget.language.name} translations',
      title: '${key.entity.label} ${key.entityId}',
      formKey: formKey,
      saving: saving,
      dirty: dirty,
      failure: failure,
      onChanged: markDirty,
      saveLabel: 'Save translation',
      onSave: _save,
      onLeave: leave,
      children: [
        for (final p in widget.translation.properties)
          FormSection(
            title: propertyLabel(p.property),
            columns: 1,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Original', style: theme.textTheme.labelSmall),
                  const SizedBox(height: Gap.xs),
                  SelectableText(
                    (p.defaultValue ?? '').isEmpty
                        ? 'No original text'
                        : p.defaultValue!,
                  ),
                ],
              ),
              AppTextField(
                controller: _controllers[p.property]!,
                label: 'In ${widget.language.name}',
                maxLength: _textMax,
                minLines: 1,
                maxLines: 8,
                helper: 'Leave empty to show the original',
                serverError: fieldError(p.property),
                onChanged: (_) => clearFieldError(p.property),
              ),
            ],
          ),
      ],
    );
  }
}
