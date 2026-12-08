import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers.dart';
import '../../../../core/result.dart';
import '../../data/datasources/reports_remote_data_source.dart';
import '../../data/repositories/reports_repository_impl.dart';
import '../../domain/entities/dashboard.dart';
import '../../domain/repositories/reports_repository.dart';
import '../../domain/usecases/get_dashboard.dart';

final reportsRepositoryProvider = Provider<ReportsRepository>(
  (ref) =>
      ReportsRepositoryImpl(ReportsRemoteDataSource(ref.watch(dioProvider))),
);

final getDashboardUseCaseProvider = Provider(
  (ref) => GetDashboardUseCase(ref.watch(reportsRepositoryProvider)),
);

final dashboardProvider = FutureProvider.autoDispose<Dashboard>(
  (ref) async =>
      (await ref.watch(getDashboardUseCaseProvider)(const NoParams()))
          .getOrThrow(),
);
