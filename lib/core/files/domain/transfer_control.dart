import 'dart:async';

/// Fraction done (0..1) of an upload or download; null when unknown.
typedef ProgressListener = void Function(double? fraction);

/// Lets the presentation layer stop a transfer without knowing the transport.
class Cancellation {
  final _done = Completer<void>();

  bool get isCancelled => _done.isCompleted;

  /// Completes when [cancel] is called.
  Future<void> get whenCancelled => _done.future;

  void cancel() {
    if (!_done.isCompleted) _done.complete();
  }
}
