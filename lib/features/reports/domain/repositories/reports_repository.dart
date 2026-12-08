import '../../../../core/result.dart';
import '../entities/dashboard.dart';

abstract class ReportsRepository {
  Future<Result<Dashboard>> getDashboard();
}
