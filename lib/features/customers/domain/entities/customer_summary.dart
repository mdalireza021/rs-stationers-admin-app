class CustomerSummary {
  const CustomerSummary({
    required this.customerId,
    required this.email,
    required this.firstName,
    required this.lastName,
    required this.phone,
    required this.roles,
    required this.active,
    required this.lockedOut,
    required this.deleted,
    required this.createdAt,
  });

  final int customerId;
  final String? email;
  final String? firstName;
  final String? lastName;
  final String? phone;
  final List<String> roles;
  final bool active;
  final bool lockedOut;
  final bool deleted;
  final DateTime? createdAt;

  /// First and last name, else the email, else the id.
  String get displayName {
    final name = [firstName, lastName].whereType<String>().join(' ').trim();
    return name.isNotEmpty ? name : (email ?? 'Customer #$customerId');
  }
}
