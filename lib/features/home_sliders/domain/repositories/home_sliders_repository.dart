import '../../../../core/result.dart';
import '../entities/slider_summary.dart';

abstract class HomeSlidersRepository {
  Future<Result<List<SliderSummary>>> getSliders();
}
