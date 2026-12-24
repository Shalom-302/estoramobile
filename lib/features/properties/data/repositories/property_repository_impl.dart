import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/network/error_mapper.dart';
import '../../domain/entities/property.dart';
import '../../domain/entities/property_filter.dart';
import '../../domain/repositories/property_repository.dart';
import '../datasources/property_remote_data_source.dart';

/// Implémentation du dépôt des biens.
///
/// Son unique responsabilité : appeler la *datasource* et traduire ses
/// exceptions en [Failure] (via `guardRepository`). Aucune exception ne
/// franchit cette frontière.
class PropertyRepositoryImpl implements PropertyRepository {
  PropertyRepositoryImpl(this._remote);

  final PropertyRemoteDataSource _remote;

  @override
  Future<Either<Failure, List<Property>>> getProperties(PropertyFilter filter) {
    return guardRepository(() => _remote.getProperties(filter));
  }

  @override
  Future<Either<Failure, Property>> getProperty(int id) {
    return guardRepository(() => _remote.getProperty(id));
  }

  @override
  Future<Either<Failure, bool>> toggleFavorite(int id) {
    return guardRepository(
      () => _remote.toggleFavorite(id),
      unauthorizedMessage: 'Connectez-vous pour enregistrer un favori.',
    );
  }

  @override
  Future<Either<Failure, void>> reportProperty(
    int id,
    String reason,
    String? details,
  ) {
    return guardRepository(
      () => _remote.reportProperty(id, reason, details),
      unauthorizedMessage: 'Connectez-vous pour signaler une annonce.',
    );
  }
}
