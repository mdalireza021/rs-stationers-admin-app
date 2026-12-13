import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/format.dart';
import '../../../../core/result.dart';
import '../../../../core/ui/page_title.dart';
import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../../addresses/presentation/providers/address_settings_providers.dart';
import '../../domain/entities/customer_address.dart';
import '../../domain/entities/customer_detail.dart';
import '../../domain/usecases/customer_detail_use_cases.dart';
import '../providers/customers_providers.dart';
import '../widgets/address_place_text.dart';

/// A customer's profile and address book.
class CustomerDetailScreen extends ConsumerStatefulWidget {
  const CustomerDetailScreen({super.key, required this.customerId});
  final int customerId;

  @override
  ConsumerState<CustomerDetailScreen> createState() =>
      _CustomerDetailScreenState();
}

class _CustomerDetailScreenState extends ConsumerState<CustomerDetailScreen> {
  bool _busy = false;

  int get _id => widget.customerId;

  void _reload() => ref.invalidate(customerDetailProvider(_id));

  /// Runs a change to the address book, then reloads it.
  Future<void> _apply(
    Future<Result<Object?>> Function() change,
    String done,
  ) async {
    setState(() => _busy = true);
    final r = await change();
    if (!mounted) return;
    setState(() => _busy = false);
    switch (r) {
      case Ok():
        _reload();
        AppToast.success(context, done);
      case Err(:final failure):
        // The address or the customer is gone, or the book changed.
        if (failure is NotFoundFailure || failure is ConflictFailure) _reload();
        AppToast.error(
          context,
          [failure.message, ...failure.details].join(' '),
        );
    }
  }

  Future<void> _makeDefault(CustomerAddress a) async {
    // PUT replaces the whole address, so send it back as it is.
    final settings = await ref.read(addressFormSettingsProvider.future);
    await _apply(
      () => ref.read(saveCustomerAddressUseCaseProvider)(
        SaveCustomerAddressParams(
          _id,
          a.toInput().copyWith(isDefaultAddress: true),
          settings,
          addressId: a.addressId,
        ),
      ),
      'Default address changed',
    );
  }

  Future<void> _delete(CustomerAddress a) async {
    if (!await confirmDialog(
      context,
      title: 'Delete address',
      message:
          '"${a.fullName}" (${a.addressType.label}) leaves the address book. '
          'Orders already placed keep their address.',
      confirm: 'Delete',
      destructive: true,
      icon: Icons.delete_outline_rounded,
    )) {
      return;
    }
    await _apply(
      () => ref.read(deleteCustomerAddressUseCaseProvider)(
        DeleteCustomerAddressParams(_id, a.addressId),
      ),
      'Address deleted',
    );
  }

