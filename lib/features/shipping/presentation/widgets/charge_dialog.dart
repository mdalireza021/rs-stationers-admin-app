import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/forms/forms.dart';
import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/usecases/shipping_use_cases.dart';
import '../providers/shipping_providers.dart';
import 'charge_field.dart';
import 'charge_format.dart';

/// Changes the charge of one method. It sends the version it shows, so a
/// change made meanwhile by someone else is not overwritten: the new charge is
/// then loaded and the admin decides again.
Future<void> showChangeChargeDialog(
  BuildContext context, {
  required int methodId,
}) => showDialog<void>(
  context: context,
  builder: (_) => _ChangeChargeDialog(methodId),
);

class _ChangeChargeDialog extends ConsumerStatefulWidget {
  const _ChangeChargeDialog(this.methodId);
  final int methodId;

  @override
  ConsumerState<_ChangeChargeDialog> createState() =>
      _ChangeChargeDialogState();
}

class _ChangeChargeDialogState extends ConsumerState<_ChangeChargeDialog>
    with FormSubmitMixin<_ChangeChargeDialog> {
  final _charge = TextEditingController();

  @override
  String get fallbackLocation => '/shipping';

  @override
  Iterable<String> get serverFieldKeys => const ['charge'];

  @override
  void dispose() {
    _charge.dispose();
    super.dispose();
  }

  Future<void> _save(int shownVersion) async {
    await submit<void>(
      () => ref.read(changeChargeUseCaseProvider)(
        ChangeChargeParams(
          methodId: widget.methodId,
          charge: double.parse(_charge.text.trim()),
          expectedPriceVersion: shownVersion,
        ),
      ),
      successMessage: 'Charge saved',
      leaveOnSuccess: false,
      onSuccess: (_) {
        invalidateShipping(ref);
        Navigator.pop(context);
      },
    );
    // Refused: show what the method charges now.
    if (mounted && failure != null) invalidateShipping(ref);
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(shippingMethodProvider(widget.methodId));
    final method = async.isLoading || !async.hasValue
        ? null
        : async.requireValue;
    return UnsavedChangesGuard(
      dirty: dirty,
      onLeave: () => Navigator.pop(context),
      child: AlertDialog(
        title: const Text('Change charge'),
        scrollable: true,
        content: SizedBox(
          width: 420,
          child: Form(
            key: formKey,
            onChanged: markDirty,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (failure != null) FailureBanner(failure!),
                if (async.hasError && !async.isLoading)
                  TextButton.icon(
                    onPressed: () => invalidateShipping(ref),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Could not load the charge. Retry'),
                  ),
                Text(
                  method == null
                      ? 'Loading the current charge…'
                      : 'Now ${formatCharge(method.charge)} '
                            '(version ${method.priceVersion}). Placed orders '
                            'keep their charge; customers in checkout are asked '
                            'to confirm the new one.',
                ),
                const SizedBox(height: Gap.md),
                ChargeField(
                  controller: _charge,
                  label: 'New charge',
                  enabled: !saving,
                  serverError: fieldError('charge'),
                  onSubmitted: method == null
                      ? null
                      : () => _save(method.priceVersion),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: saving ? null : () => Navigator.maybePop(context),
            child: const Text('Cancel'),
          ),
          SubmitButton(
            label: 'Save',
            busy: saving,
            onPressed: method == null ? null : () => _save(method.priceVersion),
          ),
        ],
      ),
    );
  }
}
