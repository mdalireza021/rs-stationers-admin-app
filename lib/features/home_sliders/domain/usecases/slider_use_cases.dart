import '../../../../core/result.dart';
import '../entities/slider_detail.dart';
import '../repositories/home_sliders_repository.dart';

class GetSliderUseCase implements UseCase<SliderDetail, int> {
  GetSliderUseCase(this._repo);
  final HomeSlidersRepository _repo;

  @override
  Future<Result<SliderDetail>> call(int id) => _repo.getSlider(id);
}

class SaveSliderParams {
  const SaveSliderParams(this.input, {this.id});

  /// Null creates a new slide.
  final int? id;
  final SliderInput input;
}

class SaveSliderUseCase implements UseCase<SliderDetail, SaveSliderParams> {
  SaveSliderUseCase(this._repo);
  final HomeSlidersRepository _repo;

  @override
  Future<Result<SliderDetail>> call(SaveSliderParams p) =>
      _repo.saveSlider(p.id, p.input);
}

class DeleteSliderUseCase implements UseCase<void, int> {
  DeleteSliderUseCase(this._repo);
  final HomeSlidersRepository _repo;

  @override
  Future<Result<void>> call(int id) => _repo.deleteSlider(id);
}

/// Saves a new order: each slide whose position changed gets its index as
/// `displayOrder`. There is no bulk endpoint, so this is one PUT per slide.
/// Returns how many failed.
class ReorderSlidersUseCase
    implements UseCase<int, List<({int sliderId, SliderInput input})>> {
  ReorderSlidersUseCase(this._repo);
  final HomeSlidersRepository _repo;

  @override
  Future<Result<int>> call(
    List<({int sliderId, SliderInput input})> ordered,
  ) async {
    var failed = 0;
    for (var i = 0; i < ordered.length; i++) {
      final s = ordered[i];
      if (s.input.displayOrder == i) continue;
      final r = await _repo.saveSlider(
        s.sliderId,
        s.input.copyWith(displayOrder: i),
      );
      if (r is Err) failed++;
    }
    return Ok(failed);
  }
}
