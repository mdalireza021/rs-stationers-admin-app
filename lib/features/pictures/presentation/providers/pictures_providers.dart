import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers.dart';
import '../../data/datasources/pictures_remote_data_source.dart';
import '../../data/repositories/pictures_repository_impl.dart';
import '../../domain/entities/uploaded_picture.dart';
import '../../domain/repositories/pictures_repository.dart';
import '../../domain/usecases/upload_picture.dart';

final picturesRepositoryProvider = Provider<PicturesRepository>(
  (ref) =>
      PicturesRepositoryImpl(PicturesRemoteDataSource(ref.watch(dioProvider))),
);

final uploadPictureUseCaseProvider = Provider(
  (ref) => UploadPictureUseCase(ref.watch(picturesRepositoryProvider)),
);

/// Pictures uploaded since the app started, newest first. The API has no
/// list endpoint, so this is only what this session uploaded.
class RecentUploadsNotifier extends Notifier<List<UploadedPicture>> {
  @override
  List<UploadedPicture> build() => const [];
  void add(UploadedPicture p) => state = [p, ...state];
}

final recentUploadsProvider =
    NotifierProvider<RecentUploadsNotifier, List<UploadedPicture>>(
      RecentUploadsNotifier.new,
    );
