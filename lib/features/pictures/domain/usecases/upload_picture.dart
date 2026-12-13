import '../../../../core/error/failures.dart';
import '../../../../core/files/domain/picked_file.dart';
import '../../../../core/files/domain/transfer_control.dart';
import '../../../../core/result.dart';
import '../entities/uploaded_picture.dart';
import '../repositories/pictures_repository.dart';

class UploadPictureParams {
  const UploadPictureParams(this.file, {this.onProgress, this.cancellation});
  final PickedFile file;
  final ProgressListener? onProgress;
  final Cancellation? cancellation;
}

/// Checks the file against the API's picture rules, then uploads it.
class UploadPictureUseCase
    implements UseCase<UploadedPicture, UploadPictureParams> {
  UploadPictureUseCase(this._repo);
  final PicturesRepository _repo;

  @override
  Future<Result<UploadedPicture>> call(UploadPictureParams p) async {
    final problem = FileRule.picture.check(p.file.name, p.file.size);
    if (problem != null) return Err(FileRejectedFailure(problem));
    return _repo.upload(
      p.file,
      onProgress: p.onProgress,
      cancellation: p.cancellation,
    );
  }
}
