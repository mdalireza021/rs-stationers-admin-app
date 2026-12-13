import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/ui/forms/forms.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/language.dart';
import '../providers/languages_providers.dart';

// The same rules as the server, which has the last word.
final _code = RegExp(r'^[a-z]{2,3}(-[a-z0-9]{2,8})?$');
final _locale = RegExp(r'^[A-Za-z0-9]+(-[A-Za-z0-9]+)*$');

/// Creates a language ([id] null) or edits one.
class LanguageFormScreen extends ConsumerWidget {
  const LanguageFormScreen({super.key, this.id});
  final int? id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = this.id;
    if (id == null) return const _LanguageForm();
    Widget shell(Widget body) => Scaffold(
      appBar: AppBar(title: const Text('Edit language')),
      body: body,
    );
    return ref
        .watch(languageProvider(id))
        .when(
          skipLoadingOnReload: true,
          loading: () => shell(const FormSkeleton()),
          error: (e, _) => shell(
            ErrorState(
              error: e,
              onRetry: () => ref.invalidate(languageProvider(id)),
            ),
          ),
          data: (l) => _LanguageForm(key: ValueKey(l.languageId), existing: l),
        );
  }
}

class _LanguageForm extends ConsumerStatefulWidget {
  const _LanguageForm({super.key, this.existing});
  final Language? existing;

  @override
  ConsumerState<_LanguageForm> createState() => _LanguageFormState();
}

class _LanguageFormState extends ConsumerState<_LanguageForm>
    with FormSubmitMixin<_LanguageForm> {
  Language? get _old => widget.existing;
  bool get _editing => _old != null;

  late final _name = TextEditingController(text: _old?.name);
  late final _native = TextEditingController(text: _old?.nativeName);
  late final _codeCtl = TextEditingController(text: _old?.languageCode);
  late final _localeCtl = TextEditingController(text: _old?.locale);
  late final _flag = TextEditingController(text: _old?.flagImageFileName);
  late final _order = TextEditingController(
    text: (_old?.displayOrder ?? 0).toString(),
  );
  late bool _rtl = _old?.isRtl ?? false;
  bool _active = false;

  @override
  String get fallbackLocation => '/languages';

  @override
  Iterable<String> get serverFieldKeys => const [
    'name',
    'nativeName',
    'languageCode',
    'locale',
    'flagImageFileName',
    'displayOrder',
  ];

  @override
  void dispose() {
    for (final c in [_name, _native, _codeCtl, _localeCtl, _flag, _order]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _text(TextEditingController c) {
    final t = c.text.trim();
    return t.isEmpty ? null : t;
  }

  Future<void> _save() async {
    final repo = ref.read(languagesRepositoryProvider);
    final draft = LanguageDraft(
      name: _name.text.trim(),
      languageCode: _codeCtl.text.trim(),
      nativeName: _text(_native),
      locale: _text(_localeCtl),
      flagImageFileName: _text(_flag),
      isRtl: _rtl,
      isActive: _active,
      displayOrder: int.tryParse(_order.text.trim()) ?? 0,
    );
    if (!_editing) {
      await submit<Language>(
        () => repo.create(draft),
        successMessage: 'Language created',
        onSuccess: (_) => invalidateLanguages(ref),
      );
      return;
    }
    final changes = draft.changesFrom(_old!);
    if (changes.isEmpty) {
      AppToast.info(context, 'Nothing was changed');
      leave(force: true);
      return;
    }
    await submit<Language>(
      () => repo.update(_old!.languageId, changes),
      successMessage: 'Language saved',
      onSuccess: (l) => invalidateLanguages(ref, l.languageId),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppFormScaffold(
      section: 'Languages',
      title: _editing ? _old!.name : 'New language',
      formKey: formKey,
      saving: saving,
      dirty: dirty,
      failure: failure,
      onChanged: markDirty,
      saveLabel: _editing ? 'Save changes' : 'Create language',
      onSave: _save,
      onLeave: leave,
      children: [
        FormSection(
          title: 'Language',
          children: [
            AppTextField(
              controller: _name,
              label: 'Name',
              required: true,
              maxLength: 100,
              helper: 'In English, e.g. Bengali',
              serverError: fieldError('name'),
              onChanged: (_) => clearFieldError('name'),
            ),
            AppTextField(
              controller: _native,
              label: 'Native name',
              maxLength: 100,
              helper: 'In the language itself. Blank uses the name',
              serverError: fieldError('nativeName'),
              onChanged: (_) => clearFieldError('nativeName'),
            ),
            AppTextField(
              controller: _codeCtl,
              label: 'Language code',
              required: true,
              maxLength: 12,
              autocorrect: false,
              enabled: !_editing,
              helper: _editing
                  ? 'The code cannot be changed'
                  : 'Like en, bn or pt-br',
              serverError: fieldError('languageCode'),
              onChanged: (_) => clearFieldError('languageCode'),
              validator: (v) => _code.hasMatch((v ?? '').trim().toLowerCase())
                  ? null
                  : 'Use a code like en, bn or pt-br',
            ),
            AppTextField(
              controller: _localeCtl,
              label: 'Locale',
              maxLength: 35,
              autocorrect: false,
              helper: 'For dates and numbers, e.g. bn-BD. Blank uses the code',
              serverError: fieldError('locale'),
              onChanged: (_) => clearFieldError('locale'),
              validator: (v) {
                final t = (v ?? '').trim();
                if (t.isEmpty || _locale.hasMatch(t)) return null;
                return 'Use a locale like bn-BD';
              },
            ),
            AppTextField(
              controller: _flag,
              label: 'Flag file name',
              maxLength: 200,
              autocorrect: false,
              helper: 'The file the app shows as the flag, e.g. bn.png',
              serverError: fieldError('flagImageFileName'),
              onChanged: (_) => clearFieldError('flagImageFileName'),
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
          title: 'Behaviour',
          columns: 1,
          children: [
            SwitchField(
              label: 'Right to left',
              description: 'For scripts such as Arabic and Urdu',
              value: _rtl,
              onChanged: (v) {
                setState(() => _rtl = v);
                markDirty();
              },
            ),
            if (!_editing)
              SwitchField(
                label: 'Active',
                description:
                    'Off keeps it hidden from customers until it is translated',
                value: _active,
                onChanged: (v) {
                  setState(() => _active = v);
                  markDirty();
                },
              ),
          ],
        ),
      ],
    );
  }
}
