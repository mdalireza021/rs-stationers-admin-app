import 'package:flutter/material.dart';

import '../../../../core/ui/paged_list.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/customer_summary.dart';
import '../providers/customers_providers.dart';

class CustomersScreen extends StatelessWidget {
  const CustomersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PagedListScreen<CustomerSummary>(
      provider: customersControllerProvider,
      searchHint: 'Search name, email, phone or id',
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
      itemBuilder: (context, item) => ListCard(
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
