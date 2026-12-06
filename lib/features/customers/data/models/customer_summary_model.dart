import '../../../../core/format.dart';
import '../../domain/entities/customer_summary.dart';

class CustomerSummaryModel extends CustomerSummary {
  const CustomerSummaryModel({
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
  });

  factory CustomerSummaryModel.fromJson(Map<String, dynamic> j) =>
      CustomerSummaryModel(
        customerId: (j['customerId'] as num).toInt(),
        email: j['email'] as String?,
        firstName: j['firstName'] as String?,
        lastName: j['lastName'] as String?,
        phone: j['phone'] as String?,
        roles: (j['roles'] as List? ?? const [])
            .map((e) => e.toString())
            .toList(),
        active: j['active'] as bool? ?? false,
        lockedOut: j['lockedOut'] as bool? ?? false,
        deleted: j['deleted'] as bool? ?? false,
        createdAt: parseDate(j['createdAt']),
      );
}
