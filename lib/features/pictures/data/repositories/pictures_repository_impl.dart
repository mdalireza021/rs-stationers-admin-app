import '../../../../core/api/guard.dart';
import '../../../../core/files/domain/picked_file.dart';
import '../../../../core/files/domain/transfer_control.dart';
import '../../../../core/result.dart';
import '../../domain/entities/uploaded_picture.dart';
import '../../domain/repositories/pictures_repository.dart';
import '../datasources/pictures_remote_data_source.dart';

class PicturesRepositoryImpl implements PicturesRepository {
  PicturesRepositoryImpl(this._remote);
  final PicturesRemoteDataSource _remote;

  @override
  Future<Result<UploadedPicture>> upload(
    PickedFile file, {
    ProgressListener? onProgress,
    Cancellation? cancellation,
  }) => guard(
    () => _remote.upload(
      file,
      onProgress: onProgress,
      cancellation: cancellation,
    ),
  );
}
