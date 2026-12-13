import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _key = 'navCollapsed';

/// Overridden in `main()` with the saved choice.
final initialNavCollapsedProvider = Provider<bool>((ref) => false);

/// Whether the wide-screen side menu shows icons only.
class NavCollapsedNotifier extends Notifier<bool> {
  @override
  bool build() => ref.read(initialNavCollapsedProvider);

  Future<void> toggle() async {
    state = !state;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, state);
  }
}

final navCollapsedProvider = NotifierProvider<NavCollapsedNotifier, bool>(
  NavCollapsedNotifier.new,
);

Future<bool> loadNavCollapsed() async =>
    (await SharedPreferences.getInstance()).getBool(_key) ?? false;
