import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result.dart';
import '../../../../core/ui/forms/forms.dart';
import '../../../../core/ui/widgets.dart';
import '../../../addresses/domain/entities/address_settings.dart';
import '../../../addresses/presentation/providers/address_settings_providers.dart';
import '../../../addresses/presentation/widgets/address_form_fields.dart';
import '../../domain/entities/customer_address.dart';
import '../../domain/entities/customer_detail.dart';
import '../../domain/usecases/customer_detail_use_cases.dart';
import '../providers/customers_providers.dart';

/// Adds an address to a customer's address book ([addressId] null), or
/// replaces one.
class CustomerAddressFormScreen extends ConsumerWidget {
  const CustomerAddressFormScreen({
    super.key,
    required this.customerId,
    this.addressId,
  });
  final int customerId;
  final int? addressId;

  String get _title => addressId == null ? 'New address' : 'Edit address';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(addressFormSettingsProvider);
    final customer = ref.watch(customerDetailProvider(customerId));
    Widget frame(Widget body) => Scaffold(
      appBar: AppBar(title: Text(_title)),
      body: body,
    );
    if (settings.hasError || customer.hasError) {
      return frame(
        ErrorState(
          error: settings.error ?? customer.error!,
          onRetry: () {
            ref.invalidate(addressFormSettingsProvider);
            ref.invalidate(customerDetailProvider(customerId));
          },
        ),
      );
    }
    final s = settings.value;
    final c = customer.value;
    if (s == null || c == null) return frame(const FormSkeleton());
    final id = addressId;
    CustomerAddress? existing;
    if (id != null) {
      existing = c.addresses.where((a) => a.addressId == id).firstOrNull;
      if (existing == null) {
        return frame(
          const ErrorState(error: NotFoundFailure('This address is gone.')),
        );
      }
    }
    return _AddressForm(customer: c, settings: s, existing: existing);
  }
}

class _AddressForm extends ConsumerStatefulWidget {
  const _AddressForm({
    required this.customer,
    required this.settings,
    this.existing,
  });
  final CustomerDetail customer;
  final AddressSettings settings;
  final CustomerAddress? existing;

  @override
  ConsumerState<_AddressForm> createState() => _AddressFormState();
}

class _AddressFormState extends ConsumerState<_AddressForm>
    with FormSubmitMixin<_AddressForm> {
  late final _address = AddressFormController(widget.existing?.toInput());

  // A customer's first address is offered as their default.
  late bool _default =
      widget.existing?.isDefaultAddress ?? widget.customer.addresses.isEmpty;

  bool get _editing => widget.existing != null;
  int get _customerId => widget.customer.customerId;

  @override
  String get fallbackLocation => '/customers/$_customerId';

  @override
  Iterable<String> get serverFieldKeys => AddressFormController.fieldKeys;

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    await submit(
      () async {
        final r = await ref.read(saveCustomerAddressUseCaseProvider)(
          SaveCustomerAddressParams(
            _customerId,
            _address.build(isDefaultAddress: _default),
            widget.settings,
            addressId: widget.existing?.addressId,
          ),
        );
        // A full book or a deleted customer: the details are out of date.
        if (r case Err(failure: ConflictFailure() || NotFoundFailure())) {
          ref.invalidate(customerDetailProvider(_customerId));
        }
        return r;
      },
      successMessage: _editing ? 'Address saved' : 'Address added',
      onSuccess: (_) => ref.invalidate(customerDetailProvider(_customerId)),
    );
  }

  @override
  Widget build(BuildContext context) => AppFormScaffold(
    section: widget.customer.displayName,
    title: _editing ? 'Edit address' : 'New address',
    formKey: formKey,
    saving: saving,
    dirty: dirty,
    failure: failure,
    onChanged: markDirty,
    onSave: _save,
    onLeave: leave,
    children: [
      AddressFormFields(
        controller: _address,
        settings: widget.settings,
        enabled: !saving,
        fieldError: fieldError,
        onFieldChanged: (key) {
          clearFieldError(key);
          markDirty();
        },
        leading: [
          FormFull(
            SwitchField(
              label: 'Default address',
              description: _editing && widget.existing!.isDefaultAddress
                  ? 'To change it, make another address the default'
                  : 'Used first at checkout',
              value: _default,
              // Unsetting the default does nothing on the server.
              onChanged: saving || (widget.existing?.isDefaultAddress ?? false)
                  ? null
                  : (v) {
                      setState(() => _default = v);
                      markDirty();
                    },
            ),
          ),
        ],
      ),
    ],
  );
}
