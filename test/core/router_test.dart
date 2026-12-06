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
}
