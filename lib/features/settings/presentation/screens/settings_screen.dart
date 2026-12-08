import 'package:material_ui/material_ui.dart';

import '../../../../core/format.dart';
import '../../../../core/ui/paged_list.dart';
import '../../domain/entities/store_settings.dart';
import '../providers/settings_providers.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DetailRowsScreen<StoreSettings>(
      provider: settingsDetailProvider,
      rows: (v) => [
        (
          'Minimum order subtotal',
          v.orderMinimumSubtotal == 0
              ? 'None'
              : formatTaka(v.orderMinimumSubtotal),
        ),
        (
          'Free shipping over',
          v.freeShippingOverAmount == null
              ? 'Off'
              : formatTaka(v.freeShippingOverAmount),
        ),
        (
          'Guest checkout',
          v.anonymousCheckoutAllowed ? 'Allowed' : 'Not allowed',
        ),
        ('Cash on delivery fee', formatTaka(v.codAdditionalFee)),
      ],
    );
  }
}
