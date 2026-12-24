import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../properties/domain/entities/property.dart';
import '../domain/trust_entities.dart';

/// Données SIMULÉES de la V2 (aucun serveur). Tout vit en mémoire : fermer
/// l'application remet la démonstration à zéro.
///
/// Les cabinets, les rapports et les empreintes sont des exemples. Ils
/// montrent le parcours cible, pas un audit réel.
class TrustState {
  const TrustState({required this.orders, required this.log});

  final List<AuditOrder> orders;
  final List<AccessLogEntry> log;
}

class TrustDemoStore extends Notifier<TrustState> {
  /// Cabinets fictifs de la démonstration.
  static const surveyor = Partner(
    name: 'Cabinet Topo-Lagune (démo)',
    kind: PartnerKind.geometre,
    zone: 'Abidjan et Grand-Bassam',
  );
  static const notary = Partner(
    name: 'Étude notariale Riviera (démo)',
    kind: PartnerKind.notaire,
    zone: 'Abidjan',
  );

  /// L'identité des partenaires reste connue d'EstoraCI seule : ni le
  /// vendeur (risque de corruption) ni l'acheteur ne la voient. Partout
  /// ailleurs que dans l'administration, on affiche ces libellés.
  static const anonymousNotary = 'Un notaire agréé';
  static const anonymousSurveyor = 'Un géomètre agréé';

  /// Forfaits : tarifs indicatifs, à fixer après devis des partenaires.
  static const packages = [
    AuditPackage(
      code: 'titre',
      name: 'Contrôle du titre',
      price: 25000,
      delay: '5 jours ouvrés',
      withSurveyor: false,
      includes: [
        'Authenticité du titre auprès de la Conservation foncière',
        'État des hypothèques et des oppositions',
        'Rapport signé par le notaire',
      ],
    ),
    AuditPackage(
      code: 'titre_bornage',
      name: 'Titre et bornage',
      price: 50000,
      delay: '8 jours ouvrés',
      withSurveyor: true,
      includes: [
        'Tout le forfait « Contrôle du titre »',
        'Vérification des bornes et des coordonnées sur le terrain',
        'Recherche de chevauchement avec une autre parcelle',
      ],
    ),
    AuditPackage(
      code: 'complet',
      name: 'Audit complet',
      price: 75000,
      delay: '10 jours ouvrés',
      withSurveyor: true,
      includes: [
        'Tout le forfait « Titre et bornage »',
        'Contrôle du permis de construire et de la conformité',
        'Accompagnement jusqu\'au dépôt des fonds chez le notaire',
      ],
    ),
  ];

  static DateTime _ago({int days = 0, int hours = 0}) =>
      DateTime.now().subtract(Duration(days: days, hours: hours));

  @override
  TrustState build() {
    return TrustState(
      orders: [
        // Audit terminé : la villa n° 1 porte déjà le badge « Audité ».
        AuditOrder(
          id: 9001,
          propertyId: 1,
          propertyTitle: 'Villa contemporaine 5 pièces avec piscine',
          propertyPlace: 'Abidjan',
          requesterId: 2,
          requesterName: 'Aya Koné',
          package: packages[2],
          conclusion: ReportConclusion.favorable,
          observations:
              'Titre authentique, aucune hypothèque inscrite. Bornes en place.',
          done: {
            AuditStep.commande: _ago(days: 21),
            AuditStep.paiement: _ago(days: 21),
            AuditStep.geometre: _ago(days: 20),
            AuditStep.rapportGeometre: _ago(days: 16),
            AuditStep.notaire: _ago(days: 16),
            AuditStep.rapportNotaire: _ago(days: 12),
            AuditStep.termine: _ago(days: 12),
          },
        ),
        // Audit en cours : le dossier du terrain n° 9 attend le notaire.
        AuditOrder(
          id: 9002,
          propertyId: 9,
          propertyTitle: 'Terrain 600 m² en angle, zone résidentielle',
          propertyPlace: 'Abidjan',
          requesterId: 2,
          requesterName: 'Aya Koné',
          package: packages[1],
          done: {
            AuditStep.commande: _ago(days: 6),
            AuditStep.paiement: _ago(days: 6),
            AuditStep.geometre: _ago(days: 5),
            AuditStep.rapportGeometre: _ago(days: 2),
            AuditStep.notaire: _ago(days: 2),
          },
        ),
      ],
      log: [
        AccessLogEntry(
          propertyId: 9,
          actor: anonymousSurveyor,
          realName: surveyor.name,
          action: 'a consulté l\'extrait topographique',
          at: _ago(days: 4, hours: 3),
        ),
        AccessLogEntry(
          propertyId: 9,
          actor: anonymousSurveyor,
          realName: surveyor.name,
          action: 'a déposé son rapport de bornage',
          at: _ago(days: 2),
        ),
        AccessLogEntry(
          propertyId: 1,
          actor: anonymousNotary,
          realName: notary.name,
          action: 'a déposé son rapport',
          at: _ago(days: 12),
        ),
      ],
    );
  }

