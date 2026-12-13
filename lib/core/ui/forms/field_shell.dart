import 'package:material_ui/material_ui.dart';

import '../tokens.dart';

/// The label of a field, drawn above its box. A required field ends in a red
/// asterisk; the plain text still reads `'Label *'`.
class FieldLabel extends StatelessWidget {
  const FieldLabel(
    this.label, {
    super.key,
    this.required = false,
    this.enabled = true,
  });
  final String label;
  final bool required, enabled;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final s = t.colorScheme;
    final style = t.textTheme.labelLarge?.copyWith(
      fontSize: 13.5,
      color: enabled ? s.onSurface : s.onSurface.withValues(alpha: 0.5),
    );
    return Text.rich(
      TextSpan(
        text: label,
        children: [
          if (required)
            TextSpan(
              text: ' *',
              style: TextStyle(color: s.error),
            ),
        ],
      ),
      style: style,
    );
  }
}

/// The frame of every labelled input: the label on top, an optional
/// [trailing] widget on the label's row (a counter, "Optional", a link),
/// then the control.
///
/// The visible label is hidden from screen readers; the control is given it
/// as its semantic label instead, so the two read as one.
class FieldShell extends StatelessWidget {
  const FieldShell({
    super.key,
    required this.child,
    this.label,
    this.required = false,
    this.enabled = true,
    this.trailing,
  });
  final String? label;
  final bool required, enabled;
  final Widget? trailing;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (label == null) return child;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: FieldTokens.labelGap),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: ExcludeSemantics(
                  child: FieldLabel(
                    label!,
                    required: required,
                    enabled: enabled,
                  ),
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: Gap.sm),
                DefaultTextStyle.merge(
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  child: trailing!,
                ),
              ],
            ],
          ),
        ),
        Semantics(label: required ? '$label, required' : label, child: child),
      ],
    );
  }
}

/// The message under a field: red with an icon for an error.
class FieldMessage extends StatelessWidget {
  const FieldMessage(this.text, {super.key, this.error = false});
  final String text;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final color = error ? t.colorScheme.error : t.colorScheme.onSurfaceVariant;
    final style = t.textTheme.bodySmall?.copyWith(
      color: color,
      fontWeight: error ? FontWeight.w500 : null,
    );
    if (!error) return Text(text, style: style);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1, right: Gap.xs + 2),
          child: Icon(Icons.error_outline_rounded, size: 15, color: color),
        ),
        Expanded(child: Text(text, style: style)),
      ],
    );
  }
}
