import '../../domain/entities/customer_detail.dart';
import 'customer_address_model.dart';
import 'customer_summary_model.dart';

CustomerDetail customerDetailFromJson(Map<String, dynamic> j) {
  final c = CustomerSummaryModel.fromJson(j);
  return CustomerDetail(
    customerId: c.customerId,
    email: c.email,
    firstName: c.firstName,
    lastName: c.lastName,
    phone: c.phone,
    roles: c.roles,
    active: c.active,
    lockedOut: c.lockedOut,
    deleted: c.deleted,
    createdAt: c.createdAt,
    addresses: [
      for (final a
          in (j['addresses'] as List? ?? const []).cast<Map<String, dynamic>>())
        customerAddressFromJson(a),
    ],
  );
}
