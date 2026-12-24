import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/network/error_mapper.dart';
import '../../../collaborator/domain/entities/subscription.dart';
import '../../../properties/domain/entities/property.dart';
import '../../domain/entities/admin_entities.dart';
import '../../domain/repositories/admin_repository.dart';
import '../datasources/admin_remote_data_source.dart';

/// Implémentation du dépôt du back-office.
///
/// Les refus du serveur (rôle insuffisant, rejet sans motif, retrait de son
/// propre accès…) arrivent avec un message en français, transmis tel quel
/// à l'écran par `guardRepository`.
class AdminRepositoryImpl implements AdminRepository {
  AdminRepositoryImpl(this._remote);

  final AdminRemoteDataSource _remote;

  @override
  Future<Either<Failure, List<Property>>> getPendingProperties() =>
      guardRepository(_remote.getPendingProperties);

  @override
  Future<Either<Failure, List<PropertyDocumentInfo>>> getDocuments(
    int propertyId,
  ) =>
      guardRepository(() => _remote.getDocuments(propertyId));

  @override
  Future<Either<Failure, DocumentContent>> downloadDocument({
    required int propertyId,
    required int documentId,
  }) =>
      guardRepository(
        () => _remote.downloadDocument(
          propertyId: propertyId,
          documentId: documentId,
        ),
      );

  @override
  Future<Either<Failure, Property>> decideProperty(
    VerificationDecision decision,
  ) =>
      guardRepository(() => _remote.decideProperty(decision));

  @override
  Future<Either<Failure, List<AdminSubscription>>> getSubscriptions(
    SubscriptionStatus status,
  ) =>
      guardRepository(() => _remote.getSubscriptions(status));

  @override
  Future<Either<Failure, AdminSubscription>> activateSubscription({
    required int id,
    required int months,
    String? adminNote,
  }) =>
      guardRepository(
        () => _remote.activateSubscription(
          id: id,
          months: months,
          adminNote: adminNote,
        ),
      );

  @override
  Future<Either<Failure, AdminSubscription>> cancelSubscription({
    required int id,
    String? adminNote,
  }) =>
      guardRepository(
        () => _remote.cancelSubscription(id: id, adminNote: adminNote),
      );

  @override
  Future<Either<Failure, List<PropertyReport>>> getReports(
    ReportStatus status,
  ) =>
      guardRepository(() => _remote.getReports(status));

  @override
  Future<Either<Failure, PropertyReport>> resolveReport({
    required int id,
    required ReportStatus status,
    required bool unpublish,
    String? resolutionNote,
  }) =>
      guardRepository(
        () => _remote.resolveReport(
          id: id,
          status: status,
          unpublish: unpublish,
          resolutionNote: resolutionNote,
        ),
      );

  @override
  Future<Either<Failure, List<Member>>> getMembers({String? query}) =>
      guardRepository(() => _remote.getMembers(query: query));

  @override
  Future<Either<Failure, Member>> setMemberRole({
    required int id,
    required MemberRole role,
  }) =>
      guardRepository(() => _remote.setMemberRole(id: id, role: role));

  @override
  Future<Either<Failure, Member>> setMemberCertification({
    required int id,
    required bool isCertified,
  }) =>
      guardRepository(
        () => _remote.setMemberCertification(id: id, isCertified: isCertified),
      );
}
