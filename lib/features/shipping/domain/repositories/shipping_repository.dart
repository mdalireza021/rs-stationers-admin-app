import '../../../../core/result.dart';
import '../entities/shipping_method.dart';

abstract class ShippingRepository {
  Future<Result<List<ShippingMethod>>> getMethods();
}
