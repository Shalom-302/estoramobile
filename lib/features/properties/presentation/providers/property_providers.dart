import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_environment.dart';
import '../../../../core/providers/core_providers.dart';
import '../../data/datasources/property_remote_data_source.dart';
import '../../data/datasources/property_remote_data_source_mock.dart';
import '../../data/repositories/property_repository_impl.dart';
import '../../domain/entities/property.dart';
import '../../domain/repositories/property_repository.dart';
import '../../domain/usecases/property_usecases.dart';

/// Injection de dépendances de la feature « properties ».
///
/// Chaîne : DataSource → Repository → Use Cases. Le choix entre données
/// simulées et API réelle se fait ICI, à un seul endroit.

final propertyRemoteDataSourceProvider =
    Provider<PropertyRemoteDataSource>((ref) {
  if (AppEnvironment.useMockData) {
    return PropertyRemoteDataSourceMock();
  }
  return PropertyRemoteDataSourceImpl(ref.watch(dioProvider));
});

final propertyRepositoryProvider = Provider<PropertyRepository>((ref) {
  return PropertyRepositoryImpl(ref.watch(propertyRemoteDataSourceProvider));
});

final getPropertiesUseCaseProvider = Provider<GetPropertiesUseCase>((ref) {
  return GetPropertiesUseCase(ref.watch(propertyRepositoryProvider));
});

final getPropertyUseCaseProvider = Provider<GetPropertyUseCase>((ref) {
  return GetPropertyUseCase(ref.watch(propertyRepositoryProvider));
});

final reportPropertyUseCaseProvider = Provider<ReportPropertyUseCase>((ref) {
  return ReportPropertyUseCase(ref.watch(propertyRepositoryProvider));
});

final toggleFavoriteUseCaseProvider = Provider<ToggleFavoriteUseCase>((ref) {
  return ToggleFavoriteUseCase(ref.watch(propertyRepositoryProvider));
});

/// Détail d'un bien, mis en cache par identifiant (`family`).
///
/// `autoDispose` : le cache est libéré quand l'écran de détail est fermé.
final propertyDetailProvider =
    FutureProvider.autoDispose.family<Property, int>((ref, id) async {
  final result = await ref.watch(getPropertyUseCaseProvider).call(id);
  return result.match((failure) => throw failure, (property) => property);
});
