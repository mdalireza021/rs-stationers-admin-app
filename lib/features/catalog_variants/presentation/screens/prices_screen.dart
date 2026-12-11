import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/ui/forms/forms.dart';
import '../../../../core/ui/paged_list.dart';
import '../../../../core/ui/run_action.dart';
import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/variant.dart';
import '../providers/variants_providers.dart';

String _summary(Price? p) => p == null
    ? 'No price'
    : p.onSale
    ? '৳${p.effectivePrice} (was ৳${p.regularPrice})'
    : '৳${p.regularPrice}';

/// The price of every variant of a product.
class PricesScreen extends ConsumerWidget {
  const PricesScreen({super.key, required this.productId});
  final int productId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(variantPricesProvider(productId));
    Future<void> open(String path) async {
      await context.push('/products/$productId/prices/$path');
      ref.invalidate(variantPricesProvider(productId));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Prices'),
        actions: [
          if ((async.valueOrNull?.length ?? 0) > 1)
            TextButton(
              onPressed: () => open('bulk'),
              child: const Text('Edit all'),
            ),
        ],
      ),
      body: async.when(
        skipLoadingOnReload: true,
        loading: () => const ListSkeleton(),
        error: (e, _) => ErrorState(
          error: e,
          onRetry: () => ref.invalidate(variantPricesProvider(productId)),
        ),
        data: (list) => list.isEmpty
            ? const EmptyState(message: 'No variants to price yet')
            : ListView(
                padding: const EdgeInsets.all(Gap.md),
                children: [
                  for (final v in list)
                    ListCard(
                      title: v.sku,
                      subtitle: _summary(v.price),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => open('${v.variantId}'),
                    ),
                ],
              ),
      ),
    );
  }
}

class PriceFormScreen extends ConsumerWidget {
  const PriceFormScreen({
    super.key,
    required this.productId,
    required this.variantId,
  });
  final int productId, variantId;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(variantPricesProvider(productId))
      .when(
        loading: () => Scaffold(
          appBar: AppBar(title: const Text('Price')),
          body: const FormSkeleton(),
        ),
        error: (e, _) => Scaffold(
          appBar: AppBar(title: const Text('Price')),
          body: ErrorState(
            error: e,
            onRetry: () => ref.invalidate(variantPricesProvider(productId)),
          ),
        ),
        data: (list) {
          final v = list.where((x) => x.variantId == variantId).firstOrNull;
          return v == null
              ? Scaffold(
                  appBar: AppBar(title: const Text('Price')),
                  body: const EmptyState(message: 'Variant not found'),
                )
              : _PriceForm(productId: productId, variant: v);
        },
      );
}

class _PriceForm extends ConsumerStatefulWidget {
  const _PriceForm({required this.productId, required this.variant});
  final int productId;
  final VariantPrice variant;

  @override
  ConsumerState<_PriceForm> createState() => _PriceFormState();
}

class _PriceFormState extends ConsumerState<_PriceForm>
    with FormSubmitMixin<_PriceForm> {
  late final Price? _src = widget.variant.price;
  late final _regular = TextEditingController(text: _src?.regularPrice);
  late final _sale = TextEditingController(text: _src?.salePrice);
  late final _cost = TextEditingController(text: _src?.costPrice);
  late DateTime? _start = _src?.saleStartAt;
  late DateTime? _end = _src?.saleEndAt;

  @override
  String get fallbackLocation => '/products/${widget.productId}/prices';

  @override
  Iterable<String> get serverFieldKeys => const [
    'regularPrice',
    'salePrice',
    'costPrice',
  ];

  @override
  void dispose() {
    _regular.dispose();
    _sale.dispose();
    _cost.dispose();
    super.dispose();
  }

  String? _text(TextEditingController c) {
    final t = c.text.trim();
    return t.isEmpty ? null : t;
  }

  Future<void> _save() => submit(
    () => ref
        .read(variantsRepositoryProvider)
        .savePrice(
          widget.productId,
          widget.variant.variantId,
          Price(
            regularPrice: _regular.text.trim(),
            salePrice: _text(_sale),
            costPrice: _text(_cost),
            saleStartAt: _start,
            saleEndAt: _end,
          ),
        ),
    successMessage: 'Price saved',
    onSuccess: (_) => ref.invalidate(variantPricesProvider(widget.productId)),
  );

  Future<void> _delete() async {
    final ok = await runAction(
      context,
      ref
          .read(variantsRepositoryProvider)
          .deletePrice(widget.productId, widget.variant.variantId),
      success: 'Price removed',
    );
    if (!ok || !mounted) return;
    ref.invalidate(variantPricesProvider(widget.productId));
    leave(force: true);
  }

  void _date(VoidCallback change) {
    setState(change);
    markDirty();
  }

  @override
  Widget build(BuildContext context) => AppFormScaffold(
    section: 'Prices',
    title: widget.variant.sku,
    formKey: formKey,
    saving: saving,
    dirty: dirty,
    failure: failure,
    onChanged: markDirty,
    onSave: _save,
    onLeave: leave,
    menu: [
      if (_src != null)
        FormMenuAction(
          'Remove price',
          _delete,
          icon: Icons.delete_outline_rounded,
          destructive: true,
        ),
    ],
    children: [
      FormSection(
        title: 'Price',
        children: [
          MoneyField(
            controller: _regular,
            label: 'Regular price',
            required: true,
            maxDecimals: 2,
            serverError: fieldError('regularPrice'),
            onChanged: (_) => clearFieldError('regularPrice'),
          ),
          MoneyField(
            controller: _cost,
            label: 'Cost price',
            helper: 'Customers never see it',
            maxDecimals: 2,
            serverError: fieldError('costPrice'),
          ),
          MoneyField(
            controller: _sale,
            label: 'Sale price',
            helper: 'Not more than the regular price',
            maxDecimals: 2,
            serverError: fieldError('salePrice'),
            onChanged: (_) => clearFieldError('salePrice'),
          ),
        ],
      ),
      FormSection(
        title: 'Sale period',
        description: 'Used with a sale price. A blank side is open.',
        children: [
          DateTimeField(
            label: 'Starts',
            value: _start,
            onChanged: (v) => _date(() => _start = v),
          ),
          DateTimeField(
            label: 'Ends',
            value: _end,
            onChanged: (v) => _date(() => _end = v),
          ),
        ],
      ),
    ],
  );
}

