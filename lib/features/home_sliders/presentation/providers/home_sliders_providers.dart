import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers.dart';
import '../../../../core/result.dart';
import '../../data/datasources/home_sliders_remote_data_source.dart';
import '../../data/repositories/home_sliders_repository_impl.dart';
import '../../domain/entities/slider_detail.dart';
import '../../domain/entities/slider_summary.dart';
import '../../domain/repositories/home_sliders_repository.dart';
import '../../domain/usecases/get_sliders.dart';
import '../../domain/usecases/slider_use_cases.dart';

final homeSlidersRepositoryProvider = Provider<HomeSlidersRepository>(
  (ref) => HomeSlidersRepositoryImpl(
    HomeSlidersRemoteDataSource(ref.watch(dioProvider)),
  ),
);

final getSlidersUseCaseProvider = Provider(
  (ref) => GetSlidersUseCase(ref.watch(homeSlidersRepositoryProvider)),
);
final getSliderUseCaseProvider = Provider(
  (ref) => GetSliderUseCase(ref.watch(homeSlidersRepositoryProvider)),
);
final saveSliderUseCaseProvider = Provider(
  (ref) => SaveSliderUseCase(ref.watch(homeSlidersRepositoryProvider)),
);
final deleteSliderUseCaseProvider = Provider(
  (ref) => DeleteSliderUseCase(ref.watch(homeSlidersRepositoryProvider)),
);
final reorderSlidersUseCaseProvider = Provider(
  (ref) => ReorderSlidersUseCase(ref.watch(homeSlidersRepositoryProvider)),
);

final homeSlidersListProvider = FutureProvider.autoDispose<List<SliderSummary>>(
  (ref) async =>
      (await ref.watch(getSlidersUseCaseProvider)(const NoParams()))
          .getOrThrow(),
);

final homeSliderDetailProvider = FutureProvider.autoDispose
    .family<SliderDetail, int>(
      (ref, id) async =>
          (await ref.watch(getSliderUseCaseProvider)(id)).getOrThrow(),
    );
