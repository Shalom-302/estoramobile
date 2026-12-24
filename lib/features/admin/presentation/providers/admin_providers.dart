import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_environment.dart';
import '../../../../core/providers/core_providers.dart';
import '../../data/datasources/admin_remote_data_source.dart';
import '../../data/datasources/admin_remote_data_source_mock.dart';
import '../../data/repositories/admin_repository_impl.dart';
import '../../domain/repositories/admin_repository.dart';
import '../../domain/usecases/admin_usecases.dart';

/// Injection de dépendances de la feature « admin » (back-office).

final adminRemoteDataSourceProvider = Provider<AdminRemoteDataSource>((ref) {
  if (AppEnvironment.useMockData) return AdminRemoteDataSourceMock();
  return AdminRemoteDataSourceImpl(ref.watch(dioProvider));
});

final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  return AdminRepositoryImpl(ref.watch(adminRemoteDataSourceProvider));
});

final getPendingPropertiesUseCaseProvider =
    Provider<GetPendingPropertiesUseCase>((ref) {
  return GetPendingPropertiesUseCase(ref.watch(adminRepositoryProvider));
});

final getPropertyDocumentsUseCaseProvider =
    Provider<GetPropertyDocumentsUseCase>((ref) {
  return GetPropertyDocumentsUseCase(ref.watch(adminRepositoryProvider));
});

final downloadDocumentUseCaseProvider = Provider<DownloadDocumentUseCase>((ref) {
  return DownloadDocumentUseCase(ref.watch(adminRepositoryProvider));
});

final decidePropertyUseCaseProvider = Provider<DecidePropertyUseCase>((ref) {
  return DecidePropertyUseCase(ref.watch(adminRepositoryProvider));
});

final getAdminSubscriptionsUseCaseProvider =
    Provider<GetAdminSubscriptionsUseCase>((ref) {
  return GetAdminSubscriptionsUseCase(ref.watch(adminRepositoryProvider));
});

final activateSubscriptionUseCaseProvider =
    Provider<ActivateSubscriptionUseCase>((ref) {
  return ActivateSubscriptionUseCase(ref.watch(adminRepositoryProvider));
});

final cancelSubscriptionUseCaseProvider =
    Provider<CancelSubscriptionUseCase>((ref) {
  return CancelSubscriptionUseCase(ref.watch(adminRepositoryProvider));
});

final getReportsUseCaseProvider = Provider<GetReportsUseCase>((ref) {
  return GetReportsUseCase(ref.watch(adminRepositoryProvider));
});

final resolveReportUseCaseProvider = Provider<ResolveReportUseCase>((ref) {
  return ResolveReportUseCase(ref.watch(adminRepositoryProvider));
});

final getMembersUseCaseProvider = Provider<GetMembersUseCase>((ref) {
  return GetMembersUseCase(ref.watch(adminRepositoryProvider));
});

final setMemberRoleUseCaseProvider = Provider<SetMemberRoleUseCase>((ref) {
  return SetMemberRoleUseCase(ref.watch(adminRepositoryProvider));
});

final setMemberCertificationUseCaseProvider =
    Provider<SetMemberCertificationUseCase>((ref) {
  return SetMemberCertificationUseCase(ref.watch(adminRepositoryProvider));
});
