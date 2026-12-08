import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/ui/paged_list.dart';
import '../../../../core/ui/widgets.dart';
import '../../../exports/domain/entities/export_target.dart';
import '../../../exports/presentation/widgets/export_csv_button.dart';
import '../../domain/entities/customer_summary.dart';
import '../providers/customers_providers.dart';

class CustomersScreen extends ConsumerWidget {
  const CustomersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PagedListScreen<CustomerSummary>(
      provider: customersControllerProvider,
      actions: [
        ExportCsvButton(
          target: ExportTarget.customers,
          params: () =>
              ref.read(customersControllerProvider.notifier).currentParams,
        ),
      ],
      searchHint: 'Search name, email, phone or id',
      onRowTap: (c) => context.push('/customers/${c.customerId}'),
      filters: [
        FilterSpec(
          key: 'role',
          label: 'Role',
          options: {'Administrators': 'Admins', 'Registered': 'Registered'},
        ),
        FilterSpec(
          key: 'active',
          label: 'Active',
          options: {'true': 'Active', 'false': 'Inactive'},
        ),
      ],
      columns: [
        TableColumnSpec.text<CustomerSummary>(
          'Name',
          (c) => c.displayName,
          flex: 3,
          strong: true,
        ),
        TableColumnSpec.text<CustomerSummary>(
          'Email',
          (c) => c.email ?? '—',
          flex: 4,
        ),
        TableColumnSpec.text<CustomerSummary>(
          'Phone',
          (c) => c.phone ?? '—',
          flex: 2,
        ),
        TableColumnSpec<CustomerSummary>(
          'Status',
          (_, c) => Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              if (c.roles.contains('Administrators'))
                const StatusBadge('Admin', tone: BadgeTone.info),
              if (c.deleted)
                const StatusBadge('Deleted', tone: BadgeTone.danger)
              else if (c.lockedOut)
                const StatusBadge('Locked', tone: BadgeTone.warning)
              else if (!c.active)
                const StatusBadge('Inactive')
              else
                const StatusBadge('Active', tone: BadgeTone.success),
            ],
          ),
          flex: 3,
        ),
      ],
      itemBuilder: (context, item) => ListCard(
        onTap: () => context.push('/customers/${item.customerId}'),
        title: item.displayName,
        subtitle: [item.email, item.phone].whereType<String>().join(' · '),
        leading: CircleAvatar(
          child: Text(item.displayName.characters.first.toUpperCase()),
        ),
        trailing: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          spacing: 4,
          children: [
            if (item.roles.contains('Administrators'))
              const StatusBadge('Admin', tone: BadgeTone.info),
            if (item.deleted)
              const StatusBadge('Deleted', tone: BadgeTone.danger)
            else if (item.lockedOut)
              const StatusBadge('Locked', tone: BadgeTone.warning)
            else if (!item.active)
              const StatusBadge('Inactive', tone: BadgeTone.neutral),
          ],
        ),
      ),
    );
  }
}