  // ------------------------------------------------------------- Lecture

  /// Dernier audit terminé d'un bien, s'il existe.
  AuditOrder? lastFinished(int propertyId) {
    final list =
        state.orders
            .where((o) => o.propertyId == propertyId && o.isFinished)
            .toList()
          ..sort((a, b) => b.finishedAt!.compareTo(a.finishedAt!));
    return list.isEmpty ? null : list.first;
  }

  /// Audit en cours sur un bien (un seul à la fois).
  AuditOrder? activeOn(int propertyId) => state.orders
      .where((o) => o.propertyId == propertyId && !o.isFinished)
      .firstOrNull;

  /// Niveau de confiance d'un bien.
  ///
  /// `audite` ne vient QUE d'un rapport favorable d'un partenaire. Ce que la
  /// V1 appelait « vérifié » (contrôle fait par EstoraCI) devient
  /// « dossier complet ».
  TrustLevel levelOf(Property property) {
    if (lastFinished(property.id)?.isFavorable ?? false) {
      return TrustLevel.audite;
    }
    return property.legalStatus == LegalStatus.verifie
        ? TrustLevel.dossierComplet
        : TrustLevel.declare;
  }

  /// Pièces du coffre-fort d'un bien, selon son type de titre.
  List<EvidenceDoc> documentsOf(Property property) {
    final complete = property.legalStatus == LegalStatus.verifie;
    final labels = <String>[
      'Pièce d\'identité du propriétaire',
      'Mandat de vente signé',
      ...switch (property.documentType) {
        DocumentType.acd => [
          'Arrêté de Concession Définitive (ACD)',
          'Extrait topographique visé',
        ],
        DocumentType.titreFoncier => ['Titre Foncier', 'Relevé cadastral'],
        DocumentType.attestationVillageoise => [
          'Attestation villageoise',
          'Fiche de cession',
          'Plan de lotissement approuvé',
          'Certificat de non-litige',
        ],
        _ => [property.documentType.label],
      },
      if (!property.isLand) ...[
        'Permis de construire',
        'Certificat de conformité',
      ],
    ];
    final by = property.collaborator.fullName;
    final docs = <EvidenceDoc>[];
    for (var i = 0; i < labels.length; i++) {
      final id = property.id * 100 + i;
      // Dossier incomplet : la dernière pièce manque, l'avant-dernière
      // attend son contrôle.
      final missing = !complete && i == labels.length - 1;
      final pending = !complete && i == labels.length - 2;
      docs.add(
        EvidenceDoc(
          id: id,
          label: labels[i],
          status: missing
              ? EvidenceStatus.manquante
              : pending
              ? EvidenceStatus.aControler
              : EvidenceStatus.acceptee,
          sha256: missing ? null : _demoHash(id),
          uploadedAt: missing
              ? null
              : property.createdAt.add(Duration(minutes: 7 * (i + 1))),
          uploadedBy: missing ? null : by,
        ),
      );
    }
    // Les rapports déposés par les partenaires sont des pièces scellées.
    for (final order in state.orders.where(
      (o) => o.propertyId == property.id,
    )) {
      final surveyorAt = order.done[AuditStep.rapportGeometre];
      if (surveyorAt != null) {
        docs.add(
          EvidenceDoc(
            id: order.id * 10 + 1,
            label: 'Rapport de bornage',
            status: EvidenceStatus.acceptee,
            sha256: _demoHash(order.id * 10 + 1),
            uploadedAt: surveyorAt,
            uploadedBy: anonymousSurveyor,
          ),
        );
      }
      final notaryAt = order.done[AuditStep.rapportNotaire];
      if (notaryAt != null) {
        docs.add(
          EvidenceDoc(
            id: order.id * 10 + 2,
            label: 'Rapport du notaire',
            status: EvidenceStatus.acceptee,
            sha256: _demoHash(order.id * 10 + 2),
            uploadedAt: notaryAt,
            uploadedBy: anonymousNotary,
          ),
        );
      }
    }
    return docs;
  }

