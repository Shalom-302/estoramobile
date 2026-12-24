import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_environment.dart';
import '../../../../core/providers/core_providers.dart';
import '../../data/datasources/collaborator_remote_data_source.dart';
import '../../data/datasources/collaborator_remote_data_source_mock.dart';
import '../../data/repositories/collaborator_repository_impl.dart';
import '../../domain/repositories/collaborator_repository.dart';
import '../../domain/usecases/collaborator_usecases.dart';

/// Injection de dépendances de la feature « collaborator ».

final collaboratorRemoteDataSourceProvider =
    Provider<CollaboratorRemoteDataSource>((ref) {
  if (AppEnvironment.useMockData) {
    return CollaboratorRemoteDataSourceMock();
  }
  return CollaboratorRemoteDataSourceImpl(ref.watch(dioProvider));
});

final collaboratorRepositoryProvider = Provider<CollaboratorRepository>((ref) {
  return CollaboratorRepositoryImpl(
    ref.watch(collaboratorRemoteDataSourceProvider),
  );
});

final getDashboardUseCaseProvider = Provider<GetDashboardUseCase>((ref) {
  return GetDashboardUseCase(ref.watch(collaboratorRepositoryProvider));
});

final getMyPropertiesUseCaseProvider = Provider<GetMyPropertiesUseCase>((ref) {
  return GetMyPropertiesUseCase(ref.watch(collaboratorRepositoryProvider));
});

final getDossiersUseCaseProvider = Provider<GetDossiersUseCase>((ref) {
  return GetDossiersUseCase(ref.watch(collaboratorRepositoryProvider));
});

final joinCollaboratorUseCaseProvider = Provider<JoinCollaboratorUseCase>((ref) {
  return JoinCollaboratorUseCase(ref.watch(collaboratorRepositoryProvider));
});

final createDossierUseCaseProvider = Provider<CreateDossierUseCase>((ref) {
  return CreateDossierUseCase(ref.watch(collaboratorRepositoryProvider));
});

final updateDossierStageUseCaseProvider = Provider<UpdateDossierStageUseCase>((ref) {
  return UpdateDossierStageUseCase(ref.watch(collaboratorRepositoryProvider));
});

final createPropertyUseCaseProvider = Provider<CreatePropertyUseCase>((ref) {
  return CreatePropertyUseCase(ref.watch(collaboratorRepositoryProvider));
});

final uploadPropertyFileUseCaseProvider = Provider<UploadPropertyFileUseCase>((ref) {
  return UploadPropertyFileUseCase(ref.watch(collaboratorRepositoryProvider));
});

final getPlansUseCaseProvider = Provider<GetPlansUseCase>((ref) {
  return GetPlansUseCase(ref.watch(collaboratorRepositoryProvider));
});

final getSubscriptionsUseCaseProvider = Provider<GetSubscriptionsUseCase>((ref) {
  return GetSubscriptionsUseCase(ref.watch(collaboratorRepositoryProvider));
});

final requestSubscriptionUseCaseProvider = Provider<RequestSubscriptionUseCase>((ref) {
  return RequestSubscriptionUseCase(ref.watch(collaboratorRepositoryProvider));
});
