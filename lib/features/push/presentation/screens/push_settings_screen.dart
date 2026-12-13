import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/permissions.dart';
import '../../../../core/ui/forms/forms.dart';
import '../../../../core/ui/forms/unsaved_changes.dart';
import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../../firebase_service_account/presentation/providers/firebase_service_account_providers.dart';
import '../../../firebase_service_account/presentation/widgets/firebase_service_account_card.dart';
import '../../domain/entities/push.dart';
import '../providers/push_providers.dart';
import '../widgets/push_widgets.dart';

/// The push on/off switch. Shown inside the shell, which provides the app bar.
class PushSettingsScreen extends ConsumerWidget {
  const PushSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(pushSettingsProvider)
      .when(
        loading: () => const FormSkeleton(),
        error: (e, _) => ErrorState(
          error: e,
          onRetry: () => ref.invalidate(pushSettingsProvider),
        ),
        data: (s) => _SettingsForm(s),
      );
}

class _SettingsForm extends ConsumerStatefulWidget {
  const _SettingsForm(this.loaded);
  final PushSettings loaded;

  @override
  ConsumerState<_SettingsForm> createState() => _SettingsFormState();
}

class _SettingsFormState extends ConsumerState<_SettingsForm>
    with FormSubmitMixin<_SettingsForm> {
  late bool _enabled = widget.loaded.pushEnabled;

  @override
  String get fallbackLocation => '/push-settings';

  @override
  Iterable<String> get serverFieldKeys => const ['pushEnabled'];

  Future<void> _save() => submit<PushSettings>(
    () => ref.read(savePushSettingsUseCaseProvider)(
      PushSettings(pushEnabled: _enabled),
    ),
    leaveOnSuccess: false,
    successMessage: 'Push settings saved',
    onSuccess: (saved) {
      setState(() => _enabled = saved.pushEnabled);
      // The push screens read it to enable Send.
      ref.invalidate(pushEnabledProvider);
    },
  );

  @override
  Widget build(BuildContext context) {
    final canKey = !ref
        .watch(deniedPermissionsProvider)
        .contains('ManageFirebaseServiceAccount');
    final key = canKey
        ? ref.watch(firebaseServiceAccountProvider).valueOrNull
        : null;

    final unsaved = ref.watch(unsavedChangesProvider.notifier);
    if (ref.read(unsavedChangesProvider) != dirty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unsaved.state = dirty;
      });
    }

    final form = SingleChildScrollView(
      padding: const EdgeInsets.all(Gap.md),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: ContentWidth.form),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FormSection(
                title: 'Push notifications',
                description:
                    'Order updates and campaigns go to Android phones with the '
                    'storefront app. Off sends nothing at all.',
                columns: 1,
                children: [
                  SwitchField(
                    label: 'Send push notifications',
                    description: _enabled
                        ? 'On: order updates and campaigns are sent'
                        : 'Off: no order update or campaign is sent',
                    value: _enabled,
                    onChanged: saving
                        ? null
                        : (v) {
                            setState(() => _enabled = v);
                            markDirty();
                          },
                  ),
                  if (key != null && !key.configured)
                    PushNote(
                      'A Firebase service account key must be uploaded first. '
                      'Without it every send fails.',
                      icon: Icons.key_off_rounded,
                      warning: true,
                      action: TextButton(
                        onPressed: () =>
                            showFirebaseServiceAccountSheet(context),
                        child: const Text('Upload'),
                      ),
                    ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () => context.go('/push'),
                      icon: const Icon(Icons.campaign_outlined),
                      label: const Text('Open push notifications'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    return UnsavedChangesGuard(
      dirty: dirty,
      onLeave: () => context.go('/'),
      child: Form(
        key: formKey,
        child: Column(
          children: [
            Expanded(child: form),
            Padding(
              padding: const EdgeInsets.all(Gap.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (failure != null) FailureBanner(failure!),
                  SubmitButton(
                    label: 'Save',
                    busy: saving,
                    onPressed: _save,
                    expand: true,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
