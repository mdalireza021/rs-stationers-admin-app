import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/ui/forms/forms.dart';
import '../../../../core/ui/forms/unsaved_changes.dart';
import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/store_settings.dart';
import '../providers/settings_providers.dart';

/// Edits the checkout rules: minimum order, free delivery, guest checkout and
/// the cash on delivery fee. Shown inside the shell, which provides the app
/// bar.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(settingsDetailProvider)
      .when(
        loading: () => const FormSkeleton(),
        error: (e, _) => ErrorState(
          error: e,
          onRetry: () => ref.invalidate(settingsDetailProvider),
        ),
        data: (s) => _SettingsForm(s),
      );
}

/// `300`, not `300.0`.
String _amount(double v) =>
    v == v.roundToDouble() ? v.toInt().toString() : v.toString();

class _SettingsForm extends ConsumerStatefulWidget {
  const _SettingsForm(this.loaded);
  final StoreSettings loaded;

  @override
  ConsumerState<_SettingsForm> createState() => _SettingsFormState();
}

class _SettingsFormState extends ConsumerState<_SettingsForm>
    with FormSubmitMixin<_SettingsForm> {
  @override
  String get fallbackLocation => '/settings';

  @override
  Iterable<String> get serverFieldKeys => const [
    'orderMinimumSubtotal',
    'freeShippingOverAmount',
    'anonymousCheckoutAllowed',
    'codAdditionalFee',
  ];

  late final _minimum = TextEditingController();
  late final _freeOver = TextEditingController();
  late final _codFee = TextEditingController();
  late bool _freeShipping;
  late bool _guest;

  @override
  void initState() {
    super.initState();
    _load(widget.loaded);
  }

  void _load(StoreSettings s) {
    _minimum.text = _amount(s.orderMinimumSubtotal);
    final over = s.freeShippingOverAmount;
    _freeShipping = over != null;
    // Kept when switched off, so switching back on restores it.
    if (over != null) _freeOver.text = _amount(over);
    _guest = s.anonymousCheckoutAllowed;
    _codFee.text = _amount(s.codAdditionalFee);
  }

  @override
  void dispose() {
    _minimum.dispose();
    _freeOver.dispose();
    _codFee.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    await submit<StoreSettings>(
      () => ref.read(saveStoreSettingsUseCaseProvider)(
        StoreSettings(
          orderMinimumSubtotal: double.parse(_minimum.text.trim()),
          // Off is null: an amount of 0 would make every delivery free.
          freeShippingOverAmount: _freeShipping
              ? double.parse(_freeOver.text.trim())
              : null,
          anonymousCheckoutAllowed: _guest,
          codAdditionalFee: double.parse(_codFee.text.trim()),
        ),
      ),
      leaveOnSuccess: false,
      successMessage: 'Store settings saved',
      onSuccess: (saved) => setState(() => _load(saved)),
    );
  }

  Widget _money(
    String label,
    TextEditingController controller,
    String key,
    String helper,
  ) => MoneyField(
    controller: controller,
    label: label,
    required: true,
    enabled: !saving,
    min: StoreSettings.minAmount,
    max: StoreSettings.maxAmount,
    maxDecimals: 2,
    helper: helper,
    serverError: fieldError(key),
    onChanged: (_) => clearFieldError(key),
  );

  Widget _switch(
    String label,
    bool value,
    ValueChanged<bool> apply, {
    String? description,
  }) => SwitchField(
    label: label,
    description: description,
    value: value,
    onChanged: saving
        ? null
        : (v) {
            setState(() => apply(v));
            markDirty();
          },
  );

  @override
  Widget build(BuildContext context) {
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
                title: 'Order',
                description: 'Apply to the storefront from the next request.',
                children: [
                  _money(
                    'Minimum order (tk)',
                    _minimum,
                    'orderMinimumSubtotal',
                    'The cart blocks checkout below it. 0 = no minimum',
                  ),
                  _money(
                    'Cash on delivery fee (tk)',
                    _codFee,
                    'codAdditionalFee',
                    'Added to the order total. 0 = no fee',
                  ),
                ],
              ),
              FormSection(
                title: 'Delivery',
                children: [
                  _switch(
                    'Free delivery over an amount',
                    _freeShipping,
                    (v) {
                      _freeShipping = v;
                      clearFieldError('freeShippingOverAmount');
                    },
                    description: _freeShipping
                        ? null
                        : 'Every order pays for delivery',
                  ),
                  if (_freeShipping)
                    _money(
                      'Amount (tk)',
                      _freeOver,
                      'freeShippingOverAmount',
                      'Free from this subtotal, after discounts. '
                          '0 makes every delivery free',
                    ),
                ],
              ),
              FormSection(
                title: 'Checkout',
                children: [
                  _switch(
                    'Allow guest checkout',
                    _guest,
                    (v) => _guest = v,
                    description: _guest
                        ? 'Customers can order without an account'
                        : 'Guests are asked to sign in at checkout',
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
