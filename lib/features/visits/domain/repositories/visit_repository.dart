import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failures.dart';
import '../entities/visit.dart';

/// Contrat du dépôt des visites (couche DOMAIN).
abstract interface class VisitRepository {
  /// Les visites demandées par l'utilisateur connecté, ou — si [received] —
  /// celles reçues sur ses biens (collaborateur).
  Future<Either<Failure, List<Visit>>> getVisits({bool received = false});

  /// Demande une visite (sur place ou vidéo WhatsApp) pour un bien.
  Future<Either<Failure, Visit>> requestVisit({
    required int propertyId,
    required VisitMode mode,
    required DateTime scheduledAt,
    String? note,
  });

  /// Change l'état d'une visite. L'acheteur peut seulement annuler ; le
  /// collaborateur confirme, clôture ou annule.
  Future<Either<Failure, Visit>> updateStatus({
    required int visitId,
    required VisitStatus status,
  });
}
