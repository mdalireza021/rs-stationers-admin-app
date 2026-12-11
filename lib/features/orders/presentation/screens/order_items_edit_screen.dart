import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/api/paged.dart';
import '../../../../core/format.dart';
import '../../../../core/ui/forms/forms.dart';
import '../../../../core/ui/widgets.dart';
import '../../../catalog_inventory/presentation/providers/inventory_providers.dart';
import '../../domain/entities/order_detail.dart';
import '../providers/orders_providers.dart';

/// Changes an order's lines. Old-catalog lines can be changed or removed; what
/// is added comes from the new catalog.
class OrderItemsEditScreen extends ConsumerWidget {
  const OrderItemsEditScreen({super.key, required this.orderId});
  final int orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Widget framed(Widget body) => Scaffold(
      appBar: AppBar(title: const Text('Edit items')),
      body: body,
    );
    return ref
        .watch(orderDetailProvider(orderId))
        .when(
          skipLoadingOnReload: true,
          loading: () => framed(const FormSkeleton()),
          error: (e, _) => framed(
            ErrorState(
              error: e,
              onRetry: () => ref.invalidate(orderDetailProvider(orderId)),
            ),
          ),
          data: (o) => !o.editable || o.updatedAt == null
              ? framed(
                  const EmptyState(message: 'This order can no longer change'),
                )
              : _ItemsForm(order: o),
        );
  }
}

class _Line {
  _Line.kept(OrderLine l)
    : productId = l.variantId == null ? l.productId : null,
      variantId = l.variantId,
      attributes = l.attributes,
      title = l.productName,
      detail = [
        if (l.attributeInfo.isNotEmpty) l.attributeInfo else ?l.variantTitle,
        ?l.sku,
        'now ${formatTaka(l.unitPrice, exact: true)} each',
      ].join(' · '),
      quantity = TextEditingController(text: '${l.quantity}');

  _Line.added(int this.variantId, this.title, this.detail)
    : productId = null,
      attributes = const [],
      quantity = TextEditingController(text: '1');

  final int? productId, variantId;
  final List<({int attributeId, List<int> valueIds})> attributes;
  final String title, detail;
  final TextEditingController quantity;
  final price = TextEditingController();

  void dispose() {
    quantity.dispose();
    price.dispose();
  }
}

class _ItemsForm extends ConsumerStatefulWidget {
  const _ItemsForm({required this.order});
  final OrderDetail order;

  @override
  ConsumerState<_ItemsForm> createState() => _ItemsFormState();
}

class _ItemsFormState extends ConsumerState<_ItemsForm>
    with FormSubmitMixin<_ItemsForm> {
  late final List<_Line> _lines = [
    for (final l in widget.order.items) _Line.kept(l),
  ];
  final List<_Line> _removed = [];
  final _shipping = TextEditingController();
  final _note = TextEditingController();
  bool _recalculate = false;
  bool _show = false;

  @override
  String get fallbackLocation => '/orders/${widget.order.orderId}';

  @override
  void dispose() {
    for (final l in [..._lines, ..._removed]) {
      l.dispose();
    }
    _shipping.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final picked = await showEntityPicker(
      context,
      title: 'Add item',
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
                s.productName,
                subtitle: '${s.sku} · ${s.available} available',
              ),
        ];
      },
    );
    if (picked == null || !mounted) return;
    setState(
      () => _lines.add(
        _Line.added(picked.id, picked.name, picked.subtitle ?? ''),
      ),
    );
    markDirty();
  }

  Future<void> _save() async {
    if (_lines.isEmpty) {
      AppToast.error(context, 'An order needs at least one item');
      return;
    }
    await submit(
      () => ref
          .read(ordersRepositoryProvider)
          .updateItems(
            widget.order.orderId,
            OrderItemsEdit(
              updatedAt: widget.order.updatedAt!,
              lines: [
                for (final l in _lines)
                  OrderLineInput(
                    productId: l.productId,
                    variantId: l.variantId,
                    attributes: l.attributes,
                    quantity: int.parse(l.quantity.text.trim()),
                    unitPrice: double.tryParse(l.price.text.trim()),
                  ),
              ],
              recalculateShipping: _recalculate,
              orderShipping: _recalculate
                  ? null
                  : double.tryParse(_shipping.text.trim()),
              note: _note.text.trim().isEmpty ? null : _note.text.trim(),
              displayNoteToCustomer: _show,
            ),
          ),
      successMessage: 'Items saved',
      onSuccess: (_) {
        ref.invalidate(orderDetailProvider(widget.order.orderId));
        ref.invalidate(ordersControllerProvider);
      },
    );
  }

  @override
  Widget build(BuildContext context) => AppFormScaffold(
    section: 'Orders',
    title: 'Edit items',
    subtitle: widget.order.customOrderNumber,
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
          key: ObjectKey(l),
          title: l.title,
          description: l.detail,
          children: [
            IntField(
              controller: l.quantity,
              label: 'Quantity',
              required: true,
              min: 1,
              max: 10000,
            ),
            MoneyField(
              controller: l.price,
              label: 'New unit price',
              helper: 'Blank keeps or looks up the price',
              maxDecimals: 2,
            ),
            FormFull(
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: _lines.length == 1
                      ? null
                      : () {
                          // Disposed with the screen: its field is still built.
                          setState(() {
                            _lines.remove(l);
                            _removed.add(l);
                          });
                          markDirty();
                        },
                  icon: const Icon(Icons.delete_outline_rounded),
                  label: const Text('Remove'),
                ),
              ),
            ),
          ],
        ),
      OutlinedButton.icon(
        onPressed: _add,
        icon: const Icon(Icons.add),
        label: const Text('Add item'),
      ),
      const SizedBox(height: 16),
      FormSection(
        title: 'Shipping and note',
        columns: 1,
        children: [
          SwitchField(
            label: 'Recalculate shipping',
            description: 'For the address and items as edited',
            value: _recalculate,
            onChanged: (v) {
              setState(() => _recalculate = v);
              markDirty();
            },
          ),
          if (!_recalculate)
            MoneyField(
              controller: _shipping,
              label: 'Shipping',
              helper:
                  'Blank keeps ${formatTaka(widget.order.orderShipping, exact: true)}',
              maxDecimals: 2,
            ),
          AppTextField(
            controller: _note,
            label: 'Note',
            maxLength: 2000,
            maxLines: 3,
          ),
          SwitchField(
            label: 'Show note to customer',
            value: _show,
            onChanged: (v) {
              setState(() => _show = v);
              markDirty();
            },
          ),
        ],
      ),
    ],
  );
}
