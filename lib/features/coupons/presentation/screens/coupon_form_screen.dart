import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/api/paged.dart';
import '../../../../core/ui/forms/forms.dart';
import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../../catalog_groups/domain/entities/catalog_group.dart';
import '../../../catalog_groups/presentation/providers/catalog_groups_providers.dart';
import '../../../catalog_products/presentation/providers/catalog_products_providers.dart';
import '../../../customers/presentation/providers/customers_providers.dart';
import '../../domain/entities/coupon.dart';
import '../providers/coupons_providers.dart';

/// Creates a coupon ([id] null) or edits one.
class CouponFormScreen extends ConsumerWidget {
  const CouponFormScreen({super.key, this.id});
  final String? id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = this.id;
    if (id == null) return const _CouponForm();
    Widget shell(Widget body) => Scaffold(
      appBar: AppBar(title: const Text('Edit coupon')),
      body: body,
    );
    return ref
        .watch(couponProvider(id))
        .when(
          skipLoadingOnReload: true,
          loading: () => shell(const FormSkeleton()),
          error: (e, _) => shell(
            ErrorState(
              error: e,
              onRetry: () => ref.invalidate(couponProvider(id)),
            ),
          ),
          data: (c) {
            if (c.archived) {
              return shell(
                const EmptyState(
                  icon: Icons.archive_outlined,
                  message: 'An archived coupon cannot be edited.',
                ),
              );
            }
            // Whether it was ever used decides if its code and type are fixed.
            // If the numbers cannot be read, the server still refuses a change.
            final stats = ref.watch(couponStatisticsProvider(id));
            return stats.when(
              skipLoadingOnReload: true,
              loading: () => shell(const FormSkeleton()),
              error: (e, _) => _CouponForm(key: ValueKey(c.id), existing: c),
              data: (s) => _CouponForm(
                key: ValueKey(c.id),
                existing: c,
                locked: s.everUsed,
              ),
            );
          },
        );
  }
}

class _CouponForm extends ConsumerStatefulWidget {
  const _CouponForm({super.key, this.existing, this.locked = false});
  final Coupon? existing;

  /// The coupon has been used: its code and discount type stay as they are.
  final bool locked;

  @override
  ConsumerState<_CouponForm> createState() => _CouponFormState();
}

