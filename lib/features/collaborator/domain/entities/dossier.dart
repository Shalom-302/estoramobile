import 'package:equatable/equatable.dart';

/// Étapes d'un dossier client, du premier contact à la vente.
///
/// L'ordre de déclaration EST l'ordre du parcours : [step] s'en sert pour
/// dessiner la barre de progression.
enum DossierStage {
  contact('contact', 'Premier contact'),
  visitePlanifiee('visite_planifiee', 'Visite planifiée'),
  visiteEffectuee('visite_effectuee', 'Visite effectuée'),
  offre('offre', 'Offre en cours'),
  notaire('notaire', 'Chez le notaire'),
  vendu('vendu', 'Vendu'),
  abandonne('abandonne', 'Abandonné');

  const DossierStage(this.apiValue, this.label);

  final String apiValue;
  final String label;

  /// Nombre d'étapes du parcours nominal (hors « abandonné »).
  static const int totalSteps = 6;

  /// Un dossier vendu ou abandonné est terminé.
  bool get isClosed => this == vendu || this == abandonne;

  /// Position dans le parcours, de 1 à [totalSteps] (0 si abandonné).
  int get step => this == abandonne ? 0 : index + 1;

  static DossierStage fromApi(String? value) =>
      values.firstWhere((s) => s.apiValue == value, orElse: () => contact);
}

/// État de la commission liée à un dossier.
enum CommissionStatus {
  estimee('estimee', 'Estimée'),
  validee('validee', 'Validée'),
  payee('payee', 'Payée');

  const CommissionStatus(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static CommissionStatus fromApi(String? value) =>
      values.firstWhere((s) => s.apiValue == value, orElse: () => estimee);
}

/// Entité métier : le suivi d'un client intéressé par un bien.
class Dossier extends Equatable {
  const Dossier({
    required this.id,
    required this.clientName,
    required this.propertyId,
    required this.propertyTitle,
    required this.stage,
    required this.commissionAmount,
    required this.commissionStatus,
    required this.createdAt,
    this.clientPhone,
    this.note,
  });

  final int id;
  final String clientName;
  final String? clientPhone;
  final int propertyId;
  final String propertyTitle;
  final DossierStage stage;

  /// Commission attendue ou acquise, en FCFA.
  final int commissionAmount;
  final CommissionStatus commissionStatus;
  final String? note;
  final DateTime createdAt;

  @override
  List<Object?> get props => [
        id,
        clientName,
        clientPhone,
        propertyId,
        propertyTitle,
        stage,
        commissionAmount,
        commissionStatus,
        note,
        createdAt,
      ];
}
