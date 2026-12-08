import 'customer_address.dart';
import 'customer_summary.dart';

/// A customer with their address book (`GET /admin/customers/{id}`).
class CustomerDetail extends CustomerSummary {
  const CustomerDetail({
    required super.customerId,
    required super.email,
    required super.firstName,
    required super.lastName,
    required super.phone,
    required super.roles,
    required super.active,
    required super.lockedOut,
    required super.deleted,
    required super.createdAt,
    required this.addresses,
  });

  /// Oldest first, as the server lists them.
  final List<CustomerAddress> addresses;
}
