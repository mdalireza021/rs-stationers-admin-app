import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/format.dart';
import '../../../../core/permissions.dart';
import '../../../../core/ui/paged_list.dart';
import '../../../../core/ui/widgets.dart';
import '../../../../core/ui/tokens.dart';
import '../../../firebase_service_account/presentation/widgets/firebase_service_account_card.dart';
import '../../domain/entities/mobile_device.dart';
import '../providers/mobile_devices_providers.dart';

String _short(String token) =>
    token.length <= 16 ? token : '${token.substring(0, 16)}…';

class MobileDevicesScreen extends ConsumerWidget {
  const MobileDevicesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final credentials = !ref
        .watch(deniedPermissionsProvider)
        .contains('ManageFirebaseServiceAccount');
    return PagedListScreen<MobileDevice>(
      provider: mobileDevicesControllerProvider,
      searchHint: 'Search from the start of the value',
      emptyMessage: 'No devices found',
      emptyIcon: Icons.phone_android_rounded,
      actions: [
        if (credentials && Breakpoints.isWide(context))
          OutlinedButton.icon(
            onPressed: () => showFirebaseServiceAccountSheet(context),
            icon: const Icon(Icons.key_rounded),
            label: const Text('Push credentials'),
          )
        else if (credentials)
          IconButton(
            tooltip: 'Push credentials',
            onPressed: () => showFirebaseServiceAccountSheet(context),
            icon: const Icon(Icons.key_rounded),
          ),
      ],
      filters: const [
        FilterSpec(
          key: searchByKey,
          label: 'Search by',
          options: {'email': 'Email', 'subscriptionId': 'Subscription ID'},
          required: true,
        ),
        FilterSpec(
          key: 'deviceType',
          label: 'Device',
          options: {'5': 'Android', '10': 'iOS', '20': 'Others'},
        ),
      ],
      onRowTap: (d) => context.push('/mobile-devices/${d.mobileDeviceId}'),
      columns: [
        TableColumnSpec.text<MobileDevice>(
          'Email',
          (d) => d.customerEmail ?? 'No email',
          flex: 4,
          strong: true,
        ),
        TableColumnSpec.text<MobileDevice>(
          'Token',
          (d) => _short(d.subscriptionId),
          flex: 3,
        ),
        TableColumnSpec<MobileDevice>(
          'Device',
          (_, d) => StatusBadge(d.deviceTypeName, tone: BadgeTone.info),
          flex: 2,
        ),
        TableColumnSpec<MobileDevice>(
          'Customer',
          (_, d) => StatusBadge(d.customerType),
          flex: 2,
        ),
        TableColumnSpec.text<MobileDevice>(
          'Updated',
          (d) => formatDhakaDateTime(d.updatedOn),
          flex: 3,
        ),
      ],
      itemBuilder: (context, item) => ListCard(
        onTap: () => context.push('/mobile-devices/${item.mobileDeviceId}'),
        title: item.customerEmail ?? 'No email',
        subtitle:
            'Updated ${formatDhakaDateTime(item.updatedOn)}\n'
            'Token ${_short(item.subscriptionId)}',
        trailing: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          spacing: 4,
          children: [
            StatusBadge(item.deviceTypeName, tone: BadgeTone.info),
            StatusBadge(item.customerType),
          ],
        ),
      ),
    );
  }
}
