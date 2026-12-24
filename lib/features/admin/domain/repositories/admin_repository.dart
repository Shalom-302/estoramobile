import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failures.dart';
import '../../../collaborator/domain/entities/subscription.dart';
import '../../../properties/domain/entities/property.dart';
import '../entities/admin_entities.dart';

/// Contrat du back-office (couche DOMAIN). Toutes ces actions sont
/// réservées au rôle `admin` : le serveur refuse les autres comptes.
abstract interface class AdminRepository {
  Future<Either<Failure, List<Property>>> getPendingProperties();

  Future<Either<Failure, List<PropertyDocumentInfo>>> getDocuments(
    int propertyId,
  );

  Future<Either<Failure, DocumentContent>> downloadDocument({
    required int propertyId,
    required int documentId,
  });

  Future<Either<Failure, Property>> decideProperty(VerificationDecision decision);

  Future<Either<Failure, List<AdminSubscription>>> getSubscriptions(
    SubscriptionStatus status,
  );

  Future<Either<Failure, AdminSubscription>> activateSubscription({
    required int id,
    required int months,
    String? adminNote,
  });

  Future<Either<Failure, AdminSubscription>> cancelSubscription({
    required int id,
    String? adminNote,
  });

  Future<Either<Failure, List<PropertyReport>>> getReports(ReportStatus status);

  Future<Either<Failure, PropertyReport>> resolveReport({
    required int id,
    required ReportStatus status,
    required bool unpublish,
    String? resolutionNote,
  });

  Future<Either<Failure, List<Member>>> getMembers({String? query});

  Future<Either<Failure, Member>> setMemberRole({
    required int id,
    required MemberRole role,
  });

  Future<Either<Failure, Member>> setMemberCertification({
    required int id,
    required bool isCertified,
  });
}
