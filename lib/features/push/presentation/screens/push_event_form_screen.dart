import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/result.dart';
import '../../../../core/ui/forms/forms.dart';
import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/push.dart';
import '../../domain/usecases/push_use_cases.dart';
import '../providers/push_providers.dart';
import '../widgets/push_widgets.dart';

/// Rewords one order event's push, switches it off, or resets it.
class PushEventFormScreen extends ConsumerWidget {
  const PushEventFormScreen({super.key, required this.event});
  final String event;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(pushEventTemplateProvider(event))
      .when(
        loading: () => Scaffold(
          appBar: AppBar(title: const Text('Order push')),
          body: const FormSkeleton(),
        ),
        error: (e, _) => Scaffold(
          appBar: AppBar(title: const Text('Order push')),
          body: ErrorState(
            error: e,
            onRetry: () => ref.invalidate(pushEventTemplatesProvider),
          ),
        ),
        data: (t) => _EventForm(t),
      );
}

class _EventForm extends ConsumerStatefulWidget {
  const _EventForm(this.loaded);
  final PushEventTemplate loaded;

  @override
  ConsumerState<_EventForm> createState() => _EventFormState();
}

class _EventFormState extends ConsumerState<_EventForm>
    with FormSubmitMixin<_EventForm> {
  late PushEventTemplate _t = widget.loaded;
  late final _title = TextEditingController(text: _t.title);
  late final _body = TextEditingController(text: _t.body);
  late bool _enabled = _t.enabled;

  /// The field the placeholder chips insert into.
  TextEditingController? _lastFocused;

  @override
  String get fallbackLocation => '/push';

  @override
  Iterable<String> get serverFieldKeys => const ['title', 'body', 'enabled'];

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  void _load(PushEventTemplate t) {
    _t = t;
    _title.text = t.title;
    _body.text = t.body;
    _enabled = t.enabled;
  }

  void _insert(String placeholder) {
    final c = _lastFocused ?? _body;
    final text = '{{$placeholder}}';
    final sel = c.selection;
    final start = sel.isValid ? sel.start : c.text.length;
    final end = sel.isValid ? sel.end : c.text.length;
    c.value = TextEditingValue(
      text: c.text.replaceRange(start, end, text),
      selection: TextSelection.collapsed(offset: start + text.length),
    );
    setState(() {});
    markDirty();
  }

  void _afterSave(PushEventTemplate saved) {
    setState(() => _load(saved));
    ref.invalidate(pushEventTemplatesProvider);
  }

  Future<void> _save() => submit<PushEventTemplate>(
    () => ref.read(savePushEventTemplateUseCaseProvider)(
      SavePushEventTemplateParams(
        _t.event,
        PushEventTemplateInput(
          title: _title.text.trim(),
          body: _body.text.trim(),
          enabled: _enabled,
        ),
      ),
    ),
    successMessage: 'Order push saved',
    onSuccess: _afterSave,
  );

  Future<void> _reset() async {
    if (!await confirmDialog(
      context,
      title: 'Reset to default',
      message:
          'The "${_t.label}" push goes back to the built-in wording and is switched on.',
      confirm: 'Reset',
      icon: Icons.restart_alt_rounded,
    )) {
      return;
    }
    final r = await runBusy(
      () => ref.read(resetPushEventTemplateUseCaseProvider)(_t.event),
    );
    if (!mounted || r == null) return;
    switch (r) {
      case Ok(:final value):
        withoutDirtying(() => _afterSave(value));
        AppToast.success(context, 'Order push reset');
      case Err(:final failure):
        AppToast.error(context, failure.message);
    }
  }

  Widget _textField(
    TextEditingController c,
    String label,
    String key,
    int max, {
    int maxLines = 1,
  }) => Focus(
    onFocusChange: (f) {
      if (f) _lastFocused = c;
    },
    child: AppTextField(
      controller: c,
      label: label,
      required: true,
      maxLength: max,
      maxLines: maxLines,
      minLines: maxLines > 1 ? 2 : null,
      serverError: fieldError(key),
      onChanged: (_) {
        clearFieldError(key);
        setState(() {});
      },
    ),
  );

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final usesTotal = '${_title.text} ${_body.text}'.contains('{{total}}');
    return AppFormScaffold(
      section: 'Push notifications',
      title: 'Order push: ${_t.label}',
      subtitle: 'Sent when ${_t.description.toLowerCase()}',
      formKey: formKey,
      saving: saving,
      dirty: dirty,
      failure: failure,
      onChanged: markDirty,
      onSave: _save,
      onLeave: leave,
      menu: [
        if (_t.customized)
          FormMenuAction(
            'Reset to default',
            _reset,
            icon: Icons.restart_alt_rounded,
          ),
      ],
      children: [
        FormSection(
          title: 'Sending',
          columns: 1,
          children: [
            SwitchField(
              label: 'Send this push',
              description: _enabled
                  ? 'Customers with the app get it for this event'
                  : 'Off: nothing is sent for this event; the others still send',
              value: _enabled,
              onChanged: saving
                  ? null
                  : (v) {
                      setState(() => _enabled = v);
                      markDirty();
                    },
            ),
            Text(
              'Opens the order in the app. That cannot be changed.',
              style: text.bodySmall,
            ),
          ],
        ),
        FormSection(
          title: 'Wording',
          columns: 1,
          description: _t.customized
              ? 'Customized. Reset it from the menu to use the default again.'
              : 'The built-in default.',
          children: [
            _textField(_title, 'Title', 'title', 100),
            _textField(_body, 'Message', 'body', 500, maxLines: 4),
            Wrap(
              spacing: Gap.sm,
              runSpacing: Gap.sm,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('Insert:', style: text.labelLarge),
                for (final p in orderPushPlaceholders)
                  ActionChip(
                    label: Text('{{$p}}'),
                    onPressed: saving ? null : () => _insert(p),
                  ),
              ],
            ),
            Text(
              '{{orderNumber}} becomes RS-000007, {{customerName}} the shipping '
              'name, {{total}} the order total with currency.',
              style: text.bodySmall,
            ),
            PlaceholderWarning(
              texts: [_title.text, _body.text],
              allowed: orderPushPlaceholders,
            ),
            if (usesTotal)
              const PushNote(
                'Push text shows on a locked phone: anyone nearby can read the order total.',
                icon: Icons.lock_open_rounded,
                warning: true,
              ),
            PushPreview(title: _title.text, body: _body.text),
          ],
        ),
      ],
    );
  }
}
