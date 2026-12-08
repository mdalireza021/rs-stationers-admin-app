import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../error/failures.dart';
import '../../result.dart';
import '../feedback.dart';
import '../tokens.dart';
import 'server_errors.dart';

/// The submit flow every admin form shares:
/// validate → busy → call → success toast and leave, or banner plus field errors.
///
/// Also tracks unsaved edits ([dirty]) so [leave] and the system back gesture
/// can ask before throwing them away (see `AppFormScaffold`).
mixin FormSubmitMixin<W extends StatefulWidget> on State<W> {
  final formKey = GlobalKey<FormState>();

  bool saving = false;
  Failure? failure;
  Map<String, String> _fieldErrors = const {};
  bool _dirty = false;
  bool _validating = false;
  int _uploads = 0;

  bool get dirty => _dirty;

  /// A file upload is still running, so the form's values are not final.
  bool get uploading => _uploads > 0;

  /// Wire to the `onBusyChanged` of upload fields.
  void setUploading(bool busy) {
    if (mounted) setState(() => _uploads += busy ? 1 : -1);
  }

  /// Applies a change the server already has (a quick update), without
  /// counting it as an unsaved edit.
  void withoutDirtying(VoidCallback change) {
    final before = _dirty;
    change();
    if (_dirty != before) setState(() => _dirty = before);
  }

  /// Field keys the server may name in a 400, for [fieldError].
  Iterable<String> get serverFieldKeys => const [];

  /// Where [leave] goes when there is nothing to pop back to.
  String get fallbackLocation;

  /// The server's message for [field] after a failed save, if any.
  String? fieldError(String field) => _fieldErrors[field];

  /// Wire to `Form.onChanged` and to non-field inputs (switches, pickers).
  void markDirty() {
    if (!_dirty) setState(() => _dirty = true);
  }

  /// Drops the server error of [field] once the user edits it.
  void clearFieldError(String field) {
    if (_fieldErrors.containsKey(field)) {
      setState(() => _fieldErrors = {..._fieldErrors}..remove(field));
    }
  }

  /// Validates, runs [action] and handles both outcomes. Returns the value
  /// on success, null otherwise. Double taps while busy are ignored.
  Future<T?> submit<T>(
    Future<Result<T>> Function() action, {
    String? successMessage,
    void Function(T value)? onSuccess,
    bool leaveOnSuccess = true,
  }) async {
    if (saving || uploading || _validating) return null;
    FocusScope.of(context).unfocus();
    if (!await validateAndReveal() || saving) return null;
    setState(() {
      saving = true;
      failure = null;
      _fieldErrors = const {};
    });
    final r = await action();
    if (!mounted) return null;
    switch (r) {
      case Ok(:final value):
        setState(() => saving = false);
        onSuccess?.call(value);
        // After onSuccess: rewriting a field there is not an unsaved edit.
        if (_dirty) setState(() => _dirty = false);
        if (successMessage != null) AppToast.success(context, successMessage);
        if (leaveOnSuccess) leave(force: true);
        return value;
      case Err(failure: final f):
        setState(() {
          saving = false;
          failure = f;
          _fieldErrors = fieldErrorsFrom(f, serverFieldKeys);
        });
        return null;
    }
  }

  /// Runs a secondary action (delete, quick update) with the same busy flag.
  Future<Result<T>?> runBusy<T>(Future<Result<T>> Function() action) async {
    if (saving) return null;
    setState(() => saving = true);
    final r = await action();
    if (mounted) setState(() => saving = false);
    return r;
  }

  /// Validates the form and scrolls to the first invalid field.
  Future<bool> validateAndReveal() async {
    // The server's errors belong to the last attempt. A field still showing
    // one counts as invalid, so drop them and let the fields rebuild first.
    if (_fieldErrors.isNotEmpty) {
      _validating = true;
      setState(() => _fieldErrors = const {});
      await WidgetsBinding.instance.endOfFrame;
      _validating = false;
      if (!mounted) return false;
    }
    final form = formKey.currentState;
    if (form == null) return true;
    final invalid = form.validateGranularly();
    if (invalid.isEmpty) return true;
    final first = _topmost([
      for (final f in invalid)
        if (f.mounted) f.context,
    ]);
    if (first != null && first.mounted) _ensureVisible(first);
    AppToast.error(context, 'Check the highlighted fields');
    return false;
  }

  BuildContext? _topmost(Iterable<BuildContext> contexts) {
    BuildContext? best;
    var bestY = double.infinity;
    for (final c in contexts) {
      final box = c.findRenderObject();
      if (box is! RenderBox || !box.attached) continue;
      final y = box.localToGlobal(Offset.zero).dy;
      if (y < bestY) {
        bestY = y;
        best = c;
      }
    }
    return best ?? (contexts.isEmpty ? null : contexts.first);
  }

  void _ensureVisible(BuildContext c) => Scrollable.ensureVisible(
    c,
    duration: Motion.normal,
    curve: Motion.curve,
    alignment: 0.2,
  );

  /// Goes back (or to [fallbackLocation]), asking first if there are unsaved
  /// edits unless [force].
  Future<void> leave({bool force = false}) async {
    if (!force && dirty && !await confirmDiscard(context)) return;
    if (!mounted) return;
    _dirty = false;
    context.canPop() ? context.pop() : context.go(fallbackLocation);
  }
}

Future<bool> confirmDiscard(BuildContext context) => confirmDialog(
  context,
  title: 'Discard changes?',
  message: 'You have unsaved changes. They will be lost if you leave.',
  confirm: 'Discard',
  cancel: 'Keep editing',
  destructive: true,
);
