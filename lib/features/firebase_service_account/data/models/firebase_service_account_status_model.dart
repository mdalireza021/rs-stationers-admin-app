import '../../domain/entities/firebase_service_account_status.dart';

FirebaseServiceAccountStatus firebaseServiceAccountStatusFromJson(
  Map<String, dynamic> j,
) => FirebaseServiceAccountStatus(
  configured: j['configured'] as bool? ?? false,
  encryptionAvailable: j['encryptionAvailable'] as bool? ?? false,
  projectId: j['projectId'] as String?,
  clientEmail: j['clientEmail'] as String?,
  privateKeyId: j['privateKeyId'] as String?,
  uploadedAt: DateTime.tryParse(j['uploadedAt'] as String? ?? ''),
  uploadedByCustomerId: (j['uploadedByCustomerId'] as num?)?.toInt(),
);
