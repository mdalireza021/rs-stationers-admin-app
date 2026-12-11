import 'package:material_ui/material_ui.dart';

import '../../../../core/ui/tokens.dart';
import '../../../../core/ui/widgets.dart';
import '../../domain/entities/coupon.dart';

BadgeTone couponStatusTone(String status) => switch (status) {
  CouponStatus.active => BadgeTone.success,
  CouponStatus.draft => BadgeTone.warning,
  CouponStatus.archived => BadgeTone.danger,
  _ => BadgeTone.neutral,
};

StatusBadge couponStatusBadge(String status) => StatusBadge(
  CouponStatus.labels[status] ?? status,
  tone: couponStatusTone(status),
);

BadgeTone redemptionTone(String status) => switch (status) {
  'REDEEMED' => BadgeTone.success,
  'RESERVED' => BadgeTone.info,
  'EXPIRED' => BadgeTone.warning,
  _ => BadgeTone.neutral,
};

/// A titled card of label and value rows.
class InfoCard extends StatelessWidget {
  const InfoCard({
    super.key,
    required this.title,
    required this.rows,
    this.footer,
  });
  final String title;
  final List<(String, String)> rows;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Gap.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: t.textTheme.titleMedium),
            const SizedBox(height: Gap.sm),
            for (final (label, value) in rows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 4,
                      child: Text(
                        label,
                        style: t.textTheme.bodyMedium?.copyWith(
                          color: t.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 5,
                      child: Text(value, textAlign: TextAlign.end),
                    ),
                  ],
                ),
              ),
            if (footer != null) ...[const SizedBox(height: Gap.sm), footer!],
          ],
        ),
      ),
    );
  }
}
