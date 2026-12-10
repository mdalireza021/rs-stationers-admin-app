import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/permissions.dart';
import '../../../../core/ui/tokens.dart';
import '../providers/shipping_providers.dart';
import 'charge_format.dart';

/// Warns that customers of some published districts cannot order. Shows
/// nothing when there are none, or when they cannot be read.
class UnmappedDistrictsCard extends ConsumerWidget {
  const UnmappedDistrictsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(deniedPermissionsProvider).contains('ManageShipping')) {
      return const SizedBox.shrink();
    }
    final async = ref.watch(unmappedDistrictsProvider);
    final districts = async.hasValue ? async.requireValue : const [];
    if (districts.isEmpty) return const SizedBox.shrink();
    final s = Theme.of(context).colorScheme;
    return Card(
      color: s.errorContainer,
      margin: const EdgeInsets.only(bottom: Gap.md),
      child: ListTile(
        leading: Icon(Icons.local_shipping_outlined, color: s.onErrorContainer),
        title: Text(
          '${formatDistrictCount(districts.length)} without a shipping method',
          style: TextStyle(color: s.onErrorContainer),
        ),
        subtitle: Text(
          'Customers there cannot order.',
          style: TextStyle(color: s.onErrorContainer),
        ),
        trailing: Icon(Icons.chevron_right, color: s.onErrorContainer),
        onTap: () => context.push('/shipping/districts?unmapped=true'),
      ),
    );
  }
}
