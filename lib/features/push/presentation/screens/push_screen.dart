import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/permissions.dart';
import '../../../../core/ui/tokens.dart';
import '../../../firebase_service_account/presentation/providers/firebase_service_account_providers.dart';
import '../../../firebase_service_account/presentation/widgets/firebase_service_account_card.dart';
import '../providers/push_providers.dart';
import '../widgets/push_widgets.dart';
import 'push_history_tab.dart';
import 'push_order_events_tab.dart';
import 'push_send_tab.dart';
import 'push_templates_tab.dart';

/// Push notifications: send a campaign, see what went out, keep campaign
/// templates and word the order updates. Shown inside the shell.
class PushScreen extends ConsumerWidget {
  const PushScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => DefaultTabController(
    length: 4,
    child: Column(
      children: [
        const _PushStatusStrip(),
        const TabBar(
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          tabs: [
            Tab(text: 'Send'),
            Tab(text: 'History'),
            Tab(text: 'Templates'),
            Tab(text: 'Order updates'),
          ],
        ),
        const Divider(height: 1),
        const Expanded(
          child: TabBarView(
            children: [
              PushSendTab(),
              PushHistoryTab(),
              PushTemplatesTab(),
              PushOrderEventsTab(),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Says why nothing would go out: push switched off, or no Firebase key.
/// Each check runs only for an account allowed to read it.
class _PushStatusStrip extends ConsumerWidget {
  const _PushStatusStrip();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final denied = ref.watch(deniedPermissionsProvider);
    final canSettings = !denied.contains('ManageSettings');
    final canKey = !denied.contains('ManageFirebaseServiceAccount');
    final notes = <Widget>[];

    if (canKey) {
      final status = ref.watch(firebaseServiceAccountProvider).valueOrNull;
      if (status != null && !status.configured) {
        notes.add(
          PushNote(
            'No Firebase service account is uploaded: every send fails with PUSH_UNAVAILABLE.',
            icon: Icons.key_off_rounded,
            warning: true,
            action: TextButton(
              onPressed: () => showFirebaseServiceAccountSheet(context),
              child: const Text('Upload'),
            ),
          ),
        );
      }
    }
    if (canSettings) {
      // Null when unknown: then nothing is claimed.
      final on = ref.watch(pushEnabledProvider).value;
      if (on == false) {
        notes.add(
          PushNote(
            'Push notifications are turned off: no order update or campaign is sent.',
            icon: Icons.notifications_off_outlined,
            warning: true,
            action: TextButton(
              onPressed: () => context.go('/push-settings'),
              child: const Text('Settings'),
            ),
          ),
        );
      }
    }
    if (notes.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(Gap.md, Gap.md, Gap.md, 0),
      child: Column(spacing: Gap.sm, children: notes),
    );
  }
}
