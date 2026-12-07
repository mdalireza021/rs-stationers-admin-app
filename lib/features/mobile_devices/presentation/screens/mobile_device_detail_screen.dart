import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/format.dart';
import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/mobile_device.dart';
import '../providers/mobile_devices_providers.dart';

class MobileDeviceDetailScreen extends ConsumerWidget {
  const MobileDeviceDetailScreen({super.key, required this.mobileDeviceId});
  final int mobileDeviceId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = mobileDeviceProvider(mobileDeviceId);

    // Two records of one phone can be merged, so a 404 means this one is gone:
    // go back to a fresh list.
    ref.listen(provider, (_, next) {
      if (next.isLoading || next.error is! NotFoundFailure) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This device record no longer exists.')),
      );
      ref.read(mobileDevicesControllerProvider.notifier).refresh();
      context.canPop() ? context.pop() : context.go('/mobile-devices');
    });

    return Scaffold(
      appBar: AppBar(title: const Text('Mobile device')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ref
              .watch(provider)
              .when(
                loading: () => const SkeletonList(count: 6),
                error: (e, _) => ErrorState(
                  error: e,
                  onRetry: () => ref.invalidate(provider),
                ),
                data: (device) => _Fields(device),
              ),
        ),
      ),
    );
  }
}

class _Fields extends StatelessWidget {
  const _Fields(this.device);
  final MobileDevice device;

  @override
  Widget build(BuildContext context) {
    Widget row(String label, String value, {bool copy = false}) => ListTile(
      title: Text(label),
      subtitle: SelectableText(value),
      trailing: copy
          ? IconButton(
              tooltip: 'Copy $label',
              icon: const Icon(Icons.copy),
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: value));
                if (!context.mounted) return;
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text('$label copied')));
              },
            )
          : null,
    );

    return ListView(
      padding: const EdgeInsets.all(Gap.md),
      children: [
        Card(
          child: Column(
            children: ListTile.divideTiles(
              context: context,
              tiles: [
                row('Record ID', '${device.mobileDeviceId}'),
                row('Customer type', device.customerType),
                if (!device.isGuest) ...[
                  row('Customer ID', '${device.customerId ?? '-'}'),
                  row('Customer email', device.customerEmail ?? 'No email'),
                ],
                row('Device type', device.deviceTypeName),
                row('Device ID', device.deviceId, copy: true),
                row('Subscription ID', device.subscriptionId, copy: true),
                row('Created on', formatDhakaDateTime(device.createdOn)),
                row('Updated on', formatDhakaDateTime(device.updatedOn)),
              ],
            ).toList(),
          ),
        ),
      ],
    );
  }
}
