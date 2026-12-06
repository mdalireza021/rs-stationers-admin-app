import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/presentation/providers/auth_providers.dart';
import 'permissions.dart';
import '../features/auth/presentation/screens/login_screen.dart';
import '../features/auth/presentation/screens/splash_screen.dart';
import '../features/categories/presentation/screens/category_form_screen.dart';
import '../features/manufacturers/presentation/screens/manufacturer_form_screen.dart';
import '../features/orders/presentation/screens/order_detail_screen.dart';
import '../features/products/presentation/screens/product_form_screen.dart';
import '../shell/areas.dart';
import '../shell/home_shell.dart';

/// Where the router sends the user for a given auth state; null means stay.
///
/// [denied] are permissions the server refused; their areas are not reachable.
String? authRedirect(
  AuthStatus status,
  String location, {
  Set<String> denied = const {},
}) {
  final onAuthPage = location == '/login' || location == '/splash';
  switch (status) {
    case AuthStatus.checking:
      return location == '/splash' ? null : '/splash';
    case AuthStatus.unauthenticated:
      return location == '/login' ? null : '/login';
    case AuthStatus.authenticated:
      final open = allowedAreas(denied);
      final home = open.isEmpty ? '/dashboard' : open.first.path;
      if (onAuthPage || location == '/') return home;
      final area = areaForPath(location);
      if (area != null &&
          denied.contains(area.permission) &&
          home != location) {
        return home;
      }
      return null;
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(authControllerProvider, (_, _) => refresh.value++);
  ref.listen(deniedPermissionsProvider, (_, _) => refresh.value++);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: refresh,
    redirect: (context, state) => authRedirect(
      ref.read(authControllerProvider).status,
      state.matchedLocation,
      denied: ref.read(deniedPermissionsProvider),
    ),
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const SplashScreen()),
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      ShellRoute(
        builder: (context, state, child) =>
            HomeShell(location: state.matchedLocation, child: child),
        routes: [
          GoRoute(
            path: '/orders/:id',
            pageBuilder: (context, state) => MaterialPage(
              key: state.pageKey,
              child: OrderDetailScreen(
                orderId: int.tryParse(state.pathParameters['id'] ?? '') ?? 0,
              ),
            ),
          ),
          GoRoute(
            path: '/manufacturers/new',
            pageBuilder: (context, state) => MaterialPage(
              key: state.pageKey,
              child: const ManufacturerFormScreen(),
            ),
          ),
          GoRoute(
            path: '/manufacturers/:id',
            pageBuilder: (context, state) => MaterialPage(
              key: state.pageKey,
              child: ManufacturerFormScreen(
                manufacturerId:
                    int.tryParse(state.pathParameters['id'] ?? '') ?? 0,
              ),
            ),
          ),
          GoRoute(
            path: '/categories/new',
            pageBuilder: (context, state) => MaterialPage(
              key: state.pageKey,
              child: const CategoryFormScreen(),
            ),
          ),
          GoRoute(
            path: '/categories/:id',
            pageBuilder: (context, state) => MaterialPage(
              key: state.pageKey,
              child: CategoryFormScreen(
                categoryId: int.tryParse(state.pathParameters['id'] ?? '') ?? 0,
              ),
            ),
          ),
          GoRoute(
            path: '/products/new',
            pageBuilder: (context, state) => MaterialPage(
              key: state.pageKey,
              child: const ProductFormScreen(),
            ),
          ),
          GoRoute(
            path: '/products/:id',
            pageBuilder: (context, state) => MaterialPage(
              key: state.pageKey,
              child: ProductFormScreen(
                productId: int.tryParse(state.pathParameters['id'] ?? '') ?? 0,
              ),
            ),
          ),
          for (final a in adminAreas)
            GoRoute(
              path: a.path,
              pageBuilder: (context, state) => NoTransitionPage(
                key: state.pageKey,
                child: a.builder(context),
              ),
            ),
        ],
      ),
    ],
    errorBuilder: (context, state) =>
        Scaffold(body: Center(child: Text('Page not found: ${state.uri}'))),
  );
});
