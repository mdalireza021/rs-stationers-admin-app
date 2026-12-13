import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result.dart';
import '../../../../core/ui/forms/forms.dart';
import '../../../../core/ui/forms/unsaved_changes.dart';
import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../../pictures/presentation/widgets/picture_field.dart';
import '../../domain/entities/push.dart';
import '../../domain/usecases/push_use_cases.dart';
import '../providers/push_providers.dart';
import '../widgets/push_item_fields.dart';
import '../widgets/push_widgets.dart';

/// Writes and sends a campaign: pick who gets it, start from a template or
/// type it, check the audience, send, and follow large sends to the end.
class PushSendTab extends ConsumerStatefulWidget {
  const PushSendTab({super.key});

  @override
  ConsumerState<PushSendTab> createState() => _PushSendTabState();
}

class _PushSendTabState extends ConsumerState<PushSendTab>
    with
        FormSubmitMixin<PushSendTab>,
        AutomaticKeepAliveClientMixin<PushSendTab> {
  PushTarget _target = PushTarget.all;
  int? _customerId;
  String? _customerName;
  final _token = TextEditingController();
  int? _templateId;
  final _title = TextEditingController();
  final _body = TextEditingController();
  String? _image;
  int _itemType = PushItemType.none;
  int? _itemId;

  /// The key of a send that may or may not have reached the server (the
  /// connection dropped). Sending the same message again reuses it, so the
  /// server answers with the first send instead of sending twice. Any edit
  /// drops it.
  String? _retryKey;
  PushNotification? _result;

  @override
  bool get wantKeepAlive => true;

  @override
  String get fallbackLocation => '/push';

  @override
  Iterable<String> get serverFieldKeys => const [
    'target',
    'customerId',
    'subscriptionId',
    'title',
    'body',
    'imageUrl',
    'itemType',
    'itemId',
  ];

  @override
  void dispose() {
    for (final c in [_token, _title, _body]) {
      c.dispose();
    }
    super.dispose();
  }

  void _touched() {
    _retryKey = null;
    markDirty();
  }

  void _set(VoidCallback change) {
    setState(change);
    _touched();
  }

  void _applyTemplate(PushTemplate? t) {
    _set(() {
      _templateId = t?.templateId;
      if (t == null) return;
      _title.text = t.input.title;
      _body.text = t.input.body;
      _image = t.input.imageUrl;
      _itemType = t.input.itemType;
      _itemId = t.input.itemId;
    });
  }

  PushSendInput _build() {
    final token = _token.text.trim();
    return PushSendInput(
      target: _target,
      customerId: _target == PushTarget.customer ? _customerId : null,
      subscriptionId: _target == PushTarget.subscription ? token : null,
      title: _title.text.trim(),
      body: _body.text.trim(),
      imageUrl: _image,
      itemType: _itemType,
      itemId: _itemId,
    );
  }

  Future<void> _chooseCustomer() async {
    final picked = await showEntityPicker(
      context,
      title: 'Choose a customer',
      hint: 'Search by name or email',
      selectedId: _customerId,
      search: (q) => searchPushCustomers(ref, q),
    );
    if (picked == null) return;
    _set(() {
      _customerId = picked.id;
      _customerName = picked.name;
    });
    clearFieldError('customerId');
  }

  /// Counts the audience and asks before sending. Returns false to stop.
  Future<bool> _confirmAudience(PushSendInput input) async {
    final r = await runBusy(
      () => ref.read(getPushAudienceUseCaseProvider)(input),
    );
    if (!mounted || r == null) return false;
    switch (r) {
      case Err(failure: final f):
        setState(() => failure = f);
        return false;
      case Ok(value: 0):
        await showDialog<void>(
          context: context,
          builder: (c) => AlertDialog(
            icon: const Icon(Icons.phonelink_off_rounded),
            title: const Text('No devices'),
            content: Text(
              _target == PushTarget.all
                  ? 'No Android device has the app registered, so nothing would be sent.'
                  : 'This ${_target == PushTarget.customer ? 'customer has' : 'token is'} '
                        'no registered Android device, so nothing would be sent.',
            ),
            actions: [
              FilledButton(
                onPressed: () => Navigator.pop(c),
                child: const Text('OK'),
              ),
            ],
          ),
        );
        return false;
      case Ok(:final value):
        return confirmDialog(
          context,
          title: 'Send push',
          message:
              'This will reach $value device${value == 1 ? '' : 's'} '
              '(${_target.label.toLowerCase()}). It cannot be recalled.',
          confirm: 'Send',
          icon: Icons.send_rounded,
        );
    }
  }

  Future<void> _send() async {
    if (saving || uploading) return;
    FocusScope.of(context).unfocus();
    if (!await validateAndReveal()) return;
    final input = _build();
    final retrying = _retryKey != null;
    if (!retrying && !await _confirmAudience(input)) return;
    final key = _retryKey ?? const Uuid().v4();
    _retryKey = key;
    final sent = await submit<PushNotification>(
      () => ref.read(sendPushUseCaseProvider)(SendPushParams(input, key)),
      leaveOnSuccess: false,
    );
    if (!mounted) return;
    if (sent == null) {
      final f = failure;
      // Only a lost connection leaves it unknown whether the push went out.
      if (f is! NetworkFailure && f is! ServerFailure) _retryKey = null;
      if (f is ConflictFailure) ref.invalidate(pushEnabledProvider);
      setState(() {});
      return;
    }
    _retryKey = null;
    setState(() => _result = sent);
    ref.invalidate(pushHistoryControllerProvider);
    await _finish(sent);
  }

  /// Sends the remaining batches, then reports how it went.
  Future<void> _finish(PushNotification sent) async {
    var last = sent;
    if (sent.isSending) {
      final r = await showPushProgress(
        context,
        start: sent,
        next: (id) => ref.read(continuePushUseCaseProvider)(id),
      );
      if (!mounted) return;
      if (r != null) {
        last = r.push;
        setState(() => _result = last);
        ref.invalidate(pushHistoryControllerProvider);
        if (r.failure case final f?) {
          AppToast.error(
            context,
            '${f.message} The rest can be sent from the history.',
          );
          return;
        }
        if (r.stopped) {
          AppToast.info(context, 'Stopped. Continue it from the result below.');
          return;
        }
      }
    }
    switch (last.status) {
      case 'sent':
        AppToast.success(context, 'Push sent to ${last.sentCount} device(s)');
      case 'partial':
        AppToast.info(
          context,
          'Sent to ${last.sentCount}; ${last.failedCount} failed',
        );
      case 'failed' || 'skipped':
        AppToast.error(context, 'Nothing was sent. See the reason below.');
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final enabled = ref.watch(pushEnabledProvider).value;
    final off = enabled == false;
    final templates = ref.watch(pushTemplatesProvider).valueOrNull ?? const [];
    final text = Theme.of(context).textTheme;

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
              if (off)
                const Padding(
                  padding: EdgeInsets.only(bottom: Gap.md),
                  child: PushNote(
                    'Push notifications are turned off, so nothing can be sent. '
                    'Turn them on in Settings → Push notifications.',
                    icon: Icons.notifications_off_outlined,
                    warning: true,
                  ),
                ),
              if (_result case final r?)
                Padding(
                  padding: const EdgeInsets.only(bottom: Gap.md),
                  child: PushResultCard(r, onContinue: () => _finish(r)),
                ),
              FormSection(
                title: 'Send to',
                columns: 1,
                children: [
                  SegmentedButton<PushTarget>(
                    segments: [
                      for (final t in PushTarget.values)
                        ButtonSegment(value: t, label: Text(t.label)),
                    ],
                    selected: {_target},
                    onSelectionChanged: saving
                        ? null
                        : (s) => _set(() => _target = s.first),
                  ),
                  if (_target == PushTarget.customer)
                    FormField<int>(
                      key: const ValueKey('push-customer'),
                      validator: (_) =>
                          _customerId == null ? 'Choose a customer' : null,
                      builder: (field) => FieldShell(
                        label: 'Customer',
                        required: true,
                        child: InputDecorator(
                          decoration: InputDecoration(
                            helperText: 'All of their Android devices',
                            error:
                                (field.errorText ?? fieldError('customerId')) ==
                                    null
                                ? null
                                : FieldMessage(
                                    (field.errorText ??
                                        fieldError('customerId'))!,
                                    error: true,
                                  ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _customerId == null
                                      ? 'None chosen'
                                      : '${_customerName ?? 'Customer'} · id $_customerId',
                                ),
                              ),
                              TextButton(
                                onPressed: saving
                                    ? null
                                    : () async {
                                        await _chooseCustomer();
                                        field.didChange(_customerId);
                                      },
                                child: Text(
                                  _customerId == null ? 'Choose…' : 'Change…',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  if (_target == PushTarget.subscription)
                    AppTextField(
                      key: const ValueKey('push-token'),
                      controller: _token,
                      label: 'Device token',
                      required: true,
                      maxLines: 3,
                      minLines: 1,
                      autocorrect: false,
                      helper: "The device's FCM token, from Mobile devices",
                      serverError: fieldError('subscriptionId'),
                      onChanged: (_) => clearFieldError('subscriptionId'),
                    ),
                  if (_target == PushTarget.all)
                    Text(
                      'Every registered Android device. iOS devices are not sent to.',
                      style: text.bodySmall,
                    ),
                ],
              ),
              FormSection(
                title: 'Message',
                columns: 1,
                children: [
                  AppSelectField<int?>(
                    key: ValueKey(
                      'push-template-$_templateId-${templates.length}',
                    ),
                    value: templates.any((t) => t.templateId == _templateId)
                        ? _templateId
                        : null,
                    label: 'Start from a template',
                    helper:
                        'Fills in the fields below; you can still change them',
                    options: [
                      const SelectOption<int?>(null, 'None: write it here'),
                      for (final t in templates)
                        SelectOption<int?>(t.templateId, t.input.name),
                    ],
                    onChanged: saving
                        ? null
                        : (id) => _applyTemplate(
                            templates
                                .where((t) => t.templateId == id)
                                .firstOrNull,
                          ),
                  ),
                  AppTextField(
                    controller: _title,
                    label: 'Title',
                    required: true,
                    maxLength: 100,
                    serverError: fieldError('title'),
                    onChanged: (_) {
                      clearFieldError('title');
                      setState(() {});
                    },
                  ),
                  AppTextField(
                    controller: _body,
                    label: 'Message',
                    required: true,
                    maxLength: 500,
                    maxLines: 4,
                    minLines: 2,
                    serverError: fieldError('body'),
                    onChanged: (_) {
                      clearFieldError('body');
                      setState(() {});
                    },
                  ),
                  PlaceholderWarning(texts: [_title.text, _body.text]),
                  PictureField(
                    label: 'Picture (optional)',
                    url: _image,
                    enabled: !saving,
                    errorText: fieldError('imageUrl'),
                    onBusyChanged: setUploading,
                    onChanged: (u) {
                      _set(() => _image = u);
                      clearFieldError('imageUrl');
                    },
                  ),
                  PushPreview(
                    title: _title.text,
                    body: _body.text,
                    imageUrl: _image,
                  ),
                ],
              ),
              FormSection(
                title: 'Opens',
                columns: 1,
                children: [
                  PushItemFields(
                    itemType: _itemType,
                    itemId: _itemId,
                    enabled: !saving,
                    typeError: fieldError('itemType'),
                    idError: fieldError('itemId'),
                    onChanged: (type, id) {
                      _set(() {
                        _itemType = type;
                        _itemId = id;
                      });
                      clearFieldError('itemType');
                      clearFieldError('itemId');
                    },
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
        onChanged: _touched,
        child: Column(
          children: [
            Expanded(child: form),
            Padding(
              padding: const EdgeInsets.all(Gap.md),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: ContentWidth.form,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (failure != null) FailureBanner(failure!),
                      if (_retryKey != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: Gap.sm),
                          child: Text(
                            'The connection dropped, so it is not known whether it was sent. '
                            'Sending again is safe: it will not be sent twice.',
                            style: text.bodySmall,
                          ),
                        ),
                      SubmitButton(
                        label: off
                            ? 'Push is turned off'
                            : _retryKey != null
                            ? 'Try again'
                            : 'Send',
                        icon: Icons.send_rounded,
                        busy: saving,
                        onPressed: off || uploading ? null : _send,
                        expand: true,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
