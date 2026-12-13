import 'package:dio/dio.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/api/endpoints.dart';
import '../../../../core/api/transfer.dart';
import '../../../../core/files/domain/picked_file.dart';
import '../../../../core/files/domain/transfer_control.dart';
import '../../domain/entities/firebase_service_account_status.dart';
import '../models/firebase_service_account_status_model.dart';

/// The key file holds a private key: it is sent once and never logged,
/// cached or kept.
class FirebaseServiceAccountRemoteDataSource {
  FirebaseServiceAccountRemoteDataSource(this._dio);
  final Dio _dio;

  Future<FirebaseServiceAccountStatus> getStatus() async =>
      firebaseServiceAccountStatusFromJson(
        unwrap(await _dio.get(Endpoints.firebaseServiceAccount))
            as Map<String, dynamic>,
      );

  Future<FirebaseServiceAccountStatus> upload(
    PickedFile file, {
    ProgressListener? onProgress,
  }) async {
    final c = dioTransferControls(null, onProgress);
    final res = await _dio.uploadFile(
      Endpoints.firebaseServiceAccount,
      method: 'PUT',
      bytes: file.bytes,
      filename: file.name,
      contentType: 'application/json',
      onSendProgress: c.progress,
      cancelToken: c.token,
    );
    return firebaseServiceAccountStatusFromJson(
      unwrap(res) as Map<String, dynamic>,
    );
  }
}
