import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_environment.dart';
import '../../../../core/providers/core_providers.dart';
import '../../data/datasources/visit_remote_data_source.dart';
import '../../data/repositories/visit_repository_impl.dart';
import '../../domain/repositories/visit_repository.dart';
import '../../domain/usecases/visit_usecases.dart';

/// Injection de dépendances de la feature « visits ».

final visitRemoteDataSourceProvider = Provider<VisitRemoteDataSource>((ref) {
  if (AppEnvironment.useMockData) {
    return VisitRemoteDataSourceMock();
  }
  return VisitRemoteDataSourceImpl(ref.watch(dioProvider));
});

final visitRepositoryProvider = Provider<VisitRepository>((ref) {
  return VisitRepositoryImpl(ref.watch(visitRemoteDataSourceProvider));
});

final getVisitsUseCaseProvider = Provider<GetVisitsUseCase>((ref) {
  return GetVisitsUseCase(ref.watch(visitRepositoryProvider));
});

final requestVisitUseCaseProvider = Provider<RequestVisitUseCase>((ref) {
  return RequestVisitUseCase(ref.watch(visitRepositoryProvider));
});

final updateVisitStatusUseCaseProvider =
    Provider<UpdateVisitStatusUseCase>((ref) {
  return UpdateVisitStatusUseCase(ref.watch(visitRepositoryProvider));
});
