import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/format.dart';
import '../../../../core/ui/paged_list.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/mobile_device.dart';
import '../providers/mobile_devices_providers.dart';

String _short(String token) =>
    token.length <= 16 ? token : '${token.substring(0, 16)}…';

class MobileDevicesScreen extends StatelessWidget {
  const MobileDevicesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PagedListScreen<MobileDevice>(
      provider: mobileDevicesControllerProvider,
      searchHint: 'Search from the start of the value',
      emptyMessage: 'No devices found',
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
