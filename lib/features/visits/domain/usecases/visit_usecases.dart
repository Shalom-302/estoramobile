import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/visit.dart';
import '../repositories/visit_repository.dart';

/// Use Case : lister mes visites.
///
/// Le paramètre booléen choisit la liste : `false` = les visites que j'ai
/// demandées, `true` = celles reçues sur mes biens (collaborateur).
class GetVisitsUseCase implements UseCase<List<Visit>, bool> {
  const GetVisitsUseCase(this._repository);

  final VisitRepository _repository;

  @override
  Future<Either<Failure, List<Visit>>> call(bool params) {
    return _repository.getVisits(received: params);
  }
}

/// Use Case : confirmer, clôturer ou annuler une visite.
class UpdateVisitStatusUseCase
    implements UseCase<Visit, UpdateVisitStatusParams> {
  const UpdateVisitStatusUseCase(this._repository);

  final VisitRepository _repository;

  @override
  Future<Either<Failure, Visit>> call(UpdateVisitStatusParams params) {
    return _repository.updateStatus(
      visitId: params.visitId,
      status: params.status,
    );
  }
}

class UpdateVisitStatusParams extends Equatable {
  const UpdateVisitStatusParams({required this.visitId, required this.status});

  final int visitId;
  final VisitStatus status;

  @override
  List<Object?> get props => [visitId, status];
}

/// Use Case : demander une visite.
///
/// Règle métier portée par le domaine : une visite ne peut pas être
/// planifiée dans le passé.
class RequestVisitUseCase implements UseCase<Visit, RequestVisitParams> {
  const RequestVisitUseCase(this._repository);

  final VisitRepository _repository;

  @override
  Future<Either<Failure, Visit>> call(RequestVisitParams params) async {
    if (params.scheduledAt.isBefore(DateTime.now())) {
      return const Left(
        ValidationFailure('Choisissez une date et une heure à venir.'),
      );
    }
    return _repository.requestVisit(
      propertyId: params.propertyId,
      mode: params.mode,
      scheduledAt: params.scheduledAt,
      note: params.note,
    );
  }
}

class RequestVisitParams extends Equatable {
  const RequestVisitParams({
    required this.propertyId,
    required this.mode,
    required this.scheduledAt,
    this.note,
  });

  final int propertyId;
  final VisitMode mode;
  final DateTime scheduledAt;
  final String? note;

  @override
  List<Object?> get props => [propertyId, mode, scheduledAt, note];
}
