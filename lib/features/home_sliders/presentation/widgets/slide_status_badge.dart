import 'package:material_ui/material_ui.dart';

import '../../../../core/ui/widgets.dart';
import '../../domain/entities/slider_detail.dart';

extension SlideStatusText on SlideStatus {
  String get label => switch (this) {
    SlideStatus.live => 'Live',
    SlideStatus.scheduled => 'Scheduled',
    SlideStatus.expired => 'Expired',
    SlideStatus.hidden => 'Hidden',
  };

  BadgeTone get tone => switch (this) {
    SlideStatus.live => BadgeTone.success,
    SlideStatus.scheduled => BadgeTone.info,
    SlideStatus.expired => BadgeTone.warning,
    SlideStatus.hidden => BadgeTone.neutral,
  };
}

class SlideStatusBadge extends StatelessWidget {
  const SlideStatusBadge(this.status, {super.key});
  final SlideStatus status;

  @override
  Widget build(BuildContext context) =>
      StatusBadge(status.label, tone: status.tone);
}
