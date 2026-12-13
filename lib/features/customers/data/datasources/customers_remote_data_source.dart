import 'package:dio/dio.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/api/endpoints.dart';
import '../../../../core/api/paged.dart';
import '../../domain/entities/customer_address.dart';
import '../../domain/entities/customer_detail.dart';
import '../models/customer_address_model.dart';
import '../models/customer_detail_model.dart';
import '../models/customer_summary_model.dart';

class CustomersRemoteDataSource {
  CustomersRemoteDataSource(this._dio);
  final Dio _dio;

  Future<Paged<CustomerSummaryModel>> getCustomers(ListParams params) async {
    final res = await _dio.get(
      Endpoints.customers,
      queryParameters: params.toQuery(),
    );
    return Paged.fromJson(
      unwrap(res) as Map<String, dynamic>,
      CustomerSummaryModel.fromJson,
    );
  }

  Future<CustomerDetail> getCustomer(int id) async => customerDetailFromJson(
    unwrap(await _dio.get(Endpoints.customer(id))) as Map<String, dynamic>,
  );

  Future<CustomerAddress> addAddress(
    int customerId,
    Map<String, dynamic> body,
  ) async => customerAddressFromJson(
    unwrap(await _dio.post(Endpoints.customerAddresses(customerId), data: body))
        as Map<String, dynamic>,
  );

  Future<CustomerAddress> updateAddress(
    int customerId,
    int addressId,
    Map<String, dynamic> body,
  ) async => customerAddressFromJson(
    unwrap(
      await _dio.put(
        Endpoints.customerAddress(customerId, addressId),
        data: body,
      ),
    ) as Map<String, dynamic>,
  );

  Future<void> deleteAddress(int customerId, int addressId) =>
      _dio.delete(Endpoints.customerAddress(customerId, addressId));
}
