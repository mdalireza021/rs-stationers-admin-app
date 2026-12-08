import '../../../../core/error/failures.dart';
import '../../../../core/files/domain/picked_file.dart';
import '../../../../core/files/domain/transfer_control.dart';
import '../../../../core/result.dart';
import '../entities/firebase_service_account_status.dart';
import '../repositories/firebase_service_account_repository.dart';

class GetFirebaseServiceAccountUseCase
    implements UseCase<FirebaseServiceAccountStatus, NoParams> {
  GetFirebaseServiceAccountUseCase(this._repo);
  final FirebaseServiceAccountRepository _repo;

  @override
  Future<Result<FirebaseServiceAccountStatus>> call(NoParams _) =>
      _repo.getStatus();
}

class UploadFirebaseServiceAccountParams {
  const UploadFirebaseServiceAccountParams(this.file, {this.onProgress});
  final PickedFile file;
  final ProgressListener? onProgress;
}

/// Refuses anything but a JSON file up to 32 KB before it leaves the device.
class UploadFirebaseServiceAccountUseCase
    implements
        UseCase<
          FirebaseServiceAccountStatus,
          UploadFirebaseServiceAccountParams
        > {
  UploadFirebaseServiceAccountUseCase(this._repo);
  final FirebaseServiceAccountRepository _repo;

  @override
  Future<Result<FirebaseServiceAccountStatus>> call(
    UploadFirebaseServiceAccountParams p,
  ) async {
    final problem = FileRule.serviceAccountJson.check(p.file.name, p.file.size);
    if (problem != null) return Err(FileRejectedFailure(problem));
    return _repo.upload(p.file, onProgress: p.onProgress);
  }
}
