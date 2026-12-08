import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'data/local_notifier_impl.dart';
import 'domain/local_notifier.dart';

/// One plugin instance for the app. Overridden in tests with a fake.
final localNotifierProvider = Provider<LocalNotifier>(
  (ref) => LocalNotifierImpl(),
);
