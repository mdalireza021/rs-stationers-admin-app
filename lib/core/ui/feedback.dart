import 'package:material_ui/material_ui.dart';

import '../error/failures.dart';
import 'tokens.dart';

enum ToastKind { success, error, info }

/// One place for transient messages, so every screen looks and words them alike.
abstract final class AppToast {
  static void success(
    BuildContext context,
    String message, {
    SnackBarAction? action,
  }) => show(context, message, kind: ToastKind.success, action: action);

  static void error(
    BuildContext context,
    String message, {
    SnackBarAction? action,
  }) => show(context, message, kind: ToastKind.error, action: action);

  static void info(
    BuildContext context,
    String message, {
    SnackBarAction? action,
  }) => show(context, message, kind: ToastKind.info, action: action);

  /// Shows a [Failure]'s message, falling back to [fallback] for other errors.
  static void failure(
    BuildContext context,
    Object error, {
    String fallback = 'Something went wrong.',
  }) => show(
    context,
    error is Failure ? error.message : fallback,
    kind: ToastKind.error,
  );

  static void show(
    BuildContext context,
    String message, {
    ToastKind kind = ToastKind.info,
    SnackBarAction? action,
  }) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    final theme = Theme.of(context);
    // A snackbar has the inverse background, so its icons need the tones of
    // the opposite theme.
    final dark = theme.brightness == Brightness.dark;
    final (icon, iconColor) = switch (kind) {
      ToastKind.success => (
        Icons.check_circle_rounded,
        dark ? const Color(0xFF1B6B3A) : const Color(0xFF6FD99A),
      ),
      ToastKind.error => (
        Icons.error_rounded,
        dark ? const Color(0xFFBA1A1A) : const Color(0xFFFFB4AB),
      ),
      ToastKind.info => (Icons.info_rounded, theme.colorScheme.inversePrimary),
    };
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: kind == ToastKind.error
              ? const Duration(seconds: 6)
              : const Duration(seconds: 4),
          action: action,
          content: Row(
            children: [
              Icon(icon, size: IconSizes.md, color: iconColor),
              const SizedBox(width: Gap.sm + 4),
              Expanded(child: Text(message)),
            ],
          ),
        ),
      );
  }
}

/// Asks before an action. With [destructive] the confirm button is red; with
/// [requireText] the user must type that word first (for irreversible actions).
Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirm = 'Confirm',
  String cancel = 'Cancel',
  bool destructive = false,
  String? requireText,
  IconData? icon,
}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => _ConfirmDialog(
      title: title,
      message: message,
      confirm: confirm,
      cancel: cancel,
      destructive: destructive,
      requireText: requireText,
      icon: icon,
    ),
  );
  return r ?? false;
}

class _ConfirmDialog extends StatefulWidget {
  const _ConfirmDialog({
    required this.title,
    required this.message,
    required this.confirm,
    required this.cancel,
    required this.destructive,
    required this.requireText,
    required this.icon,
  });
  final String title, message, confirm, cancel;
  final bool destructive;
  final String? requireText;
  final IconData? icon;

  @override
  State<_ConfirmDialog> createState() => _ConfirmDialogState();
}

class _ConfirmDialogState extends State<_ConfirmDialog> {
  final _typed = TextEditingController();

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  bool get _ok =>
      widget.requireText == null || _typed.text.trim() == widget.requireText;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AlertDialog(
      icon: widget.icon == null
          ? null
          : Icon(
              widget.icon,
              color: widget.destructive ? scheme.error : scheme.primary,
            ),
      title: Text(widget.title),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.message),
            if (widget.requireText != null) ...[
              const SizedBox(height: Gap.md),
              Text('Type ${widget.requireText} to confirm.'),
              const SizedBox(height: Gap.sm),
              TextField(
                controller: _typed,
                autofocus: true,
                onChanged: (_) => setState(() {}),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(widget.cancel),
        ),
        FilledButton(
          style: widget.destructive
              ? FilledButton.styleFrom(
                  backgroundColor: scheme.error,
                  foregroundColor: scheme.onError,
                )
              : null,
          onPressed: _ok ? () => Navigator.pop(context, true) : null,
          child: Text(widget.confirm),
        ),
      ],
    );
  }
}
