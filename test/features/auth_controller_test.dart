import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rs_sta_admin_app/core/error/failures.dart';
import 'package:rs_sta_admin_app/core/providers.dart';
import 'package:rs_sta_admin_app/core/result.dart';
import 'package:rs_sta_admin_app/features/auth/domain/entities/auth_session.dart';
import 'package:rs_sta_admin_app/features/auth/domain/repositories/auth_repository.dart';
import 'package:rs_sta_admin_app/features/auth/presentation/providers/auth_providers.dart';

class _Repo implements AuthRepository {
  _Repo({this.admin = true, this.loginOk = true});
  bool admin;
  bool loginOk;
  String? saved;
  var cleared = 0;

  @override
  Future<Result<AuthSession>> login(String email, String password) async =>
      loginOk
      ? const Ok(AuthSession('tok'))
      : const Err(UnauthorizedFailure('Wrong email or password'));

  @override
  Future<Result<void>> verifyAdmin() async =>
      admin ? const Ok(null) : const Err(ForbiddenFailure());

  @override
  Future<void> saveToken(String token) async => saved = token;

  @override
  Future<void> clearToken() async {
    saved = null;
    cleared++;
  }
}

ProviderContainer _container(_Repo repo, {String? token}) {
  final c = ProviderContainer(
    overrides: [
      authRepositoryProvider.overrideWithValue(repo),
      initialTokenProvider.overrideWithValue(token),
    ],
  );
  addTearDown(c.dispose);
  c.listen(authControllerProvider, (_, _) {});
  return c;
}

void main() {
  test('starts signed out without a saved token', () {
    final c = _container(_Repo());
    expect(c.read(authControllerProvider).status, AuthStatus.unauthenticated);
  });

  test('a saved token is verified at start-up', () async {
    final c = _container(_Repo(), token: 'saved');
    expect(c.read(authControllerProvider).status, AuthStatus.checking);
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    expect(c.read(authControllerProvider).status, AuthStatus.authenticated);
  });

  test('a saved token that is no longer an admin is dropped', () async {
    final repo = _Repo(admin: false);
    final c = _container(repo, token: 'saved');
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    expect(c.read(authControllerProvider).status, AuthStatus.unauthenticated);
    expect(c.read(tokenProvider), isNull);
    expect(repo.cleared, greaterThan(0));
  });

  test('login succeeds for an admin and stores the token', () async {
    final repo = _Repo();
    final c = _container(repo);
    final error = await c
        .read(authControllerProvider.notifier)
        .login('a@b.c', 'pw');
    expect(error, isNull);
    expect(c.read(authControllerProvider).status, AuthStatus.authenticated);
    expect(c.read(tokenProvider), 'tok');
    expect(repo.saved, 'tok');
  });

  test('wrong password returns the message and stays signed out', () async {
    final c = _container(_Repo(loginOk: false));
    final error = await c
        .read(authControllerProvider.notifier)
        .login('a@b.c', 'bad');
    expect(error, 'Wrong email or password');
    expect(c.read(authControllerProvider).status, AuthStatus.unauthenticated);
    expect(c.read(tokenProvider), isNull);
  });

  test('a non-administrator is refused and the token is dropped', () async {
    final repo = _Repo(admin: false);
    final c = _container(repo);
    final error = await c
        .read(authControllerProvider.notifier)
        .login('a@b.c', 'pw');
    expect(error, 'This account is not an administrator.');
    expect(c.read(tokenProvider), isNull);
    expect(repo.saved, isNull);
  });

  test('a 401 mid-session ends the session with a message', () async {
    final c = _container(_Repo());
    await c.read(authControllerProvider.notifier).login('a@b.c', 'pw');
    c.read(tokenProvider.notifier).set(null); // what the 401 interceptor does
    final s = c.read(authControllerProvider);
    expect(s.status, AuthStatus.unauthenticated);
    expect(s.message, contains('expired'));
  });

  test('logout signs out without an expiry message', () async {
    final c = _container(_Repo());
    await c.read(authControllerProvider.notifier).login('a@b.c', 'pw');
    await c.read(authControllerProvider.notifier).logout();
    final s = c.read(authControllerProvider);
    expect(s.status, AuthStatus.unauthenticated);
    expect(s.message, isNull);
    expect(c.read(tokenProvider), isNull);
  });
}
