import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../tokens.dart';
import '../typography.dart';
import 'field_shell.dart';
import 'validators.dart';

/// A labelled text input: the label sits above the box (see [FieldShell]).
/// [required] adds the red asterisk and the Required check; [serverError]
/// shows the API's message for this field.
class AppTextField extends StatefulWidget {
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
    this.suffixText,
    this.prefixIcon,
    this.suffix,
    this.enabled = true,
    this.readOnly = false,
    this.obscureText = false,
    this.autofillHints,
    this.textInputAction,
    this.onChanged,
    this.onFieldSubmitted,
    this.onTap,
    this.numeric = false,
    this.autocorrect = true,
    this.autofocus = false,
    this.focusNode,
    this.textCapitalization = TextCapitalization.none,
    this.labelTrailing,
  });

  final TextEditingController controller;
  final bool autocorrect;
  final String label;
  final bool required;
  final String? helper, hint, serverError, prefixText, suffixText;
  final FieldValidator? validator;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final int? maxLength;
  final int? maxLines, minLines;
  final IconData? prefixIcon;
  final Widget? suffix;
  final bool enabled, readOnly, obscureText, autofocus;
  final Iterable<String>? autofillHints;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onFieldSubmitted;
  final VoidCallback? onTap;
  final FocusNode? focusNode;
  final TextCapitalization textCapitalization;

  /// Shown at the end of the label's row, for example "Optional".
  final Widget? labelTrailing;

  /// Right-aligned tabular figures, for amounts and counts.
  final bool numeric;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  late bool _hidden = widget.obscureText;

  /// Past [AppTextField.maxLength] the TextField shows its own error text,
  /// which cannot be combined with the error widget.
  bool _over = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_watchLength);
    _over = _isOver;
  }

  @override
  void didUpdateWidget(AppTextField old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller.removeListener(_watchLength);
      widget.controller.addListener(_watchLength);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_watchLength);
    super.dispose();
  }

  bool get _isOver =>
      widget.maxLength != null &&
      widget.controller.text.characters.length > widget.maxLength!;

  void _watchLength() {
    final over = _isOver;
    if (over != _over && mounted) setState(() => _over = over);
  }

  @override
  Widget build(BuildContext context) {
    final w = widget;
    final t = Theme.of(context);
    final style = t.textTheme.bodyLarge;
    final multiline = !w.obscureText && (w.maxLines == null || w.maxLines! > 1);
    final minLines =
        w.minLines ??
        (multiline ? (w.maxLines == null ? 3 : w.maxLines!.clamp(1, 3)) : null);
    Widget? suffix = w.suffix;
    // A secret gets a show/hide button unless the caller brings its own.
    final selfToggle = w.obscureText && w.suffix == null;
    if (selfToggle) {
      suffix = IconButton(
        tooltip: _hidden
            ? 'Show ${w.label.toLowerCase()}'
            : 'Hide ${w.label.toLowerCase()}',
        icon: Icon(
          _hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          size: IconSizes.md,
        ),
        onPressed: () => setState(() => _hidden = !_hidden),
      );
    }
    return FieldShell(
      label: w.label,
      required: w.required,
      enabled: w.enabled,
      trailing: w.labelTrailing,
      child: TextFormField(
        controller: w.controller,
        focusNode: w.focusNode,
        enabled: w.enabled,
        readOnly: w.readOnly,
        autofocus: w.autofocus,
        obscureText: selfToggle ? _hidden : w.obscureText,
        autocorrect: w.autocorrect && !w.obscureText,
        enableSuggestions: w.autocorrect && !w.obscureText,
        keyboardType:
            w.keyboardType ?? (multiline ? TextInputType.multiline : null),
        textCapitalization: w.textCapitalization,
        inputFormatters: w.inputFormatters,
        maxLength: w.maxLength,
        maxLines: w.obscureText ? 1 : w.maxLines,
        minLines: minLines,
        autofillHints: w.autofillHints,
        // Phones: Return moves on to the next field.
        textInputAction:
            w.textInputAction ??
            (multiline ? TextInputAction.newline : TextInputAction.next),
        onChanged: w.onChanged,
        onFieldSubmitted: w.onFieldSubmitted,
        onTap: w.onTap,
        onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
        // Keep the field and its message clear of the sticky save bar.
        scrollPadding: const EdgeInsets.fromLTRB(20, 20, 20, 96),
        forceErrorText: w.serverError,
        errorBuilder: _over
            ? null
            : (_, text) => FieldMessage(text, error: true),
        style: w.numeric ? style?.tabular : style,
        textAlign: w.numeric ? TextAlign.end : TextAlign.start,
        validator: w.required
            ? Validators.compose([Validators.required, ?w.validator])
            : w.validator,
        decoration: InputDecoration(
          helperText: w.helper,
          hintText: w.hint,
          alignLabelWithHint: multiline,
          // Units stay visible even when the field is empty (Material's
          // prefixText would hide them until focus).
          prefixIcon: w.prefixIcon != null
              ? Icon(w.prefixIcon, size: IconSizes.md)
              : w.prefixText == null
              ? null
              : _Affix(w.prefixText!.trim(), start: true),
          prefixIconConstraints: w.prefixIcon == null && w.prefixText != null
              ? const BoxConstraints()
              : null,
          suffixIcon:
              suffix ??
              (w.suffixText == null ? null : _Affix(w.suffixText!.trim())),
          suffixIconConstraints: suffix == null && w.suffixText != null
              ? const BoxConstraints()
              : null,
        ),
      ),
    );
  }
}

