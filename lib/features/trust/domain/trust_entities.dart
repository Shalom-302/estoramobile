/// Entités de la V2 « Confiance et orchestration ».
///
/// EstoraCI ne certifie jamais un titre : elle contrôle qu'un dossier est
/// complet, puis un partenaire agréé (notaire, géomètre) l'audite.
library;

/// Niveau de confiance d'un bien, du plus faible au plus fort.
enum TrustLevel {
  declare(
    'Pièces déclarées',
    'Pièces déclarées par le vendeur, non contrôlées',
  ),
  dossierComplet('Dossier complet', 'Dossier complet, contrôlé techniquement'),
  audite('Audité', 'Audité par un partenaire agréé');

  const TrustLevel(this.shortLabel, this.label);

  /// Libellé du badge sur une carte.
  final String shortLabel;

  /// Libellé complet sur la fiche.
  final String label;
}

/// État d'une pièce du dossier après le contrôle de complétude.
enum EvidenceStatus { acceptee, aControler, manquante }

/// Une pièce du coffre-fort de preuves.
class EvidenceDoc {
  const EvidenceDoc({
    required this.id,
    required this.label,
    required this.status,
    this.sha256,
    this.uploadedAt,
    this.uploadedBy,
  });

  final int id;
  final String label;
  final EvidenceStatus status;

  /// Empreinte du fichier, calculée au dépôt (`null` si la pièce manque).
  final String? sha256;
  final DateTime? uploadedAt;
  final String? uploadedBy;

  bool get isSealed => sha256 != null;

  /// Empreinte abrégée : `3fa9 c1d2 … 77e0`.
  String get shortHash {
    final h = sha256;
    if (h == null) return '';
    return '${h.substring(0, 4)} ${h.substring(4, 8)} … '
        '${h.substring(h.length - 4)}';
  }
}

/// Une ligne du journal : qui a fait quoi sur une pièce, et quand.
class AccessLogEntry {
  const AccessLogEntry({
    required this.propertyId,
    required this.actor,
    this.realName,
    required this.action,
    required this.at,
  });

  final int propertyId;

  /// Rôle affiché : « Notaire agréé », jamais le nom du cabinet.
  final String actor;

  /// Nom réel du partenaire, visible de l'administration UNIQUEMENT.
  final String? realName;
  final String action;
  final DateTime at;
}

/// Type de cabinet partenaire.
enum PartnerKind {
  geometre('Géomètre-expert'),
  notaire('Étude notariale');

  const PartnerKind(this.label);
  final String label;
}

/// Un cabinet partenaire agréé. Ceux de la démonstration sont FICTIFS.
class Partner {
  const Partner({required this.name, required this.kind, required this.zone});

  final String name;
  final PartnerKind kind;
  final String zone;
}

/// Un forfait d'audit Estora Check.
class AuditPackage {
  const AuditPackage({
    required this.code,
    required this.name,
    required this.price,
    required this.delay,
    required this.includes,
    required this.withSurveyor,
  });

  final String code;
  final String name;

  /// Prix en FCFA.
  final int price;
  final String delay;
  final List<String> includes;

  /// Vrai si un géomètre contrôle le bornage sur le terrain.
  final bool withSurveyor;
}

/// Étapes d'un audit, dans l'ordre.
enum AuditStep {
  commande('Commande enregistrée', 'Votre demande d\'audit est créée.'),
  paiement('Paiement confirmé', 'Le forfait est réglé.'),
  geometre(
    'Transmis au géomètre',
    'Contrôle du bornage et des coordonnées sur le terrain.',
  ),
  rapportGeometre(
    'Rapport du géomètre déposé',
    'Le rapport signé est scellé dans le coffre-fort.',
  ),
  notaire(
    'Transmis au notaire',
    'Contrôle du titre à la Conservation foncière.',
  ),
  rapportNotaire(
    'Rapport du notaire déposé',
    'Le rapport signé est scellé dans le coffre-fort.',
  ),
  termine('Audit terminé', 'Le résultat est affiché sur la fiche du bien.');

  const AuditStep(this.title, this.detail);

  final String title;
  final String detail;
}

/// Conclusion du rapport d'un partenaire.
enum ReportConclusion {
  favorable('Favorable', 'Aucune anomalie relevée.'),
  reserves('Favorable avec réserves', 'Des points restent à régulariser.'),
  defavorable('Défavorable', 'Le partenaire déconseille l\'achat en l\'état.');

  const ReportConclusion(this.label, this.detail);

  final String label;
  final String detail;
}

/// Une commande d'audit Estora Check.
class AuditOrder {
  const AuditOrder({
    required this.id,
    required this.propertyId,
    required this.propertyTitle,
    required this.propertyPlace,
    required this.requesterId,
    required this.requesterName,
    required this.package,
    required this.done,
    this.conclusion,
    this.observations,
  });

  final int id;
  final int propertyId;
  final String propertyTitle;
  final String propertyPlace;
  final int requesterId;
  final String requesterName;
  final AuditPackage package;

  /// Étapes franchies, avec leur date.
  final Map<AuditStep, DateTime> done;

  /// Conclusion du notaire, une fois son rapport déposé.
  final ReportConclusion? conclusion;
  final String? observations;

  /// Étapes de cette commande : sans géomètre pour le forfait « titre seul ».
  List<AuditStep> get steps => [
    for (final s in AuditStep.values)
      if (package.withSurveyor ||
          (s != AuditStep.geometre && s != AuditStep.rapportGeometre))
        s,
  ];

  bool get isFinished => done.containsKey(AuditStep.termine);

  /// Prochaine étape à franchir (`null` si l'audit est terminé).
  AuditStep? get nextStep {
    for (final s in steps) {
      if (!done.containsKey(s)) return s;
    }
    return null;
  }

  /// Dernière étape franchie.
  AuditStep get currentStep => steps.lastWhere(done.containsKey);

  /// Le dossier est chez le notaire, qui n'a pas encore rendu son rapport.
  bool get awaitsNotary =>
      done.containsKey(AuditStep.notaire) &&
      !done.containsKey(AuditStep.rapportNotaire);

  bool get isFavorable =>
      isFinished &&
      (conclusion == ReportConclusion.favorable ||
          conclusion == ReportConclusion.reserves);

  DateTime? get finishedAt => done[AuditStep.termine];

  AuditOrder copyWith({
    Map<AuditStep, DateTime>? done,
    ReportConclusion? conclusion,
    String? observations,
  }) {
    return AuditOrder(
      id: id,
      propertyId: propertyId,
      propertyTitle: propertyTitle,
      propertyPlace: propertyPlace,
      requesterId: requesterId,
      requesterName: requesterName,
      package: package,
      done: done ?? this.done,
      conclusion: conclusion ?? this.conclusion,
      observations: observations ?? this.observations,
    );
  }
}
