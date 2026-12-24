import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/property.dart';
import '../entities/property_filter.dart';
import '../repositories/property_repository.dart';

/// Use Case : rechercher des biens selon des critères.
class GetPropertiesUseCase implements UseCase<List<Property>, PropertyFilter> {
  const GetPropertiesUseCase(this._repository);

  final PropertyRepository _repository;

  @override
  Future<Either<Failure, List<Property>>> call(PropertyFilter params) {
    return _repository.getProperties(params);
  }
}

/// Use Case : charger le détail d'un bien à partir de son identifiant.
class GetPropertyUseCase implements UseCase<Property, int> {
  const GetPropertyUseCase(this._repository);

  final PropertyRepository _repository;

  @override
  Future<Either<Failure, Property>> call(int params) {
    return _repository.getProperty(params);
  }
}

/// Use Case : ajouter / retirer un bien des favoris.
class ToggleFavoriteUseCase implements UseCase<bool, int> {
  const ToggleFavoriteUseCase(this._repository);

  final PropertyRepository _repository;

  @override
  Future<Either<Failure, bool>> call(int params) {
    return _repository.toggleFavorite(params);
  }
}

/// Paramètres du signalement d'une annonce.
class ReportPropertyParams {
  const ReportPropertyParams({
    required this.propertyId,
    required this.reason,
    this.details,
  });

  final int propertyId;

  /// Valeur attendue par l'API : `indisponible`, `informations_fausses`,
  /// `bien_inexistant`, `arnaque` ou `autre`.
  final String reason;
  final String? details;
}

/// Use Case : signaler une annonce à l'équipe EstoraCI.
class ReportPropertyUseCase implements UseCase<void, ReportPropertyParams> {
  const ReportPropertyUseCase(this._repository);

  final PropertyRepository _repository;

  @override
  Future<Either<Failure, void>> call(ReportPropertyParams params) {
    return _repository.reportProperty(
      params.propertyId,
      params.reason,
      params.details,
    );
  }
}