  /// Empreinte d'exemple, stable pour une pièce donnée (64 caractères
  /// hexadécimaux, comme un SHA-256). Ce n'est pas un vrai calcul.
  static String _demoHash(int seed) {
    var x = (seed * 2654435761 + 40503) & 0x7fffffff;
    final buffer = StringBuffer();
    for (var i = 0; i < 64; i++) {
      x = (x * 1103515245 + 12345) & 0x7fffffff;
      buffer.write(((x >> 16) & 0xf).toRadixString(16));
    }
    return buffer.toString();
  }

  // ------------------------------------------------------------- Actions

  /// Crée une commande d'audit et renvoie son identifiant.
  int order({
    required Property property,
    required AuditPackage package,
    required int requesterId,
    required String requesterName,
  }) {
    final id = 9100 + state.orders.length;
    state = TrustState(
      orders: [
        ...state.orders,
        AuditOrder(
          id: id,
          propertyId: property.id,
          propertyTitle: property.title,
          propertyPlace: property.place,
          requesterId: requesterId,
          requesterName: requesterName,
          package: package,
          done: {AuditStep.commande: DateTime.now()},
        ),
      ],
      log: state.log,
    );
    return id;
  }

  /// Franchit l'étape suivante d'une commande (bouton de démonstration).
  /// Le rapport du notaire est alors déposé avec une conclusion favorable.
  void advance(int orderId) {
    final order = state.orders.where((o) => o.id == orderId).firstOrNull;
    final next = order?.nextStep;
    if (order == null || next == null) return;
    if (next == AuditStep.rapportNotaire) {
      return submitNotaryReport(
        orderId: orderId,
        conclusion: ReportConclusion.favorable,
        observations: 'Titre authentique, aucune inscription relevée.',
      );
    }
    final (String actor, String? realName, String action) = switch (next) {
      AuditStep.paiement => (
        'EstoraCI',
        null,
        'a confirmé le paiement du forfait',
      ),
      AuditStep.geometre => (
        'EstoraCI',
        null,
        'a transmis le dossier au géomètre',
      ),
      AuditStep.rapportGeometre => (
        anonymousSurveyor,
        surveyor.name,
        'a déposé son rapport de bornage',
      ),
      AuditStep.notaire => (
        'EstoraCI',
        null,
        'a transmis le dossier au notaire',
      ),
      _ => ('EstoraCI', null, 'a clôturé l\'audit'),
    };
    _replace(
      order.copyWith(done: {...order.done, next: DateTime.now()}),
      AccessLogEntry(
        propertyId: order.propertyId,
        actor: actor,
        realName: realName,
        action: action,
        at: DateTime.now(),
      ),
    );
  }

  /// Le notaire dépose son rapport : l'audit est clôturé dans la foulée.
  /// Un rapport déjà déposé ne peut pas être remplacé.
  void submitNotaryReport({
    required int orderId,
    required ReportConclusion conclusion,
    required String observations,
  }) {
    final order = state.orders.where((o) => o.id == orderId).firstOrNull;
    if (order == null || !order.awaitsNotary) return;
    final now = DateTime.now();
    _replace(
      order.copyWith(
        conclusion: conclusion,
        observations: observations,
        done: {
          ...order.done,
          AuditStep.rapportNotaire: now,
          AuditStep.termine: now,
        },
      ),
      AccessLogEntry(
        propertyId: order.propertyId,
        actor: anonymousNotary,
        realName: notary.name,
        action: 'a déposé son rapport (${conclusion.label.toLowerCase()})',
        at: now,
      ),
    );
  }

  /// Inscrit une consultation de pièce au journal.
  void logAccess({
    required int propertyId,
    required String actor,
    String? realName,
    required String docLabel,
  }) {
    state = TrustState(
      orders: state.orders,
      log: [
        ...state.log,
        AccessLogEntry(
          propertyId: propertyId,
          actor: actor,
          realName: realName,
          action: 'a consulté « $docLabel »',
          at: DateTime.now(),
        ),
      ],
    );
  }

  void _replace(AuditOrder updated, AccessLogEntry entry) {
    state = TrustState(
      orders: [for (final o in state.orders) o.id == updated.id ? updated : o],
      log: [...state.log, entry],
    );
  }
}

final trustDemoStoreProvider = NotifierProvider<TrustDemoStore, TrustState>(
  TrustDemoStore.new,
);
