import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../collaborator/domain/entities/subscription.dart';
import '../../../properties/domain/entities/property.dart';
import '../entities/admin_entities.dart';
import '../repositories/admin_repository.dart';

String? _clean(String? value) {
  final trimmed = value?.trim() ?? '';
  return trimmed.isEmpty ? null : trimmed;
}

/// Use Case : annonces en attente de vérification.
class GetPendingPropertiesUseCase implements UseCase<List<Property>, NoParams> {
  const GetPendingPropertiesUseCase(this._repository);

  final AdminRepository _repository;

  @override
  Future<Either<Failure, List<Property>>> call(NoParams params) =>
      _repository.getPendingProperties();
}

/// Use Case : justificatifs d'une annonce.
class GetPropertyDocumentsUseCase
    implements UseCase<List<PropertyDocumentInfo>, int> {
  const GetPropertyDocumentsUseCase(this._repository);

  final AdminRepository _repository;

  @override
  Future<Either<Failure, List<PropertyDocumentInfo>>> call(int propertyId) =>
      _repository.getDocuments(propertyId);
}

class DownloadDocumentParams extends Equatable {
  const DownloadDocumentParams({
    required this.propertyId,
    required this.documentId,
  });

  final int propertyId;
  final int documentId;

  @override
  List<Object?> get props => [propertyId, documentId];
}

/// Use Case : télécharger le contenu d'un justificatif.
class DownloadDocumentUseCase
    implements UseCase<DocumentContent, DownloadDocumentParams> {
  const DownloadDocumentUseCase(this._repository);

  final AdminRepository _repository;

  @override
  Future<Either<Failure, DocumentContent>> call(DownloadDocumentParams params) =>
      _repository.downloadDocument(
        propertyId: params.propertyId,
        documentId: params.documentId,
      );
}

/// Use Case : publier ou rejeter une annonce.
///
/// Règles vérifiées ici AVANT tout appel réseau (le serveur les applique
/// aussi) :
/// - un rejet doit être motivé par écrit ;
/// - une annonce rejetée ne peut pas porter un titre « vérifié ».
class DecidePropertyUseCase implements UseCase<Property, VerificationDecision> {
  const DecidePropertyUseCase(this._repository);

  final AdminRepository _repository;

  @override
  Future<Either<Failure, Property>> call(VerificationDecision params) async {
    final note = _clean(params.note);
    if (!params.publish && note == null) {
      return const Left(
        ValidationFailure('Un rejet doit être motivé par écrit.'),
      );
    }
    if (!params.publish && params.legalStatus == LegalStatus.verifie) {
      return const Left(
        ValidationFailure(
          'Une annonce rejetée ne peut pas porter un titre vérifié.',
        ),
      );
    }
    return _repository.decideProperty(
      VerificationDecision(
        propertyId: params.propertyId,
        publish: params.publish,
        legalStatus: params.legalStatus,
        note: note,
      ),
    );
  }
}

/// Use Case : demandes d'abonnement dans un état donné.
class GetAdminSubscriptionsUseCase
    implements UseCase<List<AdminSubscription>, SubscriptionStatus> {
  const GetAdminSubscriptionsUseCase(this._repository);

  final AdminRepository _repository;

  @override
  Future<Either<Failure, List<AdminSubscription>>> call(
    SubscriptionStatus status,
  ) =>
      _repository.getSubscriptions(status);
}

class SubscriptionDecisionParams extends Equatable {
  const SubscriptionDecisionParams({
    required this.id,
    this.months = 1,
    this.adminNote,
  });

  final int id;

  /// Durée activée, de 1 à 24 mois.
  final int months;
  final String? adminNote;

  @override
  List<Object?> get props => [id, months, adminNote];
}

/// Use Case : activer un abonnement après réception du paiement.
class ActivateSubscriptionUseCase
    implements UseCase<AdminSubscription, SubscriptionDecisionParams> {
  const ActivateSubscriptionUseCase(this._repository);

  final AdminRepository _repository;

  @override
  Future<Either<Failure, AdminSubscription>> call(
    SubscriptionDecisionParams params,
  ) async {
    if (params.months < 1 || params.months > 24) {
      return const Left(
        ValidationFailure('La durée doit être comprise entre 1 et 24 mois.'),
      );
    }
    return _repository.activateSubscription(
      id: params.id,
      months: params.months,
      adminNote: _clean(params.adminNote),
    );
  }
}

