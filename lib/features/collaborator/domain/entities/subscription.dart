import 'package:equatable/equatable.dart';

/// Une formule d'abonnement de la grille (`PlanDetail`).
///
/// Les tarifs sont INDICATIFS : l'abonnement est activé par l'équipe
/// EstoraCI après réception du paiement.
class SubscriptionPlan extends Equatable {
  const SubscriptionPlan({
    required this.code,
    required this.name,
    required this.priceMonthly,
    required this.description,
    this.maxActiveListings,
  });

  /// Code technique : `essentiel`, `pro` ou `premium`.
  final String code;
  final String name;

  /// Prix mensuel en FCFA.
  final int priceMonthly;

  /// Nombre maximal d'annonces actives (`null` = illimité).
  final int? maxActiveListings;
  final String description;

  @override
  List<Object?> get props =>
      [code, name, priceMonthly, maxActiveListings, description];
}

/// État d'une demande d'abonnement.
enum SubscriptionStatus {
  enAttente('en_attente', 'En attente d\'activation'),
  active('active', 'Actif'),
  expiree('expiree', 'Expiré'),
  annulee('annulee', 'Annulé');

  const SubscriptionStatus(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static SubscriptionStatus fromApi(String? value) =>
      values.firstWhere((s) => s.apiValue == value, orElse: () => enAttente);
}

/// Une demande d'abonnement du collaborateur (`GetSubscriptionDetail`).
class Subscription extends Equatable {
  const Subscription({
    required this.id,
    required this.plan,
    required this.status,
    required this.amount,
    required this.requestedAt,
    this.paymentReference,
    this.activatedAt,
    this.expiresAt,
    this.isOverdue = false,
    this.adminNote,
  });

  final int id;

  /// Code de la formule (`essentiel`, `pro`, `premium`).
  final String plan;
  final SubscriptionStatus status;

  /// Montant mensuel en FCFA au moment de la demande.
  final int amount;

  /// Référence du paiement communiquée par le collaborateur (facultatif).
  final String? paymentReference;
  final DateTime requestedAt;
  final DateTime? activatedAt;
  final DateTime? expiresAt;

  /// Vrai si la demande attend depuis plus longtemps que le délai promis.
  final bool isOverdue;

  /// Message de l'équipe EstoraCI, le cas échéant.
  final String? adminNote;

  bool get isPending => status == SubscriptionStatus.enAttente;
  bool get isActive => status == SubscriptionStatus.active;

  @override
  List<Object?> get props => [
        id,
        plan,
        status,
        amount,
        paymentReference,
        requestedAt,
        activatedAt,
        expiresAt,
        isOverdue,
        adminNote,
      ];
}