/// A unit beside the value, like ৳ or kg.
class _Affix extends StatelessWidget {
  const _Affix(this.text, {this.start = false});
  final String text;
  final bool start;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Padding(
      padding: start
          ? const EdgeInsets.only(left: FieldTokens.padH, right: Gap.xs)
          : const EdgeInsets.only(left: Gap.xs, right: FieldTokens.padH),
      child: Text(
        text,
        style: t.textTheme.bodyLarge?.copyWith(
          color: t.colorScheme.onSurfaceVariant,
        ),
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
  Widget build(BuildContext context) => _ToggleTile(
    label: label,
    description: description,
    selected: value,
    onTap: onChanged == null ? null : () => onChanged!(!value),
    control: Switch(value: value, onChanged: onChanged),
  );
}

/// A tick box drawn as an outlined tile, with an optional explanation.
class AppCheckboxField extends StatelessWidget {
  const AppCheckboxField({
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
  Widget build(BuildContext context) => _ToggleTile(
    label: label,
    description: description,
    selected: value,
    leading: true,
    onTap: onChanged == null ? null : () => onChanged!(!value),
    control: Checkbox(
      value: value,
      onChanged: onChanged == null ? null : (v) => onChanged!(v ?? false),
    ),
  );
}

class _ToggleTile extends StatelessWidget {
  const _ToggleTile({
    required this.label,
    required this.description,
    required this.selected,
    required this.onTap,
    required this.control,
    this.leading = false,
  });
  final String label;
  final String? description;
  final bool selected, leading;
  final VoidCallback? onTap;
  final Widget control;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final s = t.colorScheme;
    final enabled = onTap != null;
    final text = Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: t.textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.w500,
              color: enabled ? s.onSurface : s.onSurface.withValues(alpha: 0.5),
            ),
          ),
          if (description != null) ...[
            const SizedBox(height: Gap.xxs),
            Text(
              description!,
              style: t.textTheme.bodySmall?.copyWith(color: s.onSurfaceVariant),
            ),
          ],
        ],
      ),
    );
    return MergeSemantics(
      child: Material(
        color: s.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.sm),
          side: BorderSide(
            color: selected && enabled
                ? s.primary.withValues(alpha: 0.45)
                : s.outlineVariant,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                leading ? Gap.xs : FieldTokens.padH,
                Gap.sm,
                leading ? FieldTokens.padH : Gap.sm,
                Gap.sm,
              ),
              child: Row(
                children: leading
                    ? [control, const SizedBox(width: Gap.xs), text]
                    : [text, const SizedBox(width: Gap.sm), control],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One choice of an [AppSegmentedField].
class SegmentOption<T> {
  const SegmentOption(this.value, this.label, {this.icon});
  final T value;
  final String label;
  final IconData? icon;
}

/// A labelled row of two to four mutually exclusive choices, full width.
class AppSegmentedField<T> extends StatelessWidget {
  const AppSegmentedField({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.helper,
  });
  final String label;
  final T value;
  final List<SegmentOption<T>> options;
  final ValueChanged<T>? onChanged;
  final String? helper;

  @override
  Widget build(BuildContext context) => FieldShell(
    label: label,
    enabled: onChanged != null,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        SegmentedButton<T>(
          showSelectedIcon: false,
          segments: [
            for (final o in options)
              ButtonSegment(
                value: o.value,
                label: Text(o.label, overflow: TextOverflow.ellipsis),
                icon: o.icon == null ? null : Icon(o.icon, size: IconSizes.sm),
              ),
          ],
          selected: {value},
          onSelectionChanged: onChanged == null
              ? null
              : (v) => onChanged!(v.first),
        ),
        if (helper != null)
          Padding(
            padding: const EdgeInsets.only(top: Gap.xs + 2, left: Gap.xs),
            child: FieldMessage(helper!),
          ),
      ],
    ),
  );
}
