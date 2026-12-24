import 'dart:typed_data';

import 'package:equatable/equatable.dart';

import '../../../collaborator/domain/entities/subscription.dart';
import '../../../properties/domain/entities/property.dart';

/// Un justificatif joint à une annonce (`GetDocumentDetail`).
///
/// Jamais public : seuls le propriétaire de l'annonce et l'administration
/// peuvent le lister et le télécharger.
class PropertyDocumentInfo extends Equatable {
  const PropertyDocumentInfo({
    required this.id,
    required this.docType,
    required this.fileName,
    required this.contentType,
    required this.sizeBytes,
    this.createdAt,
  });

  final int id;

  /// Type déclaré : `acd`, `titre_foncier`, `plan`, `piece_identite`…
  final String docType;
  final String fileName;
  final String contentType;
  final int sizeBytes;
  final DateTime? createdAt;

  bool get isImage => contentType.startsWith('image/');
  bool get isPdf => contentType == 'application/pdf';

  /// Libellé lisible du type de pièce.
  String get typeLabel => switch (docType) {
        'acd' => 'ACD',
        'titre_foncier' => 'Titre Foncier',
        'attestation_villageoise' => 'Attestation villageoise',
        'lettre_attribution' => 'Lettre d\'attribution',
        'plan' => 'Plan',
        'piece_identite' => 'Pièce d\'identité',
        _ => 'Autre document',
      };

  /// Taille lisible : `840 Ko`, `2,4 Mo`.
  String get sizeLabel {
    if (sizeBytes >= 1024 * 1024) {
      final mo = (sizeBytes / (1024 * 1024)).toStringAsFixed(1);
      return '${mo.replaceAll('.', ',')} Mo';
    }
    final ko = (sizeBytes / 1024).ceil();
    return '$ko Ko';
  }

  @override
  List<Object?> get props =>
      [id, docType, fileName, contentType, sizeBytes, createdAt];
}

/// Contenu d'un justificatif téléchargé (octets bruts).
class DocumentContent {
  const DocumentContent({required this.bytes, required this.contentType});

  final Uint8List bytes;
  final String contentType;
}

/// Décision de l'administration sur une annonce
/// (`PUT /backoffice/properties/{id}/verification`).
class VerificationDecision extends Equatable {
  const VerificationDecision({
    required this.propertyId,
    required this.publish,
    required this.legalStatus,
    this.note,
  });

  final int propertyId;

  /// `true` = publier, `false` = rejeter.
  final bool publish;
  final LegalStatus legalStatus;

  /// Motif écrit : obligatoire pour un rejet.
  final String? note;

  @override
  List<Object?> get props => [propertyId, publish, legalStatus, note];
}

/// Une demande d'abonnement vue par l'administration : la demande
/// elle-même et l'identité du demandeur.
class AdminSubscription extends Equatable {
  const AdminSubscription({
    required this.subscription,
    this.subscriberName,
    this.subscriberPhone,
  });

  final Subscription subscription;
  final String? subscriberName;
  final String? subscriberPhone;

  int get id => subscription.id;

  @override
  List<Object?> get props => [subscription, subscriberName, subscriberPhone];
}

/// État d'un signalement.
enum ReportStatus {
  ouvert('ouvert', 'Ouvert'),
  traite('traite', 'Traité'),
  rejete('rejete', 'Classé sans suite');

  const ReportStatus(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static ReportStatus fromApi(String? value) =>
      values.firstWhere((s) => s.apiValue == value, orElse: () => ouvert);
}

/// Un signalement d'annonce (`GetReportDetail`).
class PropertyReport extends Equatable {
  const PropertyReport({
    required this.id,
    required this.propertyId,
    required this.propertyTitle,
    required this.reason,
    required this.status,
    required this.createdAt,
    this.details,
    this.resolutionNote,
    this.reporterName,
  });

  final int id;
  final int propertyId;
  final String propertyTitle;

  /// Motif technique : `indisponible`, `informations_fausses`…
  final String reason;
  final String? details;
  final ReportStatus status;
  final String? resolutionNote;
  final String? reporterName;
  final DateTime createdAt;

  bool get isOpen => status == ReportStatus.ouvert;

  String get reasonLabel => switch (reason) {
        'indisponible' => 'Bien déjà vendu ou indisponible',
        'informations_fausses' => 'Informations fausses',
        'bien_inexistant' => 'Bien inexistant',
        'arnaque' => 'Soupçon d\'arnaque',
        _ => 'Autre raison',
      };

  @override
  List<Object?> get props => [
        id,
        propertyId,
        propertyTitle,
        reason,
        details,
        status,
        resolutionNote,
        reporterName,
        createdAt,
      ];
}

/// Rôles attribuables depuis le back-office.
enum MemberRole {
  user('user', 'Acheteur'),
  collaborateur('collaborateur', 'Collaborateur'),
  agentTerrain('agent_terrain', 'Agent terrain'),
  admin('admin', 'Administrateur');

  const MemberRole(this.apiValue, this.label);

  final String apiValue;
  final String label;
}

/// Un membre vu par l'administration (`GetMemberDetail`).
class Member extends Equatable {
  const Member({
    required this.id,
    required this.name,
    required this.roles,
    this.phone,
    this.isCertified = false,
    this.isActive = true,
    this.joinedAt,
  });

  final int id;
  final String name;
  final String? phone;
  final List<String> roles;
  final bool isCertified;
  final bool isActive;
  final DateTime? joinedAt;

  bool get isAdmin => roles.contains('admin');

  /// Seuls les collaborateurs et agents terrain peuvent être certifiés.
  bool get canBeCertified =>
      isAdmin ||
      roles.contains('collaborateur') ||
      roles.contains('agent_terrain');

  /// Rôle principal : le plus élevé parmi ceux du membre.
  MemberRole get role {
    if (isAdmin) return MemberRole.admin;
    if (roles.contains('agent_terrain')) return MemberRole.agentTerrain;
    if (roles.contains('collaborateur')) return MemberRole.collaborateur;
    return MemberRole.user;
  }

  @override
  List<Object?> get props =>
      [id, name, phone, roles, isCertified, isActive, joinedAt];
}
