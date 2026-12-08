import 'package:material_ui/material_ui.dart';

import '../../../../core/ui/forms/forms.dart';
import '../../../../core/ui/tokens.dart';

/// What the admin entered in [showChargeDialog].
class ChargeInput {
  const ChargeInput(this.rate, {this.removeAreaRates = false});
  final double rate;
  final bool removeAreaRates;
}

/// Asks for a delivery charge in Taka (0 to 1,000,000, at most 2 decimals).
/// With [offerReplaceAreas] it also shows "Also replace area charges".
Future<ChargeInput?> showChargeDialog(
  BuildContext context, {
  required String title,
  String? message,
  double? initial,
  bool offerReplaceAreas = false,
}) => showDialog<ChargeInput>(
  context: context,
  builder: (_) => _ChargeDialog(
    title: title,
    message: message,
    initial: initial,
    offerReplaceAreas: offerReplaceAreas,
  ),
);

/// Null when [v] is a valid charge, else the reason.
String? validateCharge(String? v) {
  final t = (v ?? '').trim();
  if (t.isEmpty) return 'Required';
  final n = double.tryParse(t);
  if (n == null) return 'Enter a number';
  if (n < 0) return 'Not below 0';
  if (n > 1000000) return 'Not above 1,000,000';
  if (RegExp(r'\.\d{3,}$').hasMatch(t)) return 'At most 2 decimals';
  return null;
}

class _ChargeDialog extends StatefulWidget {
  const _ChargeDialog({
    required this.title,
    this.message,
    this.initial,
    required this.offerReplaceAreas,
  });
  final String title;
  final String? message;
  final double? initial;
  final bool offerReplaceAreas;

  @override
  State<_ChargeDialog> createState() => _ChargeDialogState();
}

class _ChargeDialogState extends State<_ChargeDialog> {
  final _form = GlobalKey<FormState>();
  late final _rate = TextEditingController(
    text: widget.initial == null
        ? ''
        : widget.initial == widget.initial!.roundToDouble()
        ? widget.initial!.toStringAsFixed(0)
        : widget.initial!.toStringAsFixed(2),
  );
  bool _replaceAreas = false;

  @override
  void dispose() {
    _rate.dispose();
    super.dispose();
  }

  void _ok() {
    if (!(_form.currentState?.validate() ?? false)) return;
    Navigator.pop(
      context,
      ChargeInput(
        double.parse(_rate.text.trim()),
        removeAreaRates: _replaceAreas,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    scrollable: true,
    content: SizedBox(
      width: 420,
      child: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.message != null) ...[
              Text(widget.message!),
              const SizedBox(height: Gap.md),
            ],
            AppTextField(
              controller: _rate,
              label: 'Delivery charge',
              required: true,
              numeric: true,
              prefixText: '৳ ',
              helper: '0 for free delivery.',
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              validator: validateCharge,
              onFieldSubmitted: (_) => _ok(),
            ),
            if (widget.offerReplaceAreas) ...[
              const SizedBox(height: Gap.md),
              SwitchField(
                label: 'Also replace area charges',
                description: _replaceAreas
                    ? 'Areas in these districts lose their own charge and '
                          'use this one.'
                    : 'Areas with their own charge keep charging it.',
                value: _replaceAreas,
                onChanged: (v) => setState(() => _replaceAreas = v),
              ),
            ],
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(onPressed: _ok, child: const Text('Save')),
    ],
  );
}
