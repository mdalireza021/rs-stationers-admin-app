import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rs_sta_admin_app/core/permissions.dart';
import 'package:rs_sta_admin_app/core/providers.dart';

void main() {
  test('reads the permission out of a 403 message', () {
    expect(
      permissionFromForbiddenMessage(
        "The customer's roles do not grant the `ManageCatalog` permission.",
      ),
      'ManageCatalog',
    );
    expect(permissionFromForbiddenMessage('Forbidden'), isNull);
    expect(permissionFromForbiddenMessage(null), isNull);
  });

  test('denied permissions are cleared when the token changes', () {
    final c = ProviderContainer(
      overrides: [initialTokenProvider.overrideWithValue('t1')],
    );
    addTearDown(c.dispose);
    c.listen(deniedPermissionsProvider, (_, _) {});
    c.read(deniedPermissionsProvider.notifier).deny('ManageOrders');
    c.read(deniedPermissionsProvider.notifier).deny('ManageOrders');
    expect(c.read(deniedPermissionsProvider), {'ManageOrders'});

    c.read(tokenProvider.notifier).set('t2'); // signed in again
    expect(c.read(deniedPermissionsProvider), isEmpty);
  });
}