class _CouponFormState extends ConsumerState<_CouponForm>
    with FormSubmitMixin<_CouponForm> {
  Coupon? get _old => widget.existing;
  bool get _editing => _old != null;

  late final _code = TextEditingController(text: _old?.code);
  late final _name = TextEditingController(text: _old?.name);
  late final _description = TextEditingController(text: _old?.description);
  late final _value = TextEditingController(text: _plain(_old?.discountValue));
  late final _minimum = TextEditingController(
    text: _plain(_old?.minimumOrderAmount),
  );
  late final _cap = TextEditingController(
    text: _plain(_old?.maximumDiscountAmount),
  );
  late final _total = TextEditingController(
    text: _old?.totalUsageLimit?.toString(),
  );
  late final _perCustomer = TextEditingController(
    text: _old?.perCustomerUsageLimit?.toString(),
  );

  late DiscountType _type = _old?.discountType ?? DiscountType.percentage;
  late CouponScope _scope = _old?.applicabilityScope ?? CouponScope.allProducts;
  late bool _specificCustomers = _old?.specificCustomers ?? false;
  late bool _firstOrder = _old?.firstOrderOnly ?? false;
  late bool _public = _old?.isPublic ?? false;
  late bool _activeNow = false;
  late DateTime? _startsAt = _old?.startsAt;
  late DateTime? _expiresAt = _old?.expiresAt;
  late List<CouponTarget> _products = [...?_old?.products];
  late List<CouponTarget> _categories = [...?_old?.categories];
  late List<CouponTarget> _customers = [...?_old?.customers];
  Map<String, String> _local = const {};

  /// "10.00" is shown as "10".
  static String? _plain(String? v) {
    if (v == null) return null;
    return v.contains('.') ? v.replaceFirst(RegExp(r'\.?0+$'), '') : v;
  }

  @override
  String get fallbackLocation => _editing ? '/coupons/${_old!.id}' : '/coupons';

  @override
  Iterable<String> get serverFieldKeys => const [
    'code',
    'name',
    'description',
    'discountType',
    'discountValue',
    'minimumOrderAmount',
    'maximumDiscountAmount',
    'startsAt',
    'expiresAt',
    'totalUsageLimit',
    'perCustomerUsageLimit',
    'productIds',
    'categoryIds',
    'customerIds',
  ];

  @override
  void dispose() {
    for (final c in [
      _code,
      _name,
      _description,
      _value,
      _minimum,
      _cap,
      _total,
      _perCustomer,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _text(TextEditingController c) {
    final t = c.text.trim();
    return t.isEmpty ? null : t;
  }

  String? _error(String key) => _local[key] ?? fieldError(key);

  void _set(VoidCallback change) {
    setState(change);
    markDirty();
  }

  CouponDraft _build() => CouponDraft(
    code: _code.text.trim(),
    name: _name.text.trim(),
    description: _text(_description),
    discountType: _type,
    discountValue: _text(_value),
    minimumOrderAmount: _text(_minimum),
    maximumDiscountAmount: _type == DiscountType.percentage
        ? _text(_cap)
        : null,
    startsAt: _startsAt,
    expiresAt: _expiresAt,
    totalUsageLimit: int.tryParse(_total.text.trim()),
    perCustomerUsageLimit: int.tryParse(_perCustomer.text.trim()),
    firstOrderOnly: _firstOrder,
    applicabilityScope: _scope,
    productIds: [for (final p in _products) p.id],
    categoryIds: [for (final c in _categories) c.id],
    specificCustomers: _specificCustomers,
    customerIds: [for (final c in _customers) c.id],
    isPublic: _public,
    status: _activeNow ? CouponStatus.active : CouponStatus.draft,
  );

  /// Rules that span several fields, which the field validators cannot see.
  /// They only save a round trip: the server checks them again.
  Map<String, String> _crossChecks() {
    final out = <String, String>{};
    if (_startsAt != null &&
        _expiresAt != null &&
        !_expiresAt!.isAfter(_startsAt!)) {
      out['expiresAt'] = 'Must be after the start date';
    }
    final total = int.tryParse(_total.text.trim());
    final each = int.tryParse(_perCustomer.text.trim());
    if (total != null && each != null && each > total) {
      out['perCustomerUsageLimit'] = 'Cannot be more than the total uses';
    }
    if (_scope == CouponScope.products && _products.isEmpty) {
      out['productIds'] = 'Choose at least one product';
    }
    if (_scope == CouponScope.categories && _categories.isEmpty) {
      out['categoryIds'] = 'Choose at least one category';
    }
    if (_specificCustomers && _customers.isEmpty) {
      out['customerIds'] = 'Choose at least one customer';
    }
    return out;
  }

  Future<void> _save() async {
    final problems = _crossChecks();
    setState(() => _local = problems);
    if (problems.isNotEmpty) {
      // Still run the field validators so every problem shows at once.
      await validateAndReveal();
      return;
    }
    final draft = _build();
    final repo = ref.read(couponsRepositoryProvider);
    if (!_editing) {
      await submit<Coupon>(
        () => repo.create(draft),
        successMessage: 'Coupon created',
        onSuccess: (c) => invalidateCoupons(ref),
        leaveOnSuccess: false,
      ).then((c) {
        if (c != null && mounted) context.go('/coupons/${c.id}');
      });
      return;
    }
    final changes = draft.changesFrom(_old!);
    if (changes.isEmpty) {
      AppToast.info(context, 'Nothing was changed');
      leave(force: true);
      return;
    }
    await submit<Coupon>(
      () => repo.update(_old!.id, changes),
      successMessage: 'Coupon saved',
      onSuccess: (c) => invalidateCoupons(ref, c.id),
    );
  }

  Future<void> _addProduct() async {
    final repo = ref.read(catalogProductsRepositoryProvider);
    final picked = await showEntityPicker(
      context,
      title: 'Add a product',
      hint: 'Search products',
      search: (q) async {
        final page = (await repo.list(ListParams(pageSize: 30, query: q)))
            .getOrThrow();
        return [for (final p in page.items) EntityOption(p.id, p.name)];
      },
    );
    if (picked == null || _products.any((p) => p.id == picked.id)) return;
    _set(
      () => _products = [..._products, CouponTarget(picked.id, picked.name)],
    );
  }

  Future<void> _addCategory() async {
    final all = await ref.read(
      allCatalogGroupsProvider(GroupKind.category).future,
    );
    if (!mounted) return;
    final picked = await showEntityPicker(
      context,
      title: 'Add a category',
      hint: 'Search categories',
      search: (q) async => [
        for (final g in all)
          if (g.id != null &&
              g.name.toLowerCase().contains(q.toLowerCase().trim()))
            EntityOption(g.id!, g.name),
      ],
    );
    if (picked == null || _categories.any((c) => c.id == picked.id)) return;
    _set(
      () =>
          _categories = [..._categories, CouponTarget(picked.id, picked.name)],
    );
  }

  Future<void> _addCustomer() async {
    final repo = ref.read(customersRepositoryProvider);
    final picked = await showEntityPicker(
      context,
      title: 'Add a customer',
      hint: 'Search by name, email or phone',
      search: (q) async {
        final page = (await repo.getCustomers(
          ListParams(pageSize: 30, query: q),
        )).getOrThrow();
        return [
          for (final c in page.items)
            EntityOption(c.customerId, c.displayName, subtitle: c.email),
        ];
      },
    );
    if (picked == null || _customers.any((c) => c.id == picked.id)) return;
    _set(
      () => _customers = [
        ..._customers,
        CouponTarget(picked.id, picked.name, email: picked.subtitle),
      ],
    );
  }

  Widget _chips(
    List<CouponTarget> items,
    ValueChanged<CouponTarget> onRemove, {
    required String addLabel,
    required VoidCallback onAdd,
    String? error,
  }) {
    final t = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: Gap.xs,
          runSpacing: Gap.xs,
          children: [
            for (final i in items)
              InputChip(label: Text(i.label), onDeleted: () => onRemove(i)),
            ActionChip(
              avatar: const Icon(Icons.add, size: 18),
              label: Text(addLabel),
              onPressed: saving ? null : onAdd,
            ),
          ],
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: Gap.xs),
            child: Text(
              error,
              style: t.textTheme.bodySmall?.copyWith(
                color: t.colorScheme.error,
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final free = _type == DiscountType.freeShipping;
    final percent = _type == DiscountType.percentage;
    final locked = widget.locked;
    return AppFormScaffold(
      section: 'Coupons',
      title: _editing ? _old!.code : 'New coupon',
      formKey: formKey,
      saving: saving,
      dirty: dirty,
      failure: failure,
      onChanged: markDirty,
      saveLabel: _editing ? 'Save changes' : 'Create coupon',
      onSave: _save,
      onLeave: leave,
      children: [
        FormSection(
          title: 'Coupon',
          children: [
            AppTextField(
              controller: _code,
              label: 'Code',
              required: true,
              enabled: !locked,
              maxLength: 50,
              autocorrect: false,
              helper: locked
                  ? 'Fixed: this coupon has been used'
                  : 'Letters, numbers, - and _',
              serverError: fieldError('code'),
              onChanged: (_) => clearFieldError('code'),
              validator: (v) {
                final t = (v ?? '').trim();
                if (t.length < 3) return 'At least 3 characters';
                if (!RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(t)) {
                  return 'Letters, numbers, - and _ only';
                }
                return null;
              },
            ),
            AppTextField(
              controller: _name,
              label: 'Name',
              required: true,
              maxLength: 120,
              serverError: fieldError('name'),
              onChanged: (_) => clearFieldError('name'),
            ),
            FormFull(
              AppTextField(
                controller: _description,
                label: 'Description',
                maxLines: 3,
                serverError: fieldError('description'),
                onChanged: (_) => clearFieldError('description'),
              ),
            ),
          ],
        ),
        FormSection(
          title: 'Discount',
          children: [
            DropdownButtonFormField<DiscountType>(
              key: ValueKey('type-$locked'),
              initialValue: _type,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: 'Discount type',
                helperText: locked ? 'Fixed: this coupon has been used' : null,
              ),
              items: [
                for (final t in DiscountType.values)
                  DropdownMenuItem(value: t, child: Text(t.label)),
              ],
              onChanged: locked
                  ? null
                  : (t) {
                      if (t != null) _set(() => _type = t);
                    },
            ),
            if (!free)
              MoneyField(
                controller: _value,
                label: percent ? 'Percentage' : 'Amount off',
                required: true,
                min: 0.01,
                max: percent ? 100 : null,
                maxDecimals: 2,
                serverError: fieldError('discountValue'),
                onChanged: (_) => clearFieldError('discountValue'),
              ),
            MoneyField(
              controller: _minimum,
              label: 'Minimum order',
              helper: 'Blank means no minimum',
              maxDecimals: 2,
              serverError: fieldError('minimumOrderAmount'),
              onChanged: (_) => clearFieldError('minimumOrderAmount'),
            ),
            if (percent)
              MoneyField(
                controller: _cap,
                label: 'Maximum discount',
                helper: 'Blank means no cap',
                min: 0.01,
                maxDecimals: 2,
                serverError: fieldError('maximumDiscountAmount'),
                onChanged: (_) => clearFieldError('maximumDiscountAmount'),
              ),
          ],
        ),
        FormSection(
          title: 'Dates',
          children: [
            DateTimeField(
              label: 'Starts',
              value: _startsAt,
              helper: 'Blank means right away',
              errorText: _error('startsAt'),
              onChanged: (d) {
                clearFieldError('startsAt');
                _set(() => _startsAt = d);
              },
            ),
            DateTimeField(
              label: 'Expires',
              value: _expiresAt,
              helper: 'Blank means it never expires',
              errorText: _error('expiresAt'),
              defaultTime: const TimeOfDay(hour: 23, minute: 59),
              onChanged: (d) {
                clearFieldError('expiresAt');
                _set(() => _expiresAt = d);
              },
            ),
          ],
        ),
        FormSection(
          title: 'Limits',
          children: [
            IntField(
              controller: _total,
              label: 'Total uses',
              helper: 'Blank means unlimited',
              min: 1,
              serverError: fieldError('totalUsageLimit'),
              onChanged: (_) => clearFieldError('totalUsageLimit'),
            ),
            IntField(
              controller: _perCustomer,
              label: 'Uses per customer',
              helper: 'Blank means unlimited',
              min: 1,
              serverError: _error('perCustomerUsageLimit'),
              onChanged: (_) => clearFieldError('perCustomerUsageLimit'),
            ),
            FormFull(
              SwitchField(
                label: 'First order only',
                description: 'Only customers with no earlier order',
                value: _firstOrder,
                onChanged: (v) => _set(() => _firstOrder = v),
              ),
            ),
          ],
        ),
        FormSection(
          title: 'Who and what it is for',
          columns: 1,
          children: [
            DropdownButtonFormField<CouponScope>(
              initialValue: _scope,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Applies to'),
              items: [
                for (final s in CouponScope.values)
                  DropdownMenuItem(value: s, child: Text(s.label)),
              ],
              onChanged: (s) {
                if (s != null) _set(() => _scope = s);
              },
            ),
            if (_scope == CouponScope.products)
              _chips(
                _products,
                (p) => _set(() => _products = [..._products]..remove(p)),
                addLabel: 'Add product',
                onAdd: _addProduct,
                error: _error('productIds'),
              ),
            if (_scope == CouponScope.categories)
              _chips(
                _categories,
                (c) => _set(() => _categories = [..._categories]..remove(c)),
                addLabel: 'Add category',
                onAdd: _addCategory,
                error: _error('categoryIds'),
              ),
            SwitchField(
              label: 'Only chosen customers',
              description: 'Off means every customer can use it',
              value: _specificCustomers,
              onChanged: (v) => _set(() => _specificCustomers = v),
            ),
            if (_specificCustomers)
              _chips(
                _customers,
                (c) => _set(() => _customers = [..._customers]..remove(c)),
                addLabel: 'Add customer',
                onAdd: _addCustomer,
                error: _error('customerIds'),
              ),
          ],
        ),
        FormSection(
          title: 'Availability',
          columns: 1,
          children: [
            SwitchField(
              label: 'Show in the storefront app',
              description: 'Customers see it in their list of coupons',
              value: _public,
              onChanged: (v) => _set(() => _public = v),
            ),
            if (!_editing)
              SwitchField(
                label: 'Active',
                description: 'Off saves it as a draft you can activate later',
                value: _activeNow,
                onChanged: (v) => _set(() => _activeNow = v),
              ),
          ],
        ),
      ],
    );
  }
}
