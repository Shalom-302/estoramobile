import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../properties/domain/entities/property.dart';
import '../../domain/entities/dashboard_stats.dart';
import '../../domain/entities/dossier.dart';
import '../../domain/usecases/collaborator_usecases.dart';
import '../providers/collaborator_providers.dart';

/// Tout ce que l'écran du tableau de bord affiche, en un seul objet.
class DashboardData extends Equatable {
  const DashboardData({
    required this.stats,
    required this.properties,
    required this.dossiers,
  });

  final DashboardStats stats;
  final List<Property> properties;
  final List<Dossier> dossiers;

  @override
  List<Object?> get props => [stats, properties, dossiers];
}

/// Contrôleur du tableau de bord collaborateur.
///
/// Les trois appels (chiffres, biens, dossiers) partent EN PARALLÈLE : on
/// lance les trois `Future` avant le premier `await`. L'écran s'affiche
/// d'un coup, une fois tout reçu.
class DashboardController extends AsyncNotifier<DashboardData> {
  @override
  Future<DashboardData> build() => _fetch();

  Future<DashboardData> _fetch() async {
    final statsFuture =
        ref.read(getDashboardUseCaseProvider).call(const NoParams());
    final propertiesFuture =
        ref.read(getMyPropertiesUseCaseProvider).call(const NoParams());
    final dossiersFuture =
        ref.read(getDossiersUseCaseProvider).call(const NoParams());

    final stats = await statsFuture;
    final properties = await propertiesFuture;
    final dossiers = await dossiersFuture;

    // `match` : un échec sur l'un des trois appels fait échouer l'ensemble.
    return DashboardData(
      stats: stats.match((f) => throw f, (v) => v),
      properties: properties.match((f) => throw f, (v) => v),
      dossiers: dossiers.match((f) => throw f, (v) => v),
    );
  }

  Future<void> refresh() async {
    state = await AsyncValue.guard(_fetch);
  }

  /// Fait avancer un dossier, puis recharge le tableau de bord.
  Future<Either<Failure, Dossier>> updateDossierStage(
    int dossierId,
    DossierStage stage,
  ) async {
    final result = await ref.read(updateDossierStageUseCaseProvider).call(
          UpdateDossierStageParams(dossierId: dossierId, stage: stage),
        );
    if (result.isRight()) await refresh();
    return result;
  }

  /// Ouvre un dossier client, puis recharge le tableau de bord.
  Future<Either<Failure, Dossier>> createDossier(
    CreateDossierParams params,
  ) async {
    final result = await ref.read(createDossierUseCaseProvider).call(params);
    if (result.isRight()) await refresh();
    return result;
  }
}

final dashboardControllerProvider =
    AsyncNotifierProvider<DashboardController, DashboardData>(
  DashboardController.new,
);
