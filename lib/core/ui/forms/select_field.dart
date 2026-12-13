import 'package:material_ui/material_ui.dart';

import '../tokens.dart';
import 'field_shell.dart';

/// One choice of an [AppSelectField].
class SelectOption<T> {
  const SelectOption(
    this.value,
    this.label, {
    this.description,
    this.icon,
    this.enabled = true,
  });
  final T value;
  final String label;
  final String? description;
  final IconData? icon;
  final bool enabled;
}

/// A labelled single choice. On a phone the choices open in a bottom sheet
/// (searchable when there are many); on wider screens in a menu under the
/// field.
///
/// The field is controlled: show [value], and update it in [onChanged].
/// A null [onChanged] disables it.
class AppSelectField<T> extends StatelessWidget {
  const AppSelectField({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.required = false,
    this.helper,
    this.hint = 'Select',
    this.serverError,
    this.validator,
    this.prefixIcon,
    this.searchable,
  });

  final String label;
  final T? value;
  final List<SelectOption<T>> options;
  final ValueChanged<T>? onChanged;
  final bool required;
  final String? helper, serverError;
  final String hint;
  final String? Function(T? value)? validator;
  final IconData? prefixIcon;

  /// Shows a search box in the sheet. Defaults to on past eight options.
  final bool? searchable;

  SelectOption<T>? _find(T? v) {
    for (final o in options) {
      if (o.value == v) return o;
    }
    return null;
  }

