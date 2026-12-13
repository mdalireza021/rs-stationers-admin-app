import '../../../../core/api/guard.dart';
import '../../../../core/files/domain/picked_file.dart';
import '../../../../core/files/domain/transfer_control.dart';
import '../../../../core/result.dart';
import '../../domain/entities/firebase_service_account_status.dart';
import '../../domain/repositories/firebase_service_account_repository.dart';
import '../datasources/firebase_service_account_remote_data_source.dart';

class FirebaseServiceAccountRepositoryImpl
    implements FirebaseServiceAccountRepository {
  FirebaseServiceAccountRepositoryImpl(this._remote);
  final FirebaseServiceAccountRemoteDataSource _remote;

  @override
  Future<Result<FirebaseServiceAccountStatus>> getStatus() =>
      guard(_remote.getStatus);

  @override
  Future<Result<FirebaseServiceAccountStatus>> upload(
    PickedFile file, {
    ProgressListener? onProgress,
  }) => guard(() => _remote.upload(file, onProgress: onProgress));
}
