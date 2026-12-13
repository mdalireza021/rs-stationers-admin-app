class CustomerSummary {
  const CustomerSummary({
    required this.customerId,
    required this.email,
    required this.fullName,
    required this.phone,
    required this.roles,
    required this.active,
    required this.lockedOut,
    required this.deleted,
    required this.createdAt,
  });

  final int customerId;
  final String? email;
  final String? fullName;
  final String? phone;
  final List<String> roles;
  final bool active;
  final bool lockedOut;
  final bool deleted;
  final DateTime? createdAt;

  /// The full name, else the email, else the id.
  String get displayName {
    final name = fullName?.trim() ?? '';
    return name.isNotEmpty ? name : (email ?? 'Customer #$customerId');
  }
}
