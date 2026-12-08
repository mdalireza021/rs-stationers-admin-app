/// What the server holds for push notifications. The private key itself is
/// never returned.
class FirebaseServiceAccountStatus {
  const FirebaseServiceAccountStatus({
    required this.configured,
    required this.encryptionAvailable,
    this.projectId,
    this.clientEmail,
    this.privateKeyId,
    this.uploadedAt,
    this.uploadedByCustomerId,
  });

  final bool configured;

  /// False when the server has no key to encrypt credentials with; uploads
  /// would fail with 503.
  final bool encryptionAvailable;
  final String? projectId;
  final String? clientEmail;
  final String? privateKeyId;
  final DateTime? uploadedAt;
  final int? uploadedByCustomerId;
}
