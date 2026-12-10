import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/paged.dart';
import '../../../../core/result.dart';
import '../../../../core/ui/forms/forms.dart';
import '../../../categories/presentation/providers/categories_providers.dart';
import '../../../customers/presentation/providers/customers_providers.dart';
import '../../../manufacturers/presentation/providers/manufacturers_providers.dart';
import '../../../orders/presentation/providers/orders_providers.dart';
import '../../../products/presentation/providers/products_providers.dart';
import '../../domain/entities/push.dart';
import '../providers/push_providers.dart';

/// Finds products, categories, brands or orders for an `itemId`.
Future<List<EntityOption>> searchPushItems(
  WidgetRef ref,
  int itemType,
  String q,
) async {
  final query = q.toLowerCase();
  bool match(String name) =>
      query.isEmpty || name.toLowerCase().contains(query);
  switch (itemType) {
    case PushItemType.product:
      final page = (await ref.read(getProductsUseCaseProvider)(
        ListParams(pageSize: 30, query: q.isEmpty ? null : q),
      )).getOrThrow();
      return [
        for (final p in page.items)
          EntityOption(p.productId, p.name, subtitle: p.sku),
      ];
    case PushItemType.category:
      final all = await ref.read(categoriesListProvider.future);
      return [
        for (final c in all)
          if (match(c.name)) EntityOption(c.categoryId, c.name),
      ];
    case PushItemType.manufacturer:
      final all = await ref.read(manufacturersListProvider.future);
      return [
        for (final m in all)
          if (match(m.name)) EntityOption(m.manufacturerId, m.name),
      ];
    case PushItemType.order:
      final page = (await ref.read(getOrdersUseCaseProvider)(
        ListParams(pageSize: 30, query: q.isEmpty ? null : q),
      )).getOrThrow();
      return [
        for (final o in page.items)
          EntityOption(
            o.orderId,
            o.customOrderNumber,
            subtitle: o.customerName,
          ),
      ];
    default:
      return const [];
  }
}

/// Finds customers for a push to one customer.
Future<List<EntityOption>> searchPushCustomers(WidgetRef ref, String q) async {
  final page = (await ref.read(getCustomersUseCaseProvider)(
    ListParams(pageSize: 30, query: q.isEmpty ? null : q),
  )).getOrThrow();
  return [
    for (final c in page.items)
      EntityOption(c.customerId, c.displayName, subtitle: c.email),
  ];
}

/// "What it opens": the item type dropdown and, for a type that needs one,
/// the id with a search picker. The id can also be typed, for an account
/// that cannot list that kind of item.
class PushItemFields extends ConsumerStatefulWidget {
  const PushItemFields({
    super.key,
    required this.itemType,
    required this.itemId,
    required this.onChanged,
    this.enabled = true,
    this.typeError,
    this.idError,
  });

  final int itemType;
  final int? itemId;
  final void Function(int itemType, int? itemId) onChanged;
  final bool enabled;
  final String? typeError;
  final String? idError;

  @override
  ConsumerState<PushItemFields> createState() => _PushItemFieldsState();
}

class _PushItemFieldsState extends ConsumerState<PushItemFields> {
  late final _id = TextEditingController(text: widget.itemId?.toString() ?? '');
  String? _name;

  @override
  void initState() {
    super.initState();
    if (widget.itemId != null) _resolveName();
  }

  @override
  void didUpdateWidget(PushItemFields old) {
    super.didUpdateWidget(old);
    // A template was picked: show its id.
    final text = widget.itemId?.toString() ?? '';
    if (widget.itemId != old.itemId && _id.text.trim() != text) {
      _id.text = text;
      _name = null;
      if (widget.itemId != null) _resolveName();
    }
  }

  @override
  void dispose() {
    _id.dispose();
    super.dispose();
  }

  Future<void> _resolveName() async {
    final id = widget.itemId;
    final type = widget.itemType;
    if (id == null) return;
    String? name;
    try {
      if (type == PushItemType.product) {
        final r = await ref.read(getProductUseCaseProvider)(id);
        if (r case Ok(:final value)) name = value.input.name;
      } else if (type != PushItemType.order) {
        final hit = (await searchPushItems(
          ref,
          type,
          '',
        )).where((o) => o.id == id).firstOrNull;
        name = hit?.name;
      }
    } catch (_) {
      // The name is only a hint; the id is what is sent.
    }
    if (mounted && widget.itemId == id && widget.itemType == type) {
      setState(() => _name = name);
    }
  }

  Future<void> _choose(PushItemType type) async {
    final picked = await showEntityPicker(
      context,
      title: 'Choose ${type.label.toLowerCase()}',
      selectedId: widget.itemId,
      search: (q) => searchPushItems(ref, type.value, q),
    );
    if (picked == null) return;
    _id.text = '${picked.id}';
    setState(() => _name = picked.name);
    widget.onChanged(type.value, picked.id);
  }

  @override
  Widget build(BuildContext context) {
    final types =
        ref.watch(pushItemTypesProvider).value ?? PushItemType.defaults;
    final type = PushItemType.of(widget.itemType, types);
    final known = types.any((t) => t.value == widget.itemType);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        DropdownButtonFormField<int>(
          // initialValue is read once: a new key shows a value set from
          // outside (a template picked on the Send form).
          key: ValueKey('push-item-type-${widget.itemType}'),
          initialValue: widget.itemType,
          decoration: InputDecoration(
            labelText: 'Opens',
            helperText: 'What the phone shows when the notification is tapped',
            errorText: widget.typeError,
          ),
          items: [
            for (final t in [...types, if (!known) type])
              DropdownMenuItem(value: t.value, child: Text(t.label)),
          ],
          onChanged: widget.enabled
              ? (v) {
                  if (v == null || v == widget.itemType) return;
                  _id.clear();
                  setState(() => _name = null);
                  widget.onChanged(v, null);
                }
              : null,
        ),
        if (type.needsItemId)
          AppTextField(
            key: ValueKey('push-item-id-${type.value}'),
            controller: _id,
            label: '${type.label} id',
            required: true,
            enabled: widget.enabled,
            keyboardType: TextInputType.number,
            helper: _name ?? 'Type the id or choose one',
            serverError: widget.idError,
            validator: Validators.wholeNumber(
              min: 1,
              message: 'A positive whole number',
            ),
            onChanged: (v) {
              setState(() => _name = null);
              widget.onChanged(type.value, int.tryParse(v.trim()));
            },
            suffix: TextButton(
              onPressed: widget.enabled ? () => _choose(type) : null,
              child: const Text('Choose…'),
            ),
          ),
      ],
    );
  }
}
