import 'package:flutter_test/flutter_test.dart';
import 'package:rs_sta_admin_app/core/router.dart';
import 'package:rs_sta_admin_app/features/auth/presentation/providers/auth_providers.dart';

void main() {
  test('unauthenticated users are sent to login', () {
    expect(authRedirect(AuthStatus.unauthenticated, '/orders'), '/login');
    expect(authRedirect(AuthStatus.unauthenticated, '/login'), isNull);
  });

  test('checking shows the splash screen', () {
    expect(authRedirect(AuthStatus.checking, '/orders'), '/splash');
    expect(authRedirect(AuthStatus.checking, '/splash'), isNull);
  });

  test('signed-in users leave the auth pages for the dashboard', () {
    expect(authRedirect(AuthStatus.authenticated, '/login'), '/dashboard');
    expect(authRedirect(AuthStatus.authenticated, '/splash'), '/dashboard');
    expect(authRedirect(AuthStatus.authenticated, '/orders'), isNull);
  });

  test('a denied area is not reachable; the user lands on one that is', () {
    const denied = {'ManageOrders'};
    expect(
      authRedirect(AuthStatus.authenticated, '/orders', denied: denied),
      '/dashboard',
    );
    expect(
      authRedirect(AuthStatus.authenticated, '/orders/5', denied: denied),
      '/dashboard',
    );
    expect(
      authRedirect(AuthStatus.authenticated, '/products', denied: denied),
      isNull,
    );
  });

  test('with the dashboard denied, home is the first open area', () {
    const denied = {'ViewReports'};
    expect(
      authRedirect(AuthStatus.authenticated, '/login', denied: denied),
      '/orders',
    );
  });
}
