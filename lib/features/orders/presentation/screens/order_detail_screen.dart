import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/format.dart';
import '../../../../core/result.dart';
import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/order_detail.dart';
import '../../domain/usecases/order_detail_use_cases.dart';
import '../providers/orders_providers.dart';

class OrderDetailScreen extends ConsumerStatefulWidget {
  const OrderDetailScreen({super.key, required this.orderId});
  final int orderId;

  @override
  ConsumerState<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends ConsumerState<OrderDetailScreen> {
  bool _busy = false;

  void _toast(String m) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(m)));

  /// Runs a change and reloads the order. A 409 means the order moved on
  /// (shipped elsewhere, edited by someone else), so show why and reload it.
  Future<void> _apply(
    Future<Result<OrderDetail>> Function() change,
    String done,
  ) async {
    setState(() => _busy = true);
    final r = await change();
    if (!mounted) return;
    setState(() => _busy = false);
    switch (r) {
      case Ok():
        ref.invalidate(orderDetailProvider(widget.orderId));
        _toast(done);
      case Err(:final failure):
        if (failure is ConflictFailure) {
          ref.invalidate(orderDetailProvider(widget.orderId));
        }
        _toast(
          failure is ConflictFailure
              ? '${failure.details.isEmpty ? failure.message : failure.details.join(' ')} The order was reloaded.'
              : failure.message,
        );
    }
  }

  Future<void> _run(OrderAction a) async {
    if (a.isDestructive &&
        !await confirmDialog(
          context,
          title: a.label,
          message: 'This cannot be undone. Continue?',
          confirm: a.label,
        )) {
      return;
    }
    await _apply(
      () => ref.read(runOrderActionUseCaseProvider)(
        RunOrderActionParams(widget.orderId, a),
      ),
      '${a.label}: done',
    );
  }

  Future<void> _addNote() async {
    final text = TextEditingController();
    var show = false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          title: const Text('Add note'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: text,
                maxLength: 2000,
                maxLines: 4,
                autofocus: true,
                decoration: const InputDecoration(labelText: 'Note'),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: show,
                onChanged: (v) => set(() => show = v ?? false),
                title: const Text('Show to customer'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
    final note = text.text.trim();
    text.dispose();
    if (ok != true || note.isEmpty) return;
    await _apply(
      () => ref.read(addOrderNoteUseCaseProvider)(
        AddOrderNoteParams(widget.orderId, note, displayToCustomer: show),
      ),
      'Note added',
    );
  }

  @override
  Widget build(BuildContext context) {
    final detail = ref.watch(orderDetailProvider(widget.orderId));
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/orders'),
        ),
        title: Text(detail.value?.customOrderNumber ?? 'Order'),
        actions: [
          IconButton(
            tooltip: 'Add note',
            onPressed: detail.hasValue && !_busy ? _addNote : null,
            icon: const Icon(Icons.note_add_outlined),
          ),
          IconButton(
            tooltip: 'Refresh',
            onPressed: () =>
                ref.invalidate(orderDetailProvider(widget.orderId)),
            icon: const Icon(Icons.refresh),
          ),
        ],
        bottom: _busy
            ? const PreferredSize(
                preferredSize: Size.fromHeight(2),
                child: LinearProgressIndicator(minHeight: 2),
              )
            : null,
      ),
      body: detail.when(
        loading: () => const SkeletonList(),
        error: (e, _) => ErrorState(
          error: e,
          onRetry: () => ref.invalidate(orderDetailProvider(widget.orderId)),
        ),
        data: (o) => _Body(order: o, busy: _busy, onAction: _run),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({
    required this.order,
    required this.busy,
    required this.onAction,
  });
  final OrderDetail order;
  final bool busy;
  final void Function(OrderAction) onAction;

  @override
  Widget build(BuildContext context) {
    final o = order;
    final text = Theme.of(context).textTheme;
    final actions = o.availableActions;
    return ListView(
      padding: const EdgeInsets.all(Gap.md),
      children: [
        Wrap(
          spacing: Gap.sm,
          runSpacing: Gap.sm,
          children: [
            StatusBadge(o.orderStatus, tone: orderStatusTone(o.orderStatus)),
            StatusBadge(
              o.paymentStatus == 'Pending' ? 'Unpaid' : o.paymentStatus,
              tone: orderStatusTone(o.paymentStatus),
            ),
            StatusBadge(
              o.shippingStatus,
              tone: orderStatusTone(o.shippingStatus),
            ),
          ],
        ),
        const SizedBox(height: Gap.sm),
        Text(
          'Placed ${formatDhakaDateTime(o.createdAt)}'
          '${o.customerEmail == null ? '' : ' · ${o.customerEmail}'}',
          style: text.bodySmall,
        ),
        if (actions.isNotEmpty) ...[
          const SizedBox(height: Gap.md),
          Wrap(
            spacing: Gap.sm,
            runSpacing: Gap.sm,
            children: [
              for (final a in actions)
                a.isDestructive
                    ? OutlinedButton(
                        onPressed: busy ? null : () => onAction(a),
                        child: Text(a.label),
                      )
                    : FilledButton.tonal(
                        onPressed: busy ? null : () => onAction(a),
                        child: Text(a.label),
                      ),
            ],
          ),
        ],
        _Section('Items', [
          for (final i in o.items)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(i.productName),
              subtitle: Text(
                [
                  if (i.attributeInfo.isNotEmpty) i.attributeInfo,
                  if (i.sku != null) 'SKU ${i.sku}',
                  '${i.quantity} × ${formatTaka(i.unitPrice, exact: true)}',
                ].join(' · '),
              ),
              trailing: Text(formatTaka(i.subTotal, exact: true)),
            ),
        ]),
        _Section('Totals', [
          _Row('Subtotal', formatTaka(o.orderSubtotal, exact: true)),
          if (o.orderSubTotalDiscount > 0)
            _Row(
              'Subtotal discount',
              '-${formatTaka(o.orderSubTotalDiscount, exact: true)}',
            ),
          _Row(
            'Shipping (${o.shippingMethodName})',
            formatTaka(o.orderShipping, exact: true),
          ),
          if (o.paymentMethodAdditionalFee > 0)
            _Row(
              'Payment fee',
              formatTaka(o.paymentMethodAdditionalFee, exact: true),
            ),
          if (o.orderDiscount > 0)
            _Row(
              'Order discount',
              '-${formatTaka(o.orderDiscount, exact: true)}',
            ),
          for (final d in o.discounts)
            _Row(
              '  ${d.name}${d.couponCode == null ? '' : ' (${d.couponCode})'}',
              '-${formatTaka(d.amount, exact: true)}',
              muted: true,
            ),
          _Row('Total', formatTaka(o.orderTotal, exact: true), bold: true),
          _Row('Payment', o.paymentMethodName),
        ]),
        _Section('Delivery address', _addressRows(o.shippingAddress)),
        _Section('Billing address', _addressRows(o.billingAddress)),
        if (o.customerNote != null && o.customerNote!.isNotEmpty)
          _Section('Customer note', [Text(o.customerNote!)]),
        _Section('History', [
          if (o.notes.isEmpty) const Text('No notes yet'),
          for (final n in o.notes)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(n.note),
              subtitle: Text(
                '${formatDhakaDateTime(n.createdAt)}'
                '${n.displayToCustomer ? ' · visible to customer' : ''}',
              ),
            ),
        ]),
      ],
    );
  }

  List<Widget> _addressRows(OrderAddress a) => [
    Text(a.name),
    Text(a.phone),
    if (a.email != null) Text(a.email!),
    for (final l in a.lines) Text(l),
  ];
}

class _Section extends StatelessWidget {
  const _Section(this.title, this.children);
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: Gap.md),
    child: Card(
      child: Padding(
        padding: const EdgeInsets.all(Gap.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: Gap.sm),
            ...children,
          ],
        ),
      ),
    ),
  );
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value, {this.bold = false, this.muted = false});
  final String label, value;
  final bool bold, muted;

  @override
  Widget build(BuildContext context) {
    final style = bold
        ? Theme.of(context).textTheme.titleSmall
        : muted
        ? Theme.of(context).textTheme.bodySmall
        : null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(child: Text(label, style: style)),
          const SizedBox(width: Gap.md),
          Text(value, style: style),
        ],
      ),
    );
  }
}
