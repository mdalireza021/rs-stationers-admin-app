/// Posts notifications from the device itself (not push) and reports taps.
abstract interface class LocalNotifier {
  /// Sets up the plugin. [onTap] gets the payload of a notification the user
  /// tapped while the app was running (foreground or background).
  Future<void> init(void Function(String payload) onTap);

  /// Asks for permission the first time; true when notifications may be shown.
  Future<bool> ensurePermission();

  /// Shows "file ready". The same [id] replaces an earlier notification.
  /// [payload] comes back through `onTap`.
  Future<void> showFileReady({
    required int id,
    required String title,
    required String body,
    required String payload,
  });

  /// The payload of the notification that launched the app, if one did.
  Future<String?> launchPayload();

  Future<void> cancelAll();
}
