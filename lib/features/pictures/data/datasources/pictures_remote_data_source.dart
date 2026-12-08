import 'package:dio/dio.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/api/endpoints.dart';
import '../../../../core/api/transfer.dart';
import '../../../../core/files/domain/picked_file.dart';
import '../../../../core/files/domain/transfer_control.dart';
import '../../domain/entities/uploaded_picture.dart';
import '../models/uploaded_picture_model.dart';

class PicturesRemoteDataSource {
  PicturesRemoteDataSource(this._dio);
  final Dio _dio;

  Future<UploadedPicture> upload(
    PickedFile file, {
    ProgressListener? onProgress,
    Cancellation? cancellation,
  }) async {
    final c = dioTransferControls(cancellation, onProgress);
    final res = await _dio.uploadFile(
      Endpoints.pictures,
      bytes: file.bytes,
      filename: file.name,
      contentType: file.mimeType,
      onSendProgress: c.progress,
      cancelToken: c.token,
    );
    return uploadedPictureFromJson(unwrap(res) as Map<String, dynamic>);
  }
}
