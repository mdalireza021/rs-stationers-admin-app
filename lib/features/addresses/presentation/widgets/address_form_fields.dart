import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/ui/forms/forms.dart';
import '../../../../core/ui/theme.dart';
import '../../../../core/ui/tokens.dart';
import '../../../directory/presentation/providers/directory_providers.dart';
import '../../domain/entities/address_input.dart';
import '../../domain/entities/address_settings.dart';

/// The values of one address form, kept by the screen that shows it.
class AddressFormController {
  AddressFormController([AddressInput? from])
    : type = from?.addressType ?? AddressType.home,
      districtId = from?.districtId,
      cityId = from?.cityId,
      fullName = TextEditingController(text: from?.fullName ?? ''),
      email = TextEditingController(text: from?.email ?? ''),
      phone = TextEditingController(text: from?.phone ?? ''),
      street = TextEditingController(text: from?.streetAddress ?? ''),
      zip = TextEditingController(text: from?.zipPostalCode ?? '');

  AddressType type;
  int? districtId;
  int? cityId;
  final TextEditingController fullName, email, phone, street, zip;

  /// Field names as the server words its errors.
  static const fieldKeys = [
    'fullName',
    'addressType',
    'email',
    'phone',
    'districtId',
    'cityId',
    'streetAddress',
    'zipPostalCode',
  ];

  static String? _text(TextEditingController c) {
    final t = c.text.trim();
    return t.isEmpty ? null : t;
  }

  AddressInput build({bool isDefaultAddress = false}) => AddressInput(
    isDefaultAddress: isDefaultAddress,
    addressType: type,
    fullName: fullName.text.trim(),
    email: _text(email),
    phone: _text(phone),
    districtId: districtId,
    cityId: cityId,
    streetAddress: _text(street),
    zipPostalCode: _text(zip),
  );

  void dispose() {
    for (final c in [fullName, email, phone, street, zip]) {
      c.dispose();
    }
  }
}

/// One address as a form section. Which fields show, and which are required,
/// follow the store's [settings].
///
/// District and city come from the directory, published entries only. When
/// the account cannot read the directory the section says so, and the form
/// does not validate, so it cannot be saved.
class AddressFormFields extends ConsumerStatefulWidget {
  const AddressFormFields({
    super.key,
    required this.controller,
    required this.settings,
    required this.fieldError,
    required this.onFieldChanged,
    this.title = 'Address',
    this.leading = const [],
    this.enabled = true,
    this.keyPrefix = '',
  });

  final AddressFormController controller;
  final AddressSettings settings;
  final String title;

  /// Extra fields above the address (for example "Default address").
  final List<Widget> leading;
  final bool enabled;

  /// The server's error for a field key, see `FormSubmitMixin.fieldError`.
  final String? Function(String key) fieldError;

  /// Called with the field key after every edit, to clear its server error
  /// and mark the form dirty.
  final void Function(String key) onFieldChanged;

  /// Prepended to field keys, for forms with two addresses
  /// (`shippingAddress.`).
  final String keyPrefix;

  @override
  ConsumerState<AddressFormFields> createState() => _AddressFormFieldsState();
}

class _AddressFormFieldsState extends ConsumerState<AddressFormFields> {
  AddressFormController get _c => widget.controller;

  String? _error(String key) => widget.fieldError('${widget.keyPrefix}$key');

  void _changed(String key, [VoidCallback? change]) {
    if (change != null) setState(change);
    widget.onFieldChanged('${widget.keyPrefix}$key');
  }

  Widget _text(
    String key,
    String label,
    TextEditingController controller, {
    bool required = false,
    TextInputType? keyboard,
    FieldValidator? validator,
    int? maxLength,
    int maxLines = 1,
    Iterable<String>? autofill,
  }) => AppTextField(
    controller: controller,
    label: label,
    required: required,
    enabled: widget.enabled,
    keyboardType: keyboard,
    validator: validator,
    maxLength: maxLength,
    maxLines: maxLines,
    autofillHints: autofill,
    serverError: _error(key),
    onChanged: (_) => _changed(key),
  );

  @override
  Widget build(BuildContext context) {
    final s = widget.settings;
    return FormSection(
      title: widget.title,
      children: [
        ...widget.leading,
        _text(
          'fullName',
          'Full name',
          _c.fullName,
          required: true,
          maxLength: 200,
          autofill: const [AutofillHints.name],
        ),
        DropdownButtonFormField<AddressType>(
          initialValue: _c.type,
          isExpanded: true,
          forceErrorText: _error('addressType'),
          decoration: const InputDecoration(labelText: 'Address type *'),
          items: [
            for (final t in AddressType.values)
              DropdownMenuItem(value: t, child: Text(t.label)),
          ],
          onChanged: widget.enabled
              ? (v) => _changed('addressType', () => _c.type = v ?? _c.type)
              : null,
        ),
        if (s.addressPhoneEnabled)
          _text(
            'phone',
            'Phone',
            _c.phone,
            required: s.requiresPhone,
            keyboard: TextInputType.phone,
            validator: Validators.phone(),
            autofill: const [AutofillHints.telephoneNumber],
          ),
        if (s.addressEmailEnabled)
          _text(
            'email',
            'Email',
            _c.email,
            required: s.requiresEmail,
            keyboard: TextInputType.emailAddress,
            validator: Validators.email(),
            autofill: const [AutofillHints.email],
          ),
        ..._places(),
        FormFull(
          _text(
            'streetAddress',
            'Street address',
            _c.street,
            required: s.addressStreetRequired,
            maxLines: 2,
            autofill: const [AutofillHints.streetAddressLine1],
          ),
        ),
        if (s.addressZipEnabled)
          _text(
            'zipPostalCode',
            'Zip code',
            _c.zip,
            required: s.requiresZip,
            keyboard: TextInputType.number,
            autofill: const [AutofillHints.postalCode],
          ),
      ],
    );
  }

