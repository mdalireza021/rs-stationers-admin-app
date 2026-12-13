import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result.dart';
import '../../../../core/ui/forms/forms.dart';
import '../../../../core/ui/widgets.dart';
import '../../../addresses/domain/entities/address_settings.dart';
import '../../../addresses/presentation/providers/address_settings_providers.dart';
import '../../../addresses/presentation/widgets/address_form_fields.dart';
import '../../domain/entities/order_detail.dart';
import '../../domain/usecases/order_detail_use_cases.dart';
import '../providers/orders_providers.dart';

/// Edits an order's shipping and billing addresses.
class OrderAddressEditScreen extends ConsumerWidget {
  const OrderAddressEditScreen({super.key, required this.orderId});
  final int orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(addressFormSettingsProvider);
    final order = ref.watch(orderDetailProvider(orderId));
    Widget frame(Widget body) => Scaffold(
      appBar: AppBar(title: const Text('Edit addresses')),
      body: body,
    );
    if (settings.hasError || order.hasError) {
      return frame(
        ErrorState(
          error: settings.error ?? order.error!,
          onRetry: () {
            ref.invalidate(addressFormSettingsProvider);
            ref.invalidate(orderDetailProvider(orderId));
          },
        ),
      );
    }
    final s = settings.value;
    final o = order.value;
    if (s == null || o == null) return frame(const FormSkeleton());
    if (!o.editable || o.updatedAt == null) {
      return frame(
        const ErrorState(
          error: ConflictFailure(
            "This order's addresses can no longer be changed.",
          ),
        ),
      );
    }
    return _EditForm(order: o, settings: s);
  }
}

class _EditForm extends ConsumerStatefulWidget {
  const _EditForm({required this.order, required this.settings});

  /// Follows the provider: after a 409 the reloaded order (and its new
  /// `updatedAt`) arrives here while the edits stay.
  final OrderDetail order;
  final AddressSettings settings;

  @override
  ConsumerState<_EditForm> createState() => _EditFormState();
}

class _EditFormState extends ConsumerState<_EditForm>
    with FormSubmitMixin<_EditForm> {
  static const _ship = 'shippingAddress.';
  static const _bill = 'billingAddress.';

  late final _shipping = AddressFormController(
    widget.order.shippingAddress.toInput(),
  );
  late final _billing = AddressFormController(
    widget.order.billingAddress.toInput(),
  );
  late bool _same =
      widget.order.shippingAddress.toInput() ==
      widget.order.billingAddress.toInput();
  bool _recalculate = false;

  int get _orderId => widget.order.orderId;

  @override
  String get fallbackLocation => '/orders/$_orderId';

  @override
  Iterable<String> get serverFieldKeys => [
    for (final k in AddressFormController.fieldKeys) ...[
      '$_ship$k',
      '$_bill$k',
    ],
  ];

  @override
  void dispose() {
    _shipping.dispose();
    _billing.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final o = widget.order;
    final shipping = _shipping.build();
    final billing = _same ? shipping : _billing.build();
    // Send only what changed: an untouched address is left as it is, even
    // when it predates today's address rules.
    final shippingChanged = shipping != o.shippingAddress.toInput();
    final billingChanged = billing != o.billingAddress.toInput();
    if (!shippingChanged && !billingChanged && !_recalculate) {
      AppToast.info(context, 'Nothing changed');
      return;
    }
    await submit<void>(
      () async {
        final r = await ref.read(updateOrderAddressesUseCaseProvider)(
          UpdateOrderAddressesParams(
            _orderId,
            updatedAt: widget.order.updatedAt!,
            settings: widget.settings,
            shipping: shippingChanged ? shipping : null,
            billing: billingChanged ? billing : null,
            recalculateShipping: _recalculate,
          ),
        );
        if (r case Err(
          failure: ConflictFailure(:final message, :final details),
        )) {
          // Someone else changed the order: reload it, keep the edits.
          ref.invalidate(orderDetailProvider(_orderId));
          return Err(
            ConflictFailure(
              '$message The order was reloaded: check it and save again.',
              details,
            ),
          );
        }
        return r;
      },
      successMessage: 'Addresses saved',
      onSuccess: (_) => ref.invalidate(orderDetailProvider(_orderId)),
    );
  }

  void _fieldChanged(String key) {
    clearFieldError(key);
    markDirty();
  }

  @override
  Widget build(BuildContext context) => AppFormScaffold(
    section: widget.order.customOrderNumber,
    title: 'Edit addresses',
    formKey: formKey,
    saving: saving,
    dirty: dirty,
    failure: failure,
    onChanged: markDirty,
    onSave: _save,
    onLeave: leave,
    children: [
      AddressFormFields(
        title: 'Delivery address',
        controller: _shipping,
        settings: widget.settings,
        enabled: !saving,
        keyPrefix: _ship,
        fieldError: fieldError,
        onFieldChanged: _fieldChanged,
        leading: [
          FormFull(
            SwitchField(
              label: 'Recalculate shipping',
              description: 'Uses the shipping method of the new address\'s district. The method and order total can change.',
              value: _recalculate,
              onChanged: saving
                  ? null
                  : (v) {
                      setState(() => _recalculate = v);
                      markDirty();
                    },
            ),
          ),
        ],
      ),
      CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        value: _same,
        title: const Text('Billing address is the same'),
        onChanged: saving
            ? null
            : (v) {
                setState(() => _same = v ?? false);
                markDirty();
              },
      ),
      if (!_same)
        AddressFormFields(
          title: 'Billing address',
          controller: _billing,
          settings: widget.settings,
          enabled: !saving,
          keyPrefix: _bill,
          fieldError: fieldError,
          onFieldChanged: _fieldChanged,
        ),
    ],
  );
}
