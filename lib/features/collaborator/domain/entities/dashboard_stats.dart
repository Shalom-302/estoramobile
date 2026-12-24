import 'package:equatable/equatable.dart';

/// Chiffres clés du tableau de bord collaborateur (`DashboardDetail`).
class DashboardStats extends Equatable {
  const DashboardStats({
    required this.name,
    required this.isCertified,
    required this.publishedCount,
    required this.pendingCount,
    required this.rejectedCount,
    required this.soldCount,
    required this.openVisits,
    required this.commissionEstimated,
    required this.commissionValidated,
    required this.commissionPaid,
  });

  /// Nom affiché du collaborateur.
  final String name;

  /// Vrai si EstoraCI a certifié ce collaborateur. Le badge « certifié »
  /// n'est montré QUE dans ce cas.
  final bool isCertified;

  /// Biens en ligne.
  final int publishedCount;

  /// Biens en cours de vérification.
  final int pendingCount;

  /// Biens renvoyés pour correction.
  final int rejectedCount;

  /// Biens vendus.
  final int soldCount;

  /// Visites en attente ou confirmées sur les biens du collaborateur.
  final int openVisits;

  /// Commissions attendues sur les dossiers en cours (FCFA).
  final int commissionEstimated;

  /// Commissions acquises après vente validée (FCFA).
  final int commissionValidated;

  /// Commissions déjà versées (FCFA).
  final int commissionPaid;

  @override
  List<Object?> get props => [
        name,
        isCertified,
        publishedCount,
        pendingCount,
        rejectedCount,
        soldCount,
        openVisits,
        commissionEstimated,
        commissionValidated,
        commissionPaid,
      ];
}
