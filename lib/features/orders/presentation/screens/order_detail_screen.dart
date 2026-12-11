import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/files/files_providers.dart';
import '../../../../core/notifications/notifications_providers.dart';
import '../../../../core/format.dart';
import '../../../../core/result.dart';
import '../../../../core/ui/files/open_kept_file.dart';
import '../../../../core/ui/forms/forms.dart';
import '../../../../core/ui/page_title.dart';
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
  bool _invoiceBusy = false;
  double? _invoiceProgress;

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
        AppToast.success(context, done);
      case Err(:final failure):
        if (failure is ConflictFailure) {
          ref.invalidate(orderDetailProvider(widget.orderId));
        }
        AppToast.error(
          context,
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

  /// Downloads the invoice, then posts a notification that opens it. When
  /// notifications are not allowed, a toast offers to open it instead.
  Future<void> _downloadInvoice(OrderDetail order) async {
    // Read everything up front: the download may finish after the user has
    // left this screen, and the notification should still appear.
    final notifier = ref.read(localNotifierProvider);
    final opener = ref.read(fileOpenerProvider);
    final download = ref.read(downloadInvoiceUseCaseProvider);
    setState(() {
      _invoiceBusy = true;
      _invoiceProgress = null;
    });
    final allowed = await notifier.ensurePermission().catchError((_) => false);
    final r = await download(
      DownloadInvoiceParams(
        widget.orderId,
        order.customOrderNumber,
        onProgress: (p) {
          if (mounted) setState(() => _invoiceProgress = p);
        },
      ),
    );
    if (mounted) setState(() => _invoiceBusy = false);
    switch (r) {
      case Err(:final failure):
        if (mounted) AppToast.failure(context, failure);
      case Ok(:final value):
        var notified = false;
        if (allowed) {
          try {
            await notifier.showFileReady(
              id: widget.orderId,
              title: 'Invoice ready',
              body: '${value.name} · Tap to open',
              payload: value.path,
            );
            notified = true;
          } catch (_) {}
        }
        if (!notified && mounted) {
          AppToast.success(
            context,
            'Invoice downloaded.',
            action: SnackBarAction(
              label: 'Open',
              onPressed: () {
                if (mounted) openKeptFile(context, opener, value.path);
              },
            ),
          );
        }
    }
  }

  Future<void> _addNote() => showDialog<void>(
    context: context,
    builder: (_) => _NoteDialog(orderId: widget.orderId),
  );

  @override
  Widget build(BuildContext context) {
    final detail = ref.watch(orderDetailProvider(widget.orderId));
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/orders'),
        ),
        title: PageTitle(
          detail.valueOrNull?.customOrderNumber ?? 'Order',
          section: 'Orders',
        ),
        actions: [
          if (detail.valueOrNull?.editable ?? false)
            IconButton(
              tooltip: 'Edit items',
              onPressed: _busy
                  ? null
                  : () => context.push('/orders/${widget.orderId}/items'),
              icon: const Icon(Icons.edit_note_rounded),
            ),
          if (detail.valueOrNull?.editable ?? false)
            IconButton(
              tooltip: 'Edit addresses',
              onPressed: _busy
                  ? null
                  : () => context.push('/orders/${widget.orderId}/addresses'),
              icon: const Icon(Icons.edit_location_alt_outlined),
            ),
          IconButton(
            tooltip: 'Download invoice',
            onPressed: detail.hasValue && !_invoiceBusy
                ? () => _downloadInvoice(detail.requireValue)
                : null,
            icon: _invoiceBusy
                ? SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      value: _invoiceProgress,
                    ),
                  )
                : const Icon(Icons.picture_as_pdf_outlined),
          ),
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
        loading: () => const DetailSkeleton(rows: 10),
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
            StatusBadge(o.step.label, tone: o.step.tone),
            StatusBadge(
              o.paymentStatus == 'Pending' ? 'Unpaid' : o.paymentStatus,
              tone: orderStatusTone(o.paymentStatus),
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
        _StepTrack(order: o),
        _Section('Items', [
          for (final i in o.items)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(i.productName),
              subtitle: Text(
                [
                  if (i.attributeInfo.isNotEmpty)
                    i.attributeInfo
                  else
                    ?i.variantTitle,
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
    Text('${a.fullName} (${a.addressType.label})'),
    if (a.phone != null) Text(a.phone!),
    if (a.email != null) Text(a.email!),
    for (final l in a.lines) Text(l),
  ];
}

/// The order's progress through the flow, with the date each step was reached.
class _StepTrack extends StatelessWidget {
  const _StepTrack({required this.order});
  final OrderDetail order;

  @override
  Widget build(BuildContext context) {
    final o = order;
    final t = Theme.of(context);
    final current = o.step;
    if (current == OrderStep.cancelled) {
      return _Section('Progress', [
        Row(
          children: [
            Icon(Icons.cancel_outlined, size: 20, color: t.colorScheme.error),
            const SizedBox(width: Gap.sm),
            Expanded(
              child: Text(
                o.cancelledAt == null
                    ? 'Cancelled'
                    : 'Cancelled ${formatDhakaDateTime(o.cancelledAt)}',
              ),
            ),
          ],
        ),
      ]);
    }
    final at = OrderStep.flow.indexOf(current);
    return _Section('Progress', [
      for (final (i, s) in OrderStep.flow.indexed)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Icon(
                i <= at ? Icons.check_circle : Icons.radio_button_unchecked,
                size: 20,
                color: i <= at
                    ? t.colorScheme.primary
                    : t.colorScheme.outlineVariant,
              ),
              const SizedBox(width: Gap.sm),
              Expanded(
                child: Text(
                  s.label,
                  style: i == at
                      ? t.textTheme.titleSmall
                      : i > at
                      ? t.textTheme.bodyMedium?.copyWith(
                          color: t.colorScheme.onSurfaceVariant,
                        )
                      : null,
                ),
              ),
              if (i <= at && o.reachedAt(s) != null)
                Text(
                  formatDhakaDateTime(o.reachedAt(s)),
                  style: t.textTheme.bodySmall,
                ),
            ],
          ),
        ),
    ]);
  }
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

/// Adds a note to an order. A failed save keeps the text on screen.
class _NoteDialog extends ConsumerStatefulWidget {
  const _NoteDialog({required this.orderId});
  final int orderId;

  @override
  ConsumerState<_NoteDialog> createState() => _NoteDialogState();
}

class _NoteDialogState extends ConsumerState<_NoteDialog>
    with FormSubmitMixin<_NoteDialog> {
  final _note = TextEditingController();
  bool _show = false;

  @override
  String get fallbackLocation => '/orders/${widget.orderId}';

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() => submit(
    () async {
      final r = await ref.read(addOrderNoteUseCaseProvider)(
        AddOrderNoteParams(
          widget.orderId,
          _note.text.trim(),
          displayToCustomer: _show,
        ),
      );
      if (r case Err(failure: ConflictFailure()) when mounted) {
        ref.invalidate(orderDetailProvider(widget.orderId));
      }
      return r;
    },
    successMessage: 'Note added',
    leaveOnSuccess: false,
    onSuccess: (_) {
      ref.invalidate(orderDetailProvider(widget.orderId));
      Navigator.pop(context);
    },
  );

  @override
  Widget build(BuildContext context) => UnsavedChangesGuard(
    dirty: dirty,
    onLeave: () => Navigator.pop(context),
    child: AlertDialog(
      title: const Text('Add note'),
      scrollable: true,
      content: SizedBox(
        width: 420,
        child: Form(
          key: formKey,
          onChanged: markDirty,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (failure != null) FailureBanner(failure!),
              AppTextField(
                controller: _note,
                label: 'Note',
                required: true,
                maxLength: 2000,
                maxLines: 4,
                enabled: !saving,
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _show,
                onChanged: saving
                    ? null
                    : (v) {
                        setState(() => _show = v ?? false);
                        markDirty();
                      },
                title: const Text('Show to customer'),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: saving ? null : () => Navigator.maybePop(context),
          child: const Text('Cancel'),
        ),
        SubmitButton(label: 'Add', busy: saving, onPressed: _save),
      ],
    ),
  );
}
