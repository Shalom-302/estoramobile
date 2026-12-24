import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/visit.dart';
import '../../domain/usecases/visit_usecases.dart';
import '../providers/visit_providers.dart';

/// Contrôleur d'une liste de visites.
///
/// Provider `family` paramétré par `received` : `false` = « Mes demandes »
/// (acheteur), `true` = « Reçues » sur mes biens (collaborateur). Chaque
/// liste a son propre état de chargement.
class VisitsController extends FamilyAsyncNotifier<List<Visit>, bool> {
  @override
  Future<List<Visit>> build(bool arg) => _fetch();

  Future<List<Visit>> _fetch() async {
    final result = await ref.read(getVisitsUseCaseProvider).call(arg);
    return result.match((failure) => throw failure, (visits) => visits);
  }

  Future<void> refresh() async {
    state = await AsyncValue.guard(_fetch);
  }

  /// Demande une visite. Renvoie un `Either` pour que l'écran appelant
  /// affiche soit la confirmation, soit le message d'erreur.
  Future<Either<Failure, Visit>> requestVisit({
    required int propertyId,
    required VisitMode mode,
    required DateTime scheduledAt,
    String? note,
  }) async {
    final result = await ref.read(requestVisitUseCaseProvider).call(
          RequestVisitParams(
            propertyId: propertyId,
            mode: mode,
            scheduledAt: scheduledAt,
            note: note,
          ),
        );
    if (result.isRight()) {
      await refresh();
    }
    return result;
  }

  /// Confirme, clôture ou annule une visite, puis recharge la liste.
  Future<Either<Failure, Visit>> updateStatus(
    int visitId,
    VisitStatus status,
  ) async {
    final result = await ref.read(updateVisitStatusUseCaseProvider).call(
          UpdateVisitStatusParams(visitId: visitId, status: status),
        );
    if (result.isRight()) {
      await refresh();
    }
    return result;
  }
}

final visitsControllerProvider =
    AsyncNotifierProvider.family<VisitsController, List<Visit>, bool>(
  VisitsController.new,
);
