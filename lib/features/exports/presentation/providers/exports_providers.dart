import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers.dart';
import '../../data/datasources/exports_remote_data_source.dart';
import '../../data/repositories/exports_repository_impl.dart';
import '../../domain/repositories/exports_repository.dart';
import '../../domain/usecases/export_csv.dart';

final exportsRepositoryProvider = Provider<ExportsRepository>(
  (ref) =>
      ExportsRepositoryImpl(ExportsRemoteDataSource(ref.watch(dioProvider))),
);

final exportCsvUseCaseProvider = Provider(
  (ref) => ExportCsvUseCase(ref.watch(exportsRepositoryProvider)),
);