  /// The district and city pickers, or why they cannot be shown.
  List<Widget> _places() {
    final districts = ref.watch(publishedDistrictsProvider);
    if (districts.error case final Object e) {
      return [
        FormFull(
          _BlockingNotice(
            message: e is ForbiddenFailure
                ? 'District and city cannot be loaded: this account has no '
                      'access to Districts & cities (ManageDirectory). Ask an '
                      'administrator for that permission to save addresses.'
                : 'District and city could not be loaded. '
                      '${e is Failure ? e.message : ''}',
            onRetry: e is ForbiddenFailure
                ? null
                : () => ref.invalidate(publishedDistrictsProvider),
          ),
        ),
      ];
    }
    final options = districts.valueOrNull ?? const [];
    final districtValue = options.any((d) => d.districtId == _c.districtId)
        ? _c.districtId
        : null;

    final districtId = districtValue;
    final cities = districtId == null
        ? null
        : ref.watch(publishedCitiesProvider(districtId));
    final cityOptions = cities?.valueOrNull ?? const [];
    final cityValue = cityOptions.any((c) => c.cityId == _c.cityId)
        ? _c.cityId
        : null;
    // Keep what is sent in step with what is shown: a district without
    // published cities takes no city.
    if (cities?.hasValue ?? false) {
      if (_c.cityId != cityValue) _c.cityId = cityValue;
    }
    if (districts.hasValue && _c.districtId != districtValue) {
      _c.districtId = districtValue;
    }

    return [
      DropdownButtonFormField<int>(
        key: ValueKey('district-${options.length}'),
        initialValue: districtValue,
        isExpanded: true,
        forceErrorText: _error('districtId'),
        validator: (v) => v == null ? 'Required' : null,
        decoration: InputDecoration(
          labelText: 'District *',
          helperText: districts.isLoading ? 'Loading…' : null,
        ),
        items: [
          for (final d in options)
            DropdownMenuItem(value: d.districtId, child: Text(d.name)),
        ],
        onChanged: widget.enabled
            ? (v) => _changed('districtId', () {
                _c.districtId = v;
                _c.cityId = null;
              })
            : null,
      ),
      if (cities != null)
        if (cities.error case final Object e)
          _BlockingNotice(
            message: e is ForbiddenFailure
                ? 'Cities cannot be loaded: this account has no access to '
                      'Districts & cities.'
                : 'Cities could not be loaded.',
            onRetry: e is ForbiddenFailure
                ? null
                : () => ref.invalidate(publishedCitiesProvider(districtId!)),
          )
        else if (cities.isLoading || cityOptions.isNotEmpty)
          DropdownButtonFormField<int>(
            key: ValueKey('city-$districtId-${cityOptions.length}'),
            initialValue: cityValue,
            isExpanded: true,
            forceErrorText: _error('cityId'),
            validator: (v) => v == null ? 'Required' : null,
            decoration: InputDecoration(
              labelText: 'City *',
              helperText: cities.isLoading ? 'Loading…' : null,
            ),
            items: [
              for (final c in cityOptions)
                DropdownMenuItem(value: c.cityId, child: Text(c.name)),
            ],
            onChanged: widget.enabled
                ? (v) => _changed('cityId', () => _c.cityId = v)
                : null,
          ),
    ];
  }
}

/// A notice that also fails form validation, so the form cannot be saved
/// while it shows.
class _BlockingNotice extends StatelessWidget {
  const _BlockingNotice({required this.message, this.onRetry});
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return FormField<void>(
      validator: (_) => message,
      builder: (field) => Container(
        padding: const EdgeInsets.all(Gap.sm + 4),
        decoration: BoxDecoration(
          color: context.appColors.warningContainer,
          borderRadius: BorderRadius.circular(Radii.sm),
          border: field.hasError ? Border.all(color: s.error) : null,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.lock_outline_rounded,
              size: IconSizes.md,
              color: context.appColors.onWarningContainer,
            ),
            const SizedBox(width: Gap.sm),
            Expanded(
              child: Text(
                message,
                style: TextStyle(color: context.appColors.onWarningContainer),
              ),
            ),
            if (onRetry != null)
              TextButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}
