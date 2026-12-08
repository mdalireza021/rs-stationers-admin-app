import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../tokens.dart';
import '../typography.dart';
import 'validators.dart';

/// A labelled text input. [required] adds the asterisk and the Required
/// check; [serverError] shows the API's message for this field.
class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.controller,
    required this.label,
    this.required = false,
    this.helper,
    this.hint,
    this.serverError,
    this.validator,
    this.keyboardType,
    this.inputFormatters,
    this.maxLength,
    this.maxLines = 1,
    this.minLines,
    this.prefixText,
    this.prefixIcon,
    this.suffix,
    this.enabled = true,
    this.readOnly = false,
    this.obscureText = false,
    this.autofillHints,
    this.textInputAction,
    this.onChanged,
    this.onFieldSubmitted,
    this.numeric = false,
    this.autocorrect = true,
  });

  final TextEditingController controller;
  final bool autocorrect;
  final String label;
  final bool required;
  final String? helper, hint, serverError, prefixText;
  final FieldValidator? validator;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final int? maxLength;
  final int? maxLines, minLines;
  final IconData? prefixIcon;
  final Widget? suffix;
  final bool enabled, readOnly, obscureText;
  final Iterable<String>? autofillHints;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onFieldSubmitted;

  /// Right-aligned tabular figures, for amounts and counts.
  final bool numeric;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyLarge;
    return TextFormField(
      controller: controller,
      enabled: enabled,
      readOnly: readOnly,
      obscureText: obscureText,
      autocorrect: autocorrect,
      enableSuggestions: autocorrect,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      maxLength: maxLength,
      maxLines: obscureText ? 1 : maxLines,
      minLines: minLines,
      autofillHints: autofillHints,
      textInputAction: textInputAction,
      onChanged: onChanged,
      onFieldSubmitted: onFieldSubmitted,
      forceErrorText: serverError,
      style: numeric ? style?.tabular : style,
      textAlign: numeric ? TextAlign.end : TextAlign.start,
      validator: required
          ? Validators.compose([Validators.required, ?validator])
          : validator,
      decoration: InputDecoration(
        labelText: required ? '$label *' : label,
        helperText: helper,
        hintText: hint,
        prefixText: prefixText,
        prefixIcon: prefixIcon == null
            ? null
            : Icon(prefixIcon, size: IconSizes.md),
        suffixIcon: suffix,
      ),
    );
  }
}

/// Taka amount input: decimal keyboard, ৳ prefix, never negative by default.
class MoneyField extends StatelessWidget {
  const MoneyField({
    super.key,
    required this.controller,
    required this.label,
    this.required = false,
    this.helper,
    this.serverError,
    this.min = 0,
    this.max,
    this.maxDecimals,
    this.enabled = true,
    this.onChanged,
  });
  final TextEditingController controller;
  final String label;
  final bool required, enabled;
  final String? helper, serverError;
  final double? min, max;
  final int? maxDecimals;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) => AppTextField(
    controller: controller,
    label: label,
    required: required,
    enabled: enabled,
    helper: helper,
    serverError: serverError,
    numeric: true,
    prefixText: '৳ ',
    onChanged: onChanged,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.\-]'))],
    validator: Validators.decimal(min: min, max: max, maxDecimals: maxDecimals),
  );
}

/// A whole-number input.
class IntField extends StatelessWidget {
  const IntField({
    super.key,
    required this.controller,
    required this.label,
    this.required = false,
    this.helper,
    this.serverError,
    this.min,
    this.max,
    this.message,
    this.onChanged,
  });
  final TextEditingController controller;
  final String label;
  final bool required;
  final String? helper, serverError, message;
  final int? min, max;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) => AppTextField(
    controller: controller,
    label: label,
    required: required,
    helper: helper,
    serverError: serverError,
    numeric: true,
    onChanged: onChanged,
    keyboardType: const TextInputType.numberWithOptions(signed: true),
    validator: Validators.wholeNumber(min: min, max: max, message: message),
  );
}

/// An on/off setting drawn as an outlined tile, with an optional explanation.
class SwitchField extends StatelessWidget {
  const SwitchField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.description,
  });
  final String label;
  final String? description;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Material(
      color: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.sm),
        side: BorderSide(color: s.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: SwitchListTile(
        dense: true,
        title: Text(label),
        subtitle: description == null ? null : Text(description!),
        value: value,
        onChanged: onChanged,
      ),
    );
  }
}
