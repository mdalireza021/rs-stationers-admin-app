import 'package:material_ui/material_ui.dart';

import '../../../../core/ui/forms/forms.dart';

/// Null when [v] is a valid charge, else the reason.
String? validateCharge(String? v) {
  final t = (v ?? '').trim();
  if (t.isEmpty) return 'Required';
  final n = double.tryParse(t);
  if (n == null || n.isNaN) return 'Enter a number';
  if (n < 0) return 'Not below 0';
  if (n > 1000000) return 'Not above 1,000,000';
  if (RegExp(r'\.\d{3,}$').hasMatch(t)) return 'At most 2 decimals';
  return null;
}

/// A delivery charge in Taka (0 to 1,000,000, at most 2 decimals).
class ChargeField extends StatelessWidget {
  const ChargeField({
    super.key,
    required this.controller,
    required this.label,
    this.enabled = true,
    this.serverError,
    this.onSubmitted,
  });
  final TextEditingController controller;
  final String label;
  final bool enabled;
  final String? serverError;
  final VoidCallback? onSubmitted;

  @override
  Widget build(BuildContext context) => AppTextField(
    controller: controller,
    label: label,
    required: true,
    numeric: true,
    prefixText: '৳ ',
    helper: '0 for free delivery.',
    enabled: enabled,
    serverError: serverError,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    validator: validateCharge,
    onFieldSubmitted: onSubmitted == null ? null : (_) => onSubmitted!(),
  );
}
