import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

/// Shows [builder]'s [AppDialog]: a bottom sheet on a phone, so fields sit
/// above the keyboard and buttons are in thumb reach; a centered dialog on
/// wider screens.
Future<T?> showAppDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool dismissible = true,
}) {
  if (Breakpoints.isCompact(context)) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      isDismissible: dismissible,
      enableDrag: dismissible,
      builder: (c) => _AsSheet(child: builder(c)),
    );
  }
  return showDialog<T>(
    context: context,
    barrierDismissible: dismissible,
    builder: builder,
  );
}

/// Shows a list of choices and returns the one tapped: a bottom sheet on a
/// phone, a simple dialog elsewhere.
Future<T?> showChoiceDialog<T>({
  required BuildContext context,
  required String title,
  required List<(T value, String label)> choices,
  T? selected,
}) => showAppDialog<T>(
  context: context,
  builder: (c) => AppDialog(
    title: title,
    flush: true,
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (v, label) in choices)
          ListTile(
            title: Text(label),
            selected: v == selected,
            shape: const RoundedRectangleBorder(),
            contentPadding: const EdgeInsets.symmetric(horizontal: Gap.lg),
            trailing: v == selected ? const Icon(Icons.check_rounded) : null,
            onTap: () => Navigator.of(c).pop(v),
          ),
      ],
    ),
  ),
);

class _AsSheet extends InheritedWidget {
  const _AsSheet({required super.child});

  static bool of(BuildContext c) =>
      c.dependOnInheritedWidgetOfExactType<_AsSheet>() != null;

  @override
  bool updateShouldNotify(_AsSheet old) => false;
}

/// The frame of every dialog: a title (and [subtitle]), scrolling [content],
/// and [actions] at the bottom, the primary one last. Open it with
/// [showAppDialog] so phones get it as a bottom sheet.
class AppDialog extends StatelessWidget {
  const AppDialog({
    super.key,
    required this.title,
    required this.content,
    this.actions = const [],
    this.subtitle,
    this.icon,
    this.destructive = false,
    this.maxWidth = 480,
    this.scrollable = true,
    this.flush = false,
  });
  final String title;
  final String? subtitle;
  final IconData? icon;
  final bool destructive;
  final Widget content;
  final List<Widget> actions;
  final double maxWidth;

  /// Off when [content] scrolls itself (a list with a fixed height).
  final bool scrollable;

  /// Content runs edge to edge (lists of tiles).
  final bool flush;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final s = t.colorScheme;
    final header = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: (destructive ? s.error : s.primary).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(Radii.sm + 2),
            ),
            child: Icon(
              icon,
              size: IconSizes.md + 2,
              color: destructive ? s.error : s.primary,
            ),
          ),
          const SizedBox(height: Gap.sm + 4),
        ],
        Text(title, style: t.textTheme.titleLarge),
        if (subtitle != null) ...[
          const SizedBox(height: Gap.xs),
          Text(
            subtitle!,
            style: t.textTheme.bodyMedium?.copyWith(color: s.onSurfaceVariant),
          ),
        ],
      ],
    );
    final hPad = flush ? 0.0 : Gap.lg;

    if (_AsSheet.of(context)) {
      final body = Padding(
        padding: EdgeInsets.fromLTRB(hPad, 0, hPad, Gap.md),
        child: content,
      );
      return Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(Gap.lg, 0, Gap.lg, Gap.md),
              child: header,
            ),
            Flexible(
              child: scrollable ? SingleChildScrollView(child: body) : body,
            ),
            if (actions.isNotEmpty)
              DecoratedBox(
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: s.outlineVariant)),
                ),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      Gap.md,
                      Gap.sm + 2,
                      Gap.md,
                      Gap.sm + 2,
                    ),
                    child: Row(
                      children: [
                        for (var i = 0; i < actions.length; i++) ...[
                          if (i > 0) const SizedBox(width: Gap.sm),
                          Expanded(child: actions[i]),
                        ],
                      ],
                    ),
                  ),
                ),
              )
            else
              SizedBox(height: MediaQuery.paddingOf(context).bottom),
          ],
        ),
      );
    }

    return AlertDialog(
      title: header,
      scrollable: scrollable,
      titlePadding: const EdgeInsets.fromLTRB(Gap.lg, Gap.lg, Gap.lg, 0),
      contentPadding: EdgeInsets.fromLTRB(hPad, Gap.md, hPad, Gap.sm),
      actionsPadding: const EdgeInsets.fromLTRB(
        Gap.lg,
        Gap.sm,
        Gap.lg,
        Gap.lg - 4,
      ),
      content: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth, minWidth: 320),
        child: content,
      ),
      actions: actions,
    );
  }
}
