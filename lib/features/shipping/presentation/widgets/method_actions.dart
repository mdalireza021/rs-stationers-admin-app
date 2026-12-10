import 'package:material_ui/material_ui.dart';

import '../../../../core/ui/widgets.dart';
import '../../domain/entities/shipping_method.dart';
import 'charge_format.dart';

/// Asks before turning off a method that delivers somewhere.
Future<bool> confirmDeactivate(BuildContext context, ShippingMethod m) async =>
    m.districtCount == 0 ||
    await confirmDialog(
      context,
      title: 'Deactivate ${m.name}?',
      message:
          'Customers in its ${formatDistrictCount(m.districtCount)} will not '
          'be able to check out until it is active again.',
      confirm: 'Deactivate',
      destructive: true,
    );
