import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failures.dart';
import '../entities/property.dart';
import '../entities/property_filter.dart';

/// Contrat du dépôt des biens (couche DOMAIN).
///
/// Le domaine ne connaît que cette interface ; l'implémentation concrète
/// (API ou données simulées) est injectée par Riverpod.
abstract interface class PropertyRepository {
  /// Liste les biens publiés correspondant au [filter].
  Future<Either<Failure, List<Property>>> getProperties(PropertyFilter filter);

  /// Détail d'un bien.
  Future<Either<Failure, Property>> getProperty(int id);

  /// Ajoute ou retire le bien des favoris ; renvoie le nouvel état.
  Future<Either<Failure, bool>> toggleFavorite(int id);

  /// Signale une annonce (indisponible, fausse, inexistante...).
  Future<Either<Failure, void>> reportProperty(
    int id,
    String reason,
    String? details,
  );
}