  Future<void> _open(BuildContext context, FormFieldState<T> field) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final picked = Breakpoints.isCompact(context)
        ? await _sheet(context, field.value)
        : await _menu(context, field.value);
    if (picked == null) return;
    final changed = picked.value != field.value;
    field.didChange(picked.value);
    if (changed) onChanged?.call(picked.value);
  }

  Future<SelectOption<T>?> _menu(BuildContext context, T? value) {
    final box = context.findRenderObject()! as RenderBox;
    final overlay =
        Navigator.of(context).overlay!.context.findRenderObject()! as RenderBox;
    final topLeft = box.localToGlobal(
      Offset(0, box.size.height + Gap.xs),
      ancestor: overlay,
    );
    final t = Theme.of(context);
    return showMenu<SelectOption<T>>(
      context: context,
      position: RelativeRect.fromLTRB(
        topLeft.dx,
        topLeft.dy,
        overlay.size.width - topLeft.dx - box.size.width,
        0,
      ),
      constraints: BoxConstraints(
        minWidth: box.size.width,
        maxWidth: box.size.width,
        maxHeight: 360,
      ),
      items: [
        for (final o in options)
          PopupMenuItem(
            value: o,
            enabled: o.enabled,
            height: 44,
            child: Row(
              children: [
                if (o.icon != null) ...[
                  Icon(o.icon, size: IconSizes.md),
                  const SizedBox(width: Gap.sm + 4),
                ],
                Expanded(
                  child: Text(
                    o.label,
                    overflow: TextOverflow.ellipsis,
                    style: o.value == value
                        ? TextStyle(
                            fontWeight: FontWeight.w600,
                            color: t.colorScheme.primary,
                          )
                        : null,
                  ),
                ),
                if (o.value == value)
                  Icon(
                    Icons.check_rounded,
                    size: IconSizes.md,
                    color: t.colorScheme.primary,
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Future<SelectOption<T>?> _sheet(BuildContext context, T? value) =>
      showModalBottomSheet<SelectOption<T>>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (_) => _OptionsSheet<T>(
          title: label,
          options: options,
          value: value,
          searchable: searchable ?? options.length > 8,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final enabled = onChanged != null;
    final t = Theme.of(context);
    return FieldShell(
      label: label,
      required: required,
      enabled: enabled,
      // Keyed by the value: a value set from outside restarts the field.
      child: FormField<T>(
        key: ValueKey<Object?>(value),
        initialValue: value,
        enabled: enabled,
        forceErrorText: serverError,
        errorBuilder: (_, text) => FieldMessage(text, error: true),
        validator: (v) {
          if (required && _find(v) == null) return 'Required';
          return validator?.call(v);
        },
        builder: (field) {
          final current = _find(field.value);
          return Builder(
            builder: (box) => InkWell(
              onTap: enabled ? () => _open(box, field) : null,
              borderRadius: BorderRadius.circular(Radii.sm),
              child: InputDecorator(
                isEmpty: current == null,
                isFocused: false,
                decoration: InputDecoration(
                  enabled: enabled,
                  hintText: hint,
                  helperText: helper,
                  error: field.errorText == null
                      ? null
                      : FieldMessage(field.errorText!, error: true),
                  prefixIcon: prefixIcon == null
                      ? null
                      : Icon(prefixIcon, size: IconSizes.md),
                  suffixIcon: Icon(
                    Icons.unfold_more_rounded,
                    size: IconSizes.md,
                    color: enabled
                        ? t.colorScheme.onSurfaceVariant
                        : t.disabledColor,
                  ),
                ),
                child: current == null
                    ? null
                    : Text(
                        current.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.textTheme.bodyLarge?.copyWith(
                          color: enabled ? null : t.disabledColor,
                        ),
                      ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _OptionsSheet<T> extends StatefulWidget {
  const _OptionsSheet({
    required this.title,
    required this.options,
    required this.value,
    required this.searchable,
  });
  final String title;
  final List<SelectOption<T>> options;
  final T? value;
  final bool searchable;

  @override
  State<_OptionsSheet<T>> createState() => _OptionsSheetState<T>();
}

class _OptionsSheetState<T> extends State<_OptionsSheet<T>> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final s = t.colorScheme;
    final q = _q.trim().toLowerCase();
    final shown = [
      for (final o in widget.options)
        if (q.isEmpty || o.label.toLowerCase().contains(q)) o,
    ];
    final maxH = MediaQuery.sizeOf(context).height * 0.75;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxH),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, Gap.sm + 4),
              child: Text(widget.title, style: t.textTheme.titleMedium),
            ),
            if (widget.searchable)
              Padding(
                padding: const EdgeInsets.fromLTRB(Gap.md, 0, Gap.md, Gap.sm),
                child: TextField(
                  autofocus: false,
                  onChanged: (v) => setState(() => _q = v),
                  decoration: const InputDecoration(
                    hintText: 'Search',
                    prefixIcon: Icon(Icons.search_rounded, size: IconSizes.md),
                  ),
                ),
              ),
            const Divider(),
            Flexible(
              child: shown.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(Gap.lg),
                      child: Text(
                        'No matches',
                        textAlign: TextAlign.center,
                        style: t.textTheme.bodyMedium?.copyWith(
                          color: s.onSurfaceVariant,
                        ),
                      ),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      padding: const EdgeInsets.symmetric(vertical: Gap.sm),
                      itemCount: shown.length,
                      itemBuilder: (_, i) {
                        final o = shown[i];
                        final on = o.value == widget.value;
                        return ListTile(
                          enabled: o.enabled,
                          selected: on,
                          selectedColor: s.primary,
                          selectedTileColor: s.primary.withValues(alpha: 0.06),
                          shape: const RoundedRectangleBorder(),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 20,
                          ),
                          leading: o.icon == null ? null : Icon(o.icon),
                          title: Text(
                            o.label,
                            style: on
                                ? const TextStyle(fontWeight: FontWeight.w600)
                                : null,
                          ),
                          subtitle: o.description == null
                              ? null
                              : Text(o.description!),
                          trailing: on
                              ? Icon(Icons.check_rounded, color: s.primary)
                              : null,
                          onTap: () => Navigator.of(context).pop(o),
                        );
                      },
                    ),
            ),
            SizedBox(height: MediaQuery.paddingOf(context).bottom),
          ],
        ),
      ),
    );
  }
}
