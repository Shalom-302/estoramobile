import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/network/error_mapper.dart';
import '../../domain/entities/visit.dart';
import '../../domain/repositories/visit_repository.dart';
import '../datasources/visit_remote_data_source.dart';

/// Implémentation du dépôt des visites : délègue à la *datasource* et
/// convertit les exceptions en `Failure`.
class VisitRepositoryImpl implements VisitRepository {
  VisitRepositoryImpl(this._remote);

  final VisitRemoteDataSource _remote;

  @override
  Future<Either<Failure, List<Visit>>> getVisits({bool received = false}) {
    return guardRepository(() => _remote.getVisits(received: received));
  }

  @override
  Future<Either<Failure, Visit>> requestVisit({
    required int propertyId,
    required VisitMode mode,
    required DateTime scheduledAt,
    String? note,
  }) {
    return guardRepository(
      () => _remote.requestVisit(
        propertyId: propertyId,
        mode: mode,
        scheduledAt: scheduledAt,
        note: note,
      ),
      unauthorizedMessage: 'Connectez-vous pour demander une visite.',
    );
  }

  @override
  Future<Either<Failure, Visit>> updateStatus({
    required int visitId,
    required VisitStatus status,
  }) {
    return guardRepository(
      () => _remote.updateStatus(visitId: visitId, status: status),
    );
  }
}
