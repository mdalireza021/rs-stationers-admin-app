import '../../../../core/api/guard.dart';
import '../../../../core/result.dart';
import '../../domain/entities/slider_detail.dart';
import '../../domain/entities/slider_summary.dart';
import '../../domain/repositories/home_sliders_repository.dart';
import '../datasources/home_sliders_remote_data_source.dart';

class HomeSlidersRepositoryImpl implements HomeSlidersRepository {
  HomeSlidersRepositoryImpl(this._remote);
  final HomeSlidersRemoteDataSource _remote;

  @override
  Future<Result<List<SliderSummary>>> getSliders() =>
      guard(() => _remote.getSliders());

  @override
  Future<Result<SliderDetail>> getSlider(int id) =>
      guard(() => _remote.getSlider(id));

  @override
  Future<Result<SliderDetail>> saveSlider(int? id, SliderInput input) =>
      guard(() => _remote.saveSlider(id, input));

  @override
  Future<Result<void>> deleteSlider(int id) =>
      guard(() => _remote.deleteSlider(id));
}
