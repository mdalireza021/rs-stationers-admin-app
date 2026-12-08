import '../../../../core/result.dart';
import '../entities/slider_detail.dart';
import '../entities/slider_summary.dart';

abstract class HomeSlidersRepository {
  Future<Result<List<SliderSummary>>> getSliders();
  Future<Result<SliderDetail>> getSlider(int id);

  /// Creates the slide when [id] is null, else replaces it.
  Future<Result<SliderDetail>> saveSlider(int? id, SliderInput input);
  Future<Result<void>> deleteSlider(int id);
}