/// Regular and sale prices of every variant on one screen.
class BulkPricesScreen extends ConsumerWidget {
  const BulkPricesScreen({super.key, required this.productId});
  final int productId;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(variantPricesProvider(productId))
      .when(
        loading: () => Scaffold(
          appBar: AppBar(title: const Text('Edit prices')),
          body: const FormSkeleton(),
        ),
        error: (e, _) => Scaffold(
          appBar: AppBar(title: const Text('Edit prices')),
          body: ErrorState(
            error: e,
            onRetry: () => ref.invalidate(variantPricesProvider(productId)),
          ),
        ),
        data: (list) => _BulkForm(productId: productId, variants: list),
      );
}

class _BulkForm extends ConsumerStatefulWidget {
  const _BulkForm({required this.productId, required this.variants});
  final int productId;
  final List<VariantPrice> variants;

  @override
  ConsumerState<_BulkForm> createState() => _BulkFormState();
}

class _BulkFormState extends ConsumerState<_BulkForm>
    with FormSubmitMixin<_BulkForm> {
  late final _regular = [
    for (final v in widget.variants)
      TextEditingController(text: v.price?.regularPrice),
  ];
  late final _sale = [
    for (final v in widget.variants)
      TextEditingController(text: v.price?.salePrice),
  ];

  @override
  String get fallbackLocation => '/products/${widget.productId}/prices';

  @override
  void dispose() {
    for (final c in [..._regular, ..._sale]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Only the changed rows, keeping their cost price and sale period.
  Map<int, Price> _changes() => {
    for (final (i, v) in widget.variants.indexed)
      if (_regular[i].text.trim().isNotEmpty &&
          (_regular[i].text.trim() != (v.price?.regularPrice ?? '') ||
              _sale[i].text.trim() != (v.price?.salePrice ?? '')))
        v.variantId: Price(
          regularPrice: _regular[i].text.trim(),
          salePrice: _sale[i].text.trim().isEmpty ? null : _sale[i].text.trim(),
          costPrice: v.price?.costPrice,
          saleStartAt: v.price?.saleStartAt,
          saleEndAt: v.price?.saleEndAt,
        ),
  };

  Future<void> _save() async {
    if (widget.variants.indexed.any(
      (e) => _regular[e.$1].text.trim().isEmpty && _sale[e.$1].text.isNotEmpty,
    )) {
      AppToast.error(context, 'A sale price needs a regular price');
      return;
    }
    final changes = _changes();
    if (changes.isEmpty) return leave(force: true);
    if (changes.length > 200) {
      AppToast.error(context, 'Change at most 200 prices at a time');
      return;
    }
    await submit(
      () => ref
          .read(variantsRepositoryProvider)
          .savePrices(widget.productId, changes),
      successMessage: 'Prices saved',
      onSuccess: (_) => ref.invalidate(variantPricesProvider(widget.productId)),
    );
  }

  @override
  Widget build(BuildContext context) => AppFormScaffold(
    section: 'Prices',
    title: 'Edit prices',
    formKey: formKey,
    saving: saving,
    dirty: dirty,
    failure: failure,
    onChanged: markDirty,
    onSave: _save,
    onLeave: leave,
    children: [
      for (final (i, v) in widget.variants.indexed)
        FormSection(
          title: v.sku,
          children: [
            MoneyField(
              controller: _regular[i],
              label: 'Regular price',
              required: v.price != null,
              maxDecimals: 2,
            ),
            MoneyField(
              controller: _sale[i],
              label: 'Sale price',
              maxDecimals: 2,
            ),
          ],
        ),
    ],
  );
}
