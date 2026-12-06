import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers.dart';
import '../../../../core/result.dart';
import '../../data/datasources/home_sliders_remote_data_source.dart';
import '../../data/repositories/home_sliders_repository_impl.dart';
import '../../domain/entities/slider_summary.dart';
import '../../domain/repositories/home_sliders_repository.dart';
import '../../domain/usecases/get_sliders.dart';

final homeSlidersRepositoryProvider = Provider<HomeSlidersRepository>(
  (ref) => HomeSlidersRepositoryImpl(
    HomeSlidersRemoteDataSource(ref.watch(dioProvider)),
  ),
);

final getSlidersUseCaseProvider = Provider(
  (ref) => GetSlidersUseCase(ref.watch(homeSlidersRepositoryProvider)),
);

final homeSlidersListProvider = FutureProvider.autoDispose<List<SliderSummary>>(
  (ref) async => (await ref.watch(getSlidersUseCaseProvider)(
    const NoParams(),
  )).getOrThrow(),
);