  @override
  Widget build(BuildContext context) {
    final detail = ref.watch(customerDetailProvider(_id));
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/customers'),
        ),
        title: PageTitle(
          detail.valueOrNull?.displayName ?? 'Customer',
          section: 'Customers',
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _reload,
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
        loading: () => const DetailSkeleton(rows: 8),
        error: (e, _) => ErrorState(error: e, onRetry: _reload),
        data: (c) => _Body(
          customer: c,
          busy: _busy,
          onAdd: () => context.push('/customers/$_id/addresses/new'),
          onEdit: (a) =>
              context.push('/customers/$_id/addresses/${a.addressId}'),
          onMakeDefault: _makeDefault,
          onDelete: _delete,
        ),
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({
    required this.customer,
    required this.busy,
    required this.onAdd,
    required this.onEdit,
    required this.onMakeDefault,
    required this.onDelete,
  });
  final CustomerDetail customer;
  final bool busy;
  final VoidCallback onAdd;
  final ValueChanged<CustomerAddress> onEdit, onMakeDefault, onDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = customer;
    final t = Theme.of(context);
    final max = ref
        .watch(addressFormSettingsProvider)
        .valueOrNull
        ?.addressMaxPerCustomer;
    final full = max != null && c.addresses.length >= max;
    return ListView(
      padding: const EdgeInsets.all(Gap.md),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: ContentWidth.form),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(Gap.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: Gap.xs,
                      children: [
                        Text(c.displayName, style: t.textTheme.titleMedium),
                        if (c.email != null) Text(c.email!),
                        if (c.phone != null) Text(c.phone!),
                        Text(
                          'Joined ${formatDhakaDate(c.createdAt)}',
                          style: t.textTheme.bodySmall,
                        ),
                        Wrap(
                          spacing: 4,
                          runSpacing: 4,
                          children: [
                            if (c.roles.contains('Administrators'))
                              const StatusBadge('Admin', tone: BadgeTone.info),
                            if (c.deleted)
                              const StatusBadge(
                                'Deleted',
                                tone: BadgeTone.danger,
                              )
                            else if (c.lockedOut)
                              const StatusBadge(
                                'Locked',
                                tone: BadgeTone.warning,
                              )
                            else if (!c.active)
                              const StatusBadge('Inactive'),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: Gap.md),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        max == null
                            ? 'Addresses (${c.addresses.length})'
                            : 'Addresses (${c.addresses.length} of $max)',
                        style: t.textTheme.titleSmall,
                      ),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: busy || c.deleted || full ? null : onAdd,
                      icon: const Icon(Icons.add_location_alt_outlined),
                      label: const Text('Add address'),
                    ),
                  ],
                ),
                if (full || c.deleted)
                  Padding(
                    padding: const EdgeInsets.only(top: Gap.xs),
                    child: Text(
                      c.deleted
                          ? 'A deleted customer cannot get new addresses.'
                          : 'The address book is full. Delete an address, or '
                                'raise the limit in Address settings.',
                      style: t.textTheme.bodySmall,
                    ),
                  ),
                const SizedBox(height: Gap.sm),
                if (c.addresses.isEmpty)
                  const EmptyState(
                    icon: Icons.location_off_outlined,
                    message: 'No addresses yet',
                  ),
                for (final a in c.addresses)
                  _AddressCard(
                    address: a,
                    busy: busy,
                    editable: !c.deleted,
                    onEdit: () => onEdit(a),
                    onMakeDefault: () => onMakeDefault(a),
                    onDelete: () => onDelete(a),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _AddressCard extends StatelessWidget {
  const _AddressCard({
    required this.address,
    required this.busy,
    required this.editable,
    required this.onEdit,
    required this.onMakeDefault,
    required this.onDelete,
  });
  final CustomerAddress address;
  final bool busy, editable;
  final VoidCallback onEdit, onMakeDefault, onDelete;

  @override
  Widget build(BuildContext context) {
    final a = address;
    final t = Theme.of(context);
    final muted = t.textTheme.bodyMedium?.copyWith(
      color: t.colorScheme.onSurfaceVariant,
    );
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: busy || !editable ? null : onEdit,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Gap.md, Gap.sm, Gap.xs, Gap.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: Gap.xs),
                      child: Wrap(
                        spacing: Gap.sm,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(a.fullName, style: t.textTheme.titleSmall),
                          StatusBadge(a.addressType.label),
                          if (a.isDefaultAddress)
                            const StatusBadge(
                              'Default',
                              tone: BadgeTone.success,
                            ),
                        ],
                      ),
                    ),
                    if (a.phone != null) Text(a.phone!, style: muted),
                    if (a.email != null) Text(a.email!, style: muted),
                    if (a.streetAddress != null) Text(a.streetAddress!),
                    AddressPlaceText(
                      districtId: a.districtId,
                      cityId: a.cityId,
                    ),
                    if (a.zipPostalCode != null) Text(a.zipPostalCode!),
                  ],
                ),
              ),
              if (editable)
                PopupMenuButton<String>(
                  enabled: !busy,
                  tooltip: 'Address actions',
                  onSelected: (v) => switch (v) {
                    'edit' => onEdit(),
                    'default' => onMakeDefault(),
                    _ => onDelete(),
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(value: 'edit', child: Text('Edit')),
                    if (!a.isDefaultAddress)
                      const PopupMenuItem(
                        value: 'default',
                        child: Text('Make default'),
                      ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Text(
                        'Delete',
                        style: TextStyle(color: t.colorScheme.error),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
