import '../../../../core/files/domain/picked_file.dart';
import '../../../../core/files/domain/transfer_control.dart';
import '../../../../core/result.dart';
import '../entities/uploaded_picture.dart';

abstract interface class PicturesRepository {
  Future<Result<UploadedPicture>> upload(
    PickedFile file, {
    ProgressListener? onProgress,
    Cancellation? cancellation,
  });
}
