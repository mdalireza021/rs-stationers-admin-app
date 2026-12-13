import '../../../../core/files/domain/picked_file.dart';
import '../../../../core/files/domain/transfer_control.dart';
import '../../../../core/result.dart';
import '../entities/firebase_service_account_status.dart';

abstract interface class FirebaseServiceAccountRepository {
  Future<Result<FirebaseServiceAccountStatus>> getStatus();

  /// Uploads or replaces the key file and returns the new status.
  Future<Result<FirebaseServiceAccountStatus>> upload(
    PickedFile file, {
    ProgressListener? onProgress,
  });
}
