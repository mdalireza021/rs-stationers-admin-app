import 'package:material_ui/material_ui.dart';

import '../../format.dart';
import '../tokens.dart';
import '../typography.dart';
import 'field_shell.dart';

/// A date and time picked in Dhaka time; the value is a UTC instant.
///
/// Tapping opens the date picker, then the time picker. Clear sets it to null.
class DateTimeField extends StatelessWidget {
  const DateTimeField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.helper,
    this.errorText,
    this.enabled = true,
    this.emptyText = 'Not set',
    this.defaultTime = const TimeOfDay(hour: 0, minute: 0),
  });

  final String label;
  final DateTime? value;
  final ValueChanged<DateTime?> onChanged;
  final String? helper;
  final String? errorText;
  final bool enabled;
  final String emptyText;

  /// The time first offered when there is no value yet.
  final TimeOfDay defaultTime;

  /// The UTC instant of [day] at [time] on a Dhaka wall clock.
  static DateTime fromDhaka(DateTime day, TimeOfDay time) => DateTime.utc(
    day.year,
    day.month,
    day.day,
    time.hour,
    time.minute,
  ).subtract(dhakaOffset);

  Future<void> _pick(BuildContext context) async {
    final local = value == null ? null : toDhaka(value!);
    final now = toDhaka(DateTime.now().toUtc());
    final day = await showDatePicker(
      context: context,
      initialDate: local ?? now,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 10),
      helpText: label,
    );
    if (day == null || !context.mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: local == null
          ? defaultTime
          : TimeOfDay(hour: local.hour, minute: local.minute),
      helpText: '$label (Dhaka time)',
    );
    if (time == null) return;
    onChanged(fromDhaka(day, time));
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final has = value != null;
    return FieldShell(
      label: label,
      enabled: enabled,
      child: InkWell(
        onTap: enabled ? () => _pick(context) : null,
        borderRadius: BorderRadius.circular(Radii.sm),
        child: InputDecorator(
          isEmpty: false,
          decoration: InputDecoration(
            helperText: helper,
            error: errorText == null
                ? null
                : FieldMessage(errorText!, error: true),
            enabled: enabled,
            prefixIcon: const Icon(
              Icons.calendar_today_outlined,
              size: IconSizes.md,
            ),
            suffixIcon: has && enabled
                ? IconButton(
                    tooltip: 'Clear $label',
                    icon: const Icon(Icons.close_rounded, size: IconSizes.md),
                    onPressed: () => onChanged(null),
                  )
                : null,
          ),
          child: Text(
            has ? formatDhakaDateTime(value) : emptyText,
            style: has
                ? t.textTheme.bodyLarge?.tabular
                : t.textTheme.bodyLarge?.copyWith(
                    color: t.colorScheme.onSurfaceVariant.withValues(
                      alpha: 0.65,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
