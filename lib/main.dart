import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/files/data/download_store_impl.dart';
import 'core/files/data/file_saver_impl.dart';
import 'core/files/domain/file_services.dart';
import 'core/files/files_providers.dart';
import 'core/notifications/notifications_providers.dart';
import 'core/providers.dart';
import 'core/router.dart';
import 'core/storage/session_storage.dart';
import 'core/ui/files/open_kept_file.dart';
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
  // Kept invoices hold customer details; keep them for a day at most.
  unawaited(const DownloadStoreImpl().prune().catchError((_) {}));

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

class AdminApp extends ConsumerStatefulWidget {
  const AdminApp({super.key});

  @override
  ConsumerState<AdminApp> createState() => _AdminAppState();
}

class _AdminAppState extends ConsumerState<AdminApp> {
  @override
  void initState() {
    super.initState();
    unawaited(_listenForNotificationTaps());
  }

  /// A tapped "Invoice ready" notification carries the file's path: open it,
  /// whether the app was running or the tap launched it.
  Future<void> _listenForNotificationTaps() async {
    final notifier = ref.read(localNotifierProvider);
    try {
      await notifier.init(_openFile);
      final launched = await notifier.launchPayload();
      if (launched == null) return;
      await WidgetsBinding.instance.endOfFrame;
      _openFile(launched);
    } catch (_) {
      // Notifications are a convenience; the app works without them.
    }
  }

  void _openFile(String path) {
    if (!mounted) return;
    final opener = ref.read(fileOpenerProvider);
    final context = rootNavigatorKey.currentContext;
    if (context == null) {
      unawaited(opener.open(path).catchError((_) => OpenOutcome.failed));
      return;
    }
    unawaited(openKeptFile(context, opener, path));
  }

  @override
  Widget build(BuildContext context) {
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
