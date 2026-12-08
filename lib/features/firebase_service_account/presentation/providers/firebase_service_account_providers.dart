import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers.dart';
import '../../../../core/result.dart';
import '../../data/datasources/firebase_service_account_remote_data_source.dart';
import '../../data/repositories/firebase_service_account_repository_impl.dart';
import '../../domain/entities/firebase_service_account_status.dart';
import '../../domain/repositories/firebase_service_account_repository.dart';
import '../../domain/usecases/firebase_service_account_use_cases.dart';

final firebaseServiceAccountRepositoryProvider =
    Provider<FirebaseServiceAccountRepository>(
      (ref) => FirebaseServiceAccountRepositoryImpl(
        FirebaseServiceAccountRemoteDataSource(ref.watch(dioProvider)),
      ),
    );

final getFirebaseServiceAccountUseCaseProvider = Provider(
  (ref) => GetFirebaseServiceAccountUseCase(
    ref.watch(firebaseServiceAccountRepositoryProvider),
  ),
);

final uploadFirebaseServiceAccountUseCaseProvider = Provider(
  (ref) => UploadFirebaseServiceAccountUseCase(
    ref.watch(firebaseServiceAccountRepositoryProvider),
  ),
);

final firebaseServiceAccountProvider =
    FutureProvider.autoDispose<FirebaseServiceAccountStatus>(
      (ref) async => (await ref.watch(getFirebaseServiceAccountUseCaseProvider)(
        const NoParams(),
      )).getOrThrow(),
    );
