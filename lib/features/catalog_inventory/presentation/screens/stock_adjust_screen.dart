import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/api/paged.dart';
import '../../../../core/ui/feedback.dart';
import '../../../../core/ui/forms/forms.dart';
import '../../domain/entities/stock.dart';
import '../providers/inventory_providers.dart';

class _Line {
  _Line(this.variantId, this.label);
  final int variantId;
  final String label;
  AdjustmentType type = AdjustmentType.receipt;
  final quantity = TextEditingController();
  final note = TextEditingController();

  void dispose() {
    quantity.dispose();
    note.dispose();
  }
}

/// Receive, return, correct or count stock of one or several variants.
class StockAdjustScreen extends ConsumerStatefulWidget {
  const StockAdjustScreen({super.key, this.variantId});
  final int? variantId;

  @override
  ConsumerState<StockAdjustScreen> createState() => _StockAdjustScreenState();
}

class _StockAdjustScreenState extends ConsumerState<StockAdjustScreen>
    with FormSubmitMixin<StockAdjustScreen> {
  /// One for the life of the form, so a retry or double tap adds nothing twice.
  final _requestId = const Uuid().v4();
  final List<_Line> _lines = [];

  @override
  String get fallbackLocation => '/stock';

  @override
  void initState() {
    super.initState();
    final id = widget.variantId;
    if (id != null) _lines.add(_Line(id, 'Variant $id'));
  }

  @override
  void dispose() {
    for (final l in _lines) {
      l.dispose();
    }
    super.dispose();
  }

  Future<void> _add() async {
    final picked = await showEntityPicker(
      context,
      title: 'Add variant',
      hint: 'Search SKU',
      search: (q) async {
        final page =
            (await ref
                    .read(inventoryRepositoryProvider)
                    .list(ListParams(pageSize: 50, query: q)))
                .getOrThrow();
        return [
          for (final s in page.items)
            if (!_lines.any((l) => l.variantId == s.variantId))
              EntityOption(
                s.variantId,
                s.sku,
                subtitle: '${s.productName} · ${s.onHand} on hand',
              ),
        ];
      },
    );
    if (picked == null || !mounted) return;
    setState(() => _lines.add(_Line(picked.id, picked.name)));
    markDirty();
  }

  Future<void> _save() async {
    if (_lines.isEmpty) {
      AppToast.error(context, 'Add a variant first');
      return;
    }
    await submit(
      () => ref.read(inventoryRepositoryProvider).adjust(_requestId, [
        for (final l in _lines)
          Adjustment(
            variantId: l.variantId,
            type: l.type,
            quantity: int.parse(l.quantity.text.trim()),
            note: l.note.text.trim().isEmpty ? null : l.note.text.trim(),
          ),
      ]),
      successMessage: 'Stock updated',
      onSuccess: (_) {
        ref.invalidate(stockListProvider);
        ref.invalidate(stockProvider);
        ref.invalidate(movementsProvider);
      },
    );
  }

  @override
  Widget build(BuildContext context) => AppFormScaffold(
    section: 'Stock',
    title: 'Adjust stock',
    formKey: formKey,
    saving: saving,
    dirty: dirty,
    failure: failure,
    onChanged: markDirty,
    onSave: _save,
    onLeave: leave,
    children: [
      for (final l in _lines)
        FormSection(
          key: ValueKey(l.variantId),
          title: l.label,
          children: [
            DropdownButtonFormField<AdjustmentType>(
              initialValue: l.type,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'What happened'),
              items: [
                for (final t in AdjustmentType.values)
                  DropdownMenuItem(value: t, child: Text(t.label)),
              ],
              onChanged: (v) => setState(() => l.type = v!),
            ),
            AppTextField(
              controller: l.quantity,
              label: 'Quantity',
              required: true,
              numeric: true,
              keyboardType: const TextInputType.numberWithOptions(signed: true),
              validator: (v) {
                final n = int.tryParse(v?.trim() ?? '');
                return n == null ? 'Enter a whole number' : l.type.check(n);
              },
            ),
            FormFull(AppTextField(controller: l.note, label: 'Note')),
          ],
        ),
      if (_lines.length < 200)
        OutlinedButton.icon(
          onPressed: _add,
          icon: const Icon(Icons.add),
          label: const Text('Add variant'),
        ),
    ],
  );
}
