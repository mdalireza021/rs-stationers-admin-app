import 'package:dio/dio.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/api/endpoints.dart';
import '../../../../core/api/paged.dart';
import '../../../../core/api/transfer.dart';
import '../../../../core/files/domain/exported_file.dart';
import '../../../../core/files/domain/transfer_control.dart';
import '../models/order_detail_model.dart';
import '../models/order_summary_model.dart';
import '../../domain/entities/order_detail.dart';

class OrdersRemoteDataSource {
  OrdersRemoteDataSource(this._dio);
  final Dio _dio;

  Future<Paged<OrderSummaryModel>> getOrders(ListParams params) async {
    final res = await _dio.get(
      Endpoints.orders,
      queryParameters: params.toQuery(),
    );
    return Paged.fromJson(
      unwrap(res) as Map<String, dynamic>,
      OrderSummaryModel.fromJson,
    );
  }

  Future<OrderDetail> getOrder(int id) async => orderDetailFromJson(
    unwrap(await _dio.get(Endpoints.order(id))) as Map<String, dynamic>,
  );

  Future<OrderDetail> runAction(int id, OrderAction action) async =>
      orderDetailFromJson(
        unwrap(await _dio.post(Endpoints.orderAction(id, action.path)))
            as Map<String, dynamic>,
      );

  Future<OrderDetail> addNote(
    int id,
    String note,
    bool displayToCustomer,
  ) async => orderDetailFromJson(
    unwrap(
      await _dio.post(
        Endpoints.orderNotes(id),
        data: {'note': note, 'displayToCustomer': displayToCustomer},
      ),
    ) as Map<String, dynamic>,
  );

  /// Replaces the order's addresses. [body] carries `updatedAt` and the
  /// addresses that changed.
  Future<void> updateAddresses(int id, Map<String, dynamic> body) =>
      _dio.put(Endpoints.orderAddresses(id), data: body);

  Future<void> updateItems(int id, OrderItemsEdit edit) =>
      _dio.put(Endpoints.orderItems(id), data: orderItemsEditToJson(edit));

  /// The order's PDF invoice, built by the server from the order as it is now.
  Future<ExportedFile> downloadInvoice(
    int id,
    String orderNumber, {
    ProgressListener? onProgress,
  }) async {
    final c = dioTransferControls(null, onProgress);
    final f = await _dio.downloadBytes(
      Endpoints.orderInvoice(id),
      fallbackName: 'invoice-$orderNumber.pdf',
      onReceiveProgress: c.progress,
      cancelToken: c.token,
    );
    return ExportedFile(
      bytes: f.bytes,
      name: f.filename,
      mimeType: 'application/pdf',
    );
  }
}
