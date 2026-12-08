import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/ui/forms/forms.dart';
import '../../../../core/ui/forms/unsaved_changes.dart';
import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/address_settings.dart';
import '../providers/address_settings_providers.dart';

/// Edits which address fields customers and admins fill in, and how many
/// addresses a customer can keep. Shown inside the shell, which provides the
/// app bar.
class AddressSettingsScreen extends ConsumerWidget {
  const AddressSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(addressSettingsProvider)
      .when(
        loading: () => const FormSkeleton(),
        error: (e, _) => ErrorState(
          error: e,
          onRetry: () => ref.invalidate(addressSettingsProvider),
        ),
        data: (s) => _SettingsForm(s),
      );
}

class _SettingsForm extends ConsumerStatefulWidget {
  const _SettingsForm(this.loaded);
  final AddressSettings loaded;

  @override
  ConsumerState<_SettingsForm> createState() => _SettingsFormState();
}

class _SettingsFormState extends ConsumerState<_SettingsForm>
    with FormSubmitMixin<_SettingsForm> {
  @override
  String get fallbackLocation => '/address-settings';

  @override
  Iterable<String> get serverFieldKeys => const ['addressMaxPerCustomer'];

  late AddressSettings _s = widget.loaded;
  late final _max = TextEditingController(
    text: '${widget.loaded.addressMaxPerCustomer}',
  );

  @override
  void dispose() {
    _max.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    await submit<AddressSettings>(
      () => ref.read(saveAddressSettingsUseCaseProvider)(
        _s.copyWith(addressMaxPerCustomer: int.parse(_max.text.trim())),
      ),
      leaveOnSuccess: false,
      successMessage: 'Address settings saved',
      onSuccess: (saved) {
        setState(() {
          _s = saved;
          _max.text = '${saved.addressMaxPerCustomer}';
        });
        // The address forms read them too.
        ref.invalidate(addressFormSettingsProvider);
      },
    );
  }

  void _set(AddressSettings next) {
    setState(() => _s = next);
    markDirty();
  }

  Widget _switch(
    String label,
    bool value,
    AddressSettings Function(bool v) apply, {
    String? description,
    bool enabled = true,
  }) => SwitchField(
    label: label,
    description: description,
    value: value,
    onChanged: saving || !enabled ? null : (v) => _set(apply(v)),
  );

  /// An "enabled" switch and its "required" switch. Required is off and
  /// locked while the field is hidden: a hidden field is never required.
  List<Widget> _pair({
    required String field,
    required bool shown,
    required bool required,
    required AddressSettings Function(bool v) applyShown,
    required AddressSettings Function(bool v) applyRequired,
  }) => [
    _switch(
      'Show $field',
      shown,
      applyShown,
      description: 'Hidden fields are not saved',
    ),
    _switch(
      'Require $field',
      shown && required,
      applyRequired,
      enabled: shown,
      description: shown ? null : 'Show the field first',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final s = _s;
    // Not a ListView: fields scrolled out of view must still be validated.
    final form = SingleChildScrollView(
      padding: const EdgeInsets.all(Gap.md),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: ContentWidth.form),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FormSection(
                title: 'Address fields',
                description:
                    'Apply to the storefront app and to the address forms '
                    'in this app, from the next request.',
                children: [
                  ..._pair(
                    field: 'email',
                    shown: s.addressEmailEnabled,
                    required: s.addressEmailRequired,
                    applyShown: (v) => s.copyWith(
                      addressEmailEnabled: v,
                      addressEmailRequired: v && s.addressEmailRequired,
                    ),
                    applyRequired: (v) => s.copyWith(addressEmailRequired: v),
                  ),
                  ..._pair(
                    field: 'phone',
                    shown: s.addressPhoneEnabled,
                    required: s.addressPhoneRequired,
                    applyShown: (v) => s.copyWith(
                      addressPhoneEnabled: v,
                      addressPhoneRequired: v && s.addressPhoneRequired,
                    ),
                    applyRequired: (v) => s.copyWith(addressPhoneRequired: v),
                  ),
                  ..._pair(
                    field: 'zip code',
                    shown: s.addressZipEnabled,
                    required: s.addressZipRequired,
                    applyShown: (v) => s.copyWith(
                      addressZipEnabled: v,
                      addressZipRequired: v && s.addressZipRequired,
                    ),
                    applyRequired: (v) => s.copyWith(addressZipRequired: v),
                  ),
                  _switch(
                    'Require street address',
                    s.addressStreetRequired,
                    (v) => s.copyWith(addressStreetRequired: v),
                  ),
                  _switch(
                    'Show country',
                    s.addressCountryEnabled,
                    (v) => s.copyWith(addressCountryEnabled: v),
                    description: "In the storefront app's address form",
                  ),
                ],
              ),
              FormSection(
                title: 'Address book',
                children: [
                  IntField(
                    controller: _max,
                    label: 'Addresses per customer',
                    required: true,
                    min: AddressSettings.minPerCustomer,
                    max: AddressSettings.maxPerCustomer,
                    message:
                        'A whole number from ${AddressSettings.minPerCustomer} '
                        'to ${AddressSettings.maxPerCustomer}',
                    helper: 'Lowering it keeps existing addresses and only blocks new ones',
                    serverError: fieldError('addressMaxPerCustomer'),
                    onChanged: (_) => clearFieldError('addressMaxPerCustomer'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    final unsaved = ref.watch(unsavedChangesProvider.notifier);
    if (ref.read(unsavedChangesProvider) != dirty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unsaved.state = dirty;
      });
    }
    return UnsavedChangesGuard(
      dirty: dirty,
      onLeave: () => context.go('/'),
      child: Form(
        key: formKey,
        onChanged: markDirty,
        child: Column(
          children: [
            Expanded(child: form),
            Padding(
              padding: const EdgeInsets.all(Gap.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Next to the button, so a failed save is always in view.
                  if (failure != null) FailureBanner(failure!),
                  SubmitButton(
                    label: 'Save',
                    busy: saving,
                    onPressed: _save,
                    expand: true,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
