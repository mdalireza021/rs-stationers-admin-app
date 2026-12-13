import '../../../../core/result.dart';
import '../entities/slider_summary.dart';
import '../repositories/home_sliders_repository.dart';

class GetSlidersUseCase implements UseCase<List<SliderSummary>, NoParams> {
  GetSlidersUseCase(this._repo);
  final HomeSlidersRepository _repo;

  @override
  Future<Result<List<SliderSummary>>> call(NoParams params) =>
      _repo.getSliders();
}