/// Use Case : annuler une demande ou un abonnement.
class CancelSubscriptionUseCase
    implements UseCase<AdminSubscription, SubscriptionDecisionParams> {
  const CancelSubscriptionUseCase(this._repository);

  final AdminRepository _repository;

  @override
  Future<Either<Failure, AdminSubscription>> call(
    SubscriptionDecisionParams params,
  ) =>
      _repository.cancelSubscription(
        id: params.id,
        adminNote: _clean(params.adminNote),
      );
}

/// Use Case : signalements dans un état donné.
class GetReportsUseCase implements UseCase<List<PropertyReport>, ReportStatus> {
  const GetReportsUseCase(this._repository);

  final AdminRepository _repository;

  @override
  Future<Either<Failure, List<PropertyReport>>> call(ReportStatus status) =>
      _repository.getReports(status);
}

class ResolveReportParams extends Equatable {
  const ResolveReportParams({
    required this.id,
    required this.status,
    this.unpublish = false,
    this.resolutionNote,
  });

  final int id;

  /// `traite` (signalement fondé) ou `rejete` (classé sans suite).
  final ReportStatus status;

  /// Retire l'annonce du catalogue.
  final bool unpublish;
  final String? resolutionNote;

  @override
  List<Object?> get props => [id, status, unpublish, resolutionNote];
}

/// Use Case : traiter un signalement.
///
/// Retirer une annonce exige un motif : il est montré à l'annonceur.
class ResolveReportUseCase
    implements UseCase<PropertyReport, ResolveReportParams> {
  const ResolveReportUseCase(this._repository);

  final AdminRepository _repository;

  @override
  Future<Either<Failure, PropertyReport>> call(
    ResolveReportParams params,
  ) async {
    if (params.status == ReportStatus.ouvert) {
      return const Left(
        ValidationFailure('Choisissez une décision : traité ou sans suite.'),
      );
    }
    final note = _clean(params.resolutionNote);
    if (params.unpublish && note == null) {
      return const Left(
        ValidationFailure(
          'Indiquez le motif du retrait : il sera montré à l\'annonceur.',
        ),
      );
    }
    return _repository.resolveReport(
      id: params.id,
      status: params.status,
      unpublish: params.unpublish,
      resolutionNote: note,
    );
  }
}

/// Use Case : membres, avec recherche facultative par nom ou numéro.
class GetMembersUseCase implements UseCase<List<Member>, String?> {
  const GetMembersUseCase(this._repository);

  final AdminRepository _repository;

  @override
  Future<Either<Failure, List<Member>>> call(String? query) =>
      _repository.getMembers(query: _clean(query));
}

class SetMemberRoleParams extends Equatable {
  const SetMemberRoleParams({required this.id, required this.role});

  final int id;
  final MemberRole role;

  @override
  List<Object?> get props => [id, role];
}

/// Use Case : changer le rôle d'un membre.
class SetMemberRoleUseCase implements UseCase<Member, SetMemberRoleParams> {
  const SetMemberRoleUseCase(this._repository);

  final AdminRepository _repository;

  @override
  Future<Either<Failure, Member>> call(SetMemberRoleParams params) =>
      _repository.setMemberRole(id: params.id, role: params.role);
}

class SetCertificationParams extends Equatable {
  const SetCertificationParams({required this.id, required this.isCertified});

  final int id;
  final bool isCertified;

  @override
  List<Object?> get props => [id, isCertified];
}

/// Use Case : accorder ou retirer la certification d'un collaborateur.
class SetMemberCertificationUseCase
    implements UseCase<Member, SetCertificationParams> {
  const SetMemberCertificationUseCase(this._repository);

  final AdminRepository _repository;

  @override
  Future<Either<Failure, Member>> call(SetCertificationParams params) =>
      _repository.setMemberCertification(
        id: params.id,
        isCertified: params.isCertified,
      );
}
