import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/files/data/file_saver_impl.dart';
import 'core/providers.dart';
import 'core/router.dart';
import 'core/storage/session_storage.dart';
import 'core/ui/theme.dart';
import 'core/ui/theme_mode.dart';
import 'shell/nav_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final storage = SessionStorage();
  final deviceId = await storage.deviceId();
  final token = await storage.readToken();
  final themeMode = await loadThemeMode();
  final navCollapsed = await loadNavCollapsed();
  // Drop any export a previous run could not delete.
  unawaited(const FileSaverImpl().clear().catchError((_) {}));

  runApp(
    ProviderScope(
      overrides: [
        sessionStorageProvider.overrideWithValue(storage),
        deviceIdProvider.overrideWithValue(deviceId),
        initialTokenProvider.overrideWithValue(token),
        initialThemeModeProvider.overrideWithValue(themeMode),
        initialNavCollapsedProvider.overrideWithValue(navCollapsed),
      ],
      child: const AdminApp(),
    ),
  );
}

class AdminApp extends ConsumerWidget {
  const AdminApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'RS Stationers Admin',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: ref.watch(themeModeProvider),
      routerConfig: ref.watch(routerProvider),
    );
  }
}
