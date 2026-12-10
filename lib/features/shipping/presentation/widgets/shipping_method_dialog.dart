import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/ui/forms/forms.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/shipping_method.dart';
import '../../domain/usecases/shipping_use_cases.dart';
import '../providers/shipping_providers.dart';
import 'charge_field.dart';
import 'method_actions.dart';

/// Adds a shipping method, or edits [method] (all but its charge). Returns the
/// saved method.
Future<ShippingMethod?> showShippingMethodDialog(
  BuildContext context, {
  ShippingMethod? method,
}) => showDialog<ShippingMethod>(
  context: context,
  builder: (_) => _ShippingMethodDialog(method: method),
);

class _ShippingMethodDialog extends ConsumerStatefulWidget {
  const _ShippingMethodDialog({this.method});
  final ShippingMethod? method;

  @override
  ConsumerState<_ShippingMethodDialog> createState() =>
      _ShippingMethodDialogState();
}

class _ShippingMethodDialogState extends ConsumerState<_ShippingMethodDialog>
    with FormSubmitMixin<_ShippingMethodDialog> {
  late final _name = TextEditingController(text: widget.method?.name);
  late final _description = TextEditingController(
    text: widget.method?.description,
  );
  late final _order = TextEditingController(
    text: '${widget.method?.displayOrder ?? 0}',
  );
  final _charge = TextEditingController();
  late bool _active = widget.method?.active ?? true;

  @override
  String get fallbackLocation => '/shipping';

  @override
  Iterable<String> get serverFieldKeys => const [
    'name',
    'description',
    'displayOrder',
    'charge',
  ];

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _order.dispose();
    _charge.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final method = widget.method;
    if (method != null &&
        method.active &&
        !_active &&
        !await confirmDeactivate(context, method)) {
      return;
    }
    if (!mounted) return;
    await submit<ShippingMethod>(
      () {
        final input = ShippingMethodInput(
          name: _name.text,
          description: _description.text,
          displayOrder: int.tryParse(_order.text.trim()) ?? 0,
          active: _active,
        );
        return ref.read(saveShippingMethodUseCaseProvider)(
          method == null
              ? SaveShippingMethodParams.create(
                  input,
                  double.parse(_charge.text.trim()),
                )
              : SaveShippingMethodParams.update(method.shippingMethodId, input),
        );
      },
      successMessage: method == null ? 'Method added' : 'Method saved',
      leaveOnSuccess: false,
      onSuccess: (m) {
        invalidateShipping(ref);
        Navigator.pop(context, m);
      },
    );
  }

  @override
  Widget build(BuildContext context) => UnsavedChangesGuard(
    dirty: dirty,
    onLeave: () => Navigator.pop(context),
    child: AlertDialog(
      title: Text(
        widget.method == null ? 'Add shipping method' : 'Edit method',
      ),
      scrollable: true,
      content: SizedBox(
        width: 440,
        child: Form(
          key: formKey,
          onChanged: markDirty,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (failure != null) FailureBanner(failure!),
              AppTextField(
                controller: _name,
                label: 'Name',
                required: true,
                maxLength: 200,
                hint: 'Home delivery',
                enabled: !saving,
                serverError: fieldError('name'),
              ),
              if (widget.method == null) ...[
                const SizedBox(height: 8),
                ChargeField(
                  controller: _charge,
                  label: 'Charge',
                  enabled: !saving,
                  serverError: fieldError('charge'),
                ),
              ],
              const SizedBox(height: 8),
              AppTextField(
                controller: _description,
                label: 'Description',
                maxLength: 1000,
                maxLines: 3,
                hint: '2 to 4 days',
                enabled: !saving,
                serverError: fieldError('description'),
              ),
              const SizedBox(height: 8),
              IntField(
                controller: _order,
                label: 'Display order',
                helper: 'Lower numbers are shown first.',
                min: 0,
                serverError: fieldError('displayOrder'),
              ),
              const SizedBox(height: 12),
              SwitchField(
                label: 'Active',
                description: 'While inactive, customers in its districts cannot check out.',
                value: _active,
                onChanged: saving
                    ? null
                    : (v) {
                        setState(() => _active = v);
                        markDirty();
                      },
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
        SubmitButton(label: 'Save', busy: saving, onPressed: _save),
      ],
    ),
  );
}
