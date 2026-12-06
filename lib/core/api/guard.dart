import '../result.dart';
import 'api_client.dart';

/// Runs [action] and turns any thrown error into an [Err].
Future<Result<T>> guard<T>(Future<T> Function() action) async {
  try {
    return Ok(await action());
  } catch (e) {
    return Err(mapError(e));
  }
}
