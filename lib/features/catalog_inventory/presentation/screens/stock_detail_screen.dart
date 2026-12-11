import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/format.dart';
import '../../../../core/ui/forms/forms.dart';
import '../../../../core/ui/paged_list.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/stock.dart';
import '../providers/inventory_providers.dart';
import 'stock_screen.dart';

class StockDetailScreen extends ConsumerWidget {
  const StockDetailScreen({super.key, required this.variantId});
  final int variantId;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(stockProvider(variantId))
      .when(
        skipLoadingOnReload: true,
        loading: () => Scaffold(
          appBar: AppBar(title: const Text('Stock')),
          body: const FormSkeleton(),
        ),
        error: (e, _) => Scaffold(
          appBar: AppBar(title: const Text('Stock')),
          body: ErrorState(
            error: e,
            onRetry: () => ref.invalidate(stockProvider(variantId)),
          ),
        ),
        data: (s) => _StockDetail(stock: s),
      );
}

class _StockDetail extends ConsumerStatefulWidget {
  const _StockDetail({required this.stock});
  final Stock stock;

  @override
  ConsumerState<_StockDetail> createState() => _StockDetailState();
}

class _StockDetailState extends ConsumerState<_StockDetail>
    with FormSubmitMixin<_StockDetail> {
  late final _safety = _number(widget.stock.safety);
  late final _low = _number(widget.stock.lowStockThreshold);
  late final _limit = _number(widget.stock.backorderLimit);
  late bool _backorder = widget.stock.allowBackorder;
  int _page = 1;

  TextEditingController _number(int? v) =>
      TextEditingController(text: v?.toString());

  @override
  String get fallbackLocation => '/stock';

  @override
  void dispose() {
    _safety.dispose();
    _low.dispose();
    _limit.dispose();
    super.dispose();
  }

  Future<void> _save() => submit(
    () => ref
        .read(inventoryRepositoryProvider)
        .saveSettings(
          widget.stock.variantId,
          StockSettings(
            safetyStock: int.tryParse(_safety.text.trim()),
            lowStockThreshold: int.tryParse(_low.text.trim()),
            allowBackorder: _backorder,
            backorderLimit: int.tryParse(_limit.text.trim()),
          ),
        ),
    successMessage: 'Settings saved',
    leaveOnSuccess: false,
    onSuccess: (_) => _refresh(),
  );

  void _refresh() {
    ref.invalidate(stockProvider(widget.stock.variantId));
    ref.invalidate(movementsProvider);
    ref.invalidate(stockListProvider);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.stock;
    final movements = ref.watch(
      movementsProvider((variantId: s.variantId, page: _page)),
    );
    String delta(int v) => v > 0 ? '+$v' : '$v';
    return AppFormScaffold(
      section: 'Stock',
      title: s.sku,
      subtitle: s.productName,
      formKey: formKey,
      saving: saving,
      dirty: dirty,
      failure: failure,
      onChanged: markDirty,
      saveLabel: 'Save settings',
      onSave: _save,
      onLeave: leave,
      children: [
        FormSection(
          title: 'Quantities',
          columns: 1,
          children: [
            Align(alignment: Alignment.centerLeft, child: stockBadge(s.status)),
            Text(
              'On hand ${s.onHand} · Reserved ${s.reserved} · '
              'Safety ${s.safety} · Available ${s.available}',
            ),
            FilledButton.tonalIcon(
              onPressed: () async {
                await context.push('/stock/adjust?variant=${s.variantId}');
                if (mounted) _refresh();
              },
              icon: const Icon(Icons.exposure_rounded),
              label: const Text('Adjust stock'),
            ),
          ],
        ),
        FormSection(
          title: 'Settings',
          children: [
            IntField(
              controller: _safety,
              label: 'Safety stock',
              helper: 'Kept back, never sold',
              min: 0,
            ),
            IntField(controller: _low, label: 'Low stock at', min: 0),
            SwitchField(
              label: 'Allow backorder',
              value: _backorder,
              onChanged: (v) {
                setState(() => _backorder = v);
                markDirty();
              },
            ),
            IntField(
              controller: _limit,
              label: 'Backorder limit',
              helper: 'Blank means no limit',
              min: 0,
            ),
          ],
        ),
        FormSection(
          title: 'History',
          columns: 1,
          children: movements.when(
            loading: () => [const LinearProgressIndicator()],
            error: (e, _) => [
              ErrorState(
                error: e,
                onRetry: () => ref.invalidate(movementsProvider),
              ),
            ],
            data: (page) => [
              if (page.items.isEmpty) const Text('No changes yet'),
              for (final m in page.items)
                ListCard(
                  title: [
                    m.type,
                    if (m.onHandDelta != 0) 'on hand ${delta(m.onHandDelta)}',
                    if (m.reservedDelta != 0)
                      'reserved ${delta(m.reservedDelta)}',
                    if (m.safetyDelta != 0) 'safety ${delta(m.safetyDelta)}',
                  ].join(' · '),
                  subtitle: [
                    formatDhakaDateTime(m.createdAt),
                    'then ${m.onHandAfter} on hand',
                    if (m.orderId != null) 'order ${m.orderId}',
                    ?m.note,
                  ].join(' · '),
                ),
              if (page.totalPages > 1)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      tooltip: 'Newer',
                      icon: const Icon(Icons.chevron_left_rounded),
                      onPressed: _page > 1
                          ? () => setState(() => _page--)
                          : null,
                    ),
                    Text('$_page of ${page.totalPages}'),
                    IconButton(
                      tooltip: 'Older',
                      icon: const Icon(Icons.chevron_right_rounded),
                      onPressed: page.hasMore
                          ? () => setState(() => _page++)
                          : null,
                    ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}
