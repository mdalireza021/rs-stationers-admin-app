/// App-wide constants.
class AppConfig {
  /// Override with `--dart-define=API_BASE_URL=...` (for example a local
  /// stand-in server while testing).
  static const baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://rs-stationers-api.vercel.app/api/v1',
  );
  static const defaultPageSize = 20;
}
