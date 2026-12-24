import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failures.dart';
import '../../../properties/domain/entities/property.dart';
import '../entities/dashboard_stats.dart';
import '../entities/dossier.dart';
import '../entities/property_draft.dart';
import '../entities/subscription.dart';

/// Suivi d'un envoi de fichier : fraction envoyée, de 0 à 1.
typedef UploadProgress = void Function(double fraction);

/// Contrat du dépôt de l'espace collaborateur (couche DOMAIN).
abstract interface class CollaboratorRepository {
  /// Ouvre l'espace pro pour un acheteur. Renvoie ses nouveaux rôles.
  Future<Either<Failure, List<String>>> join({String? agencyName, String? zone});

  /// Chiffres clés : biens, visites, commissions.
  Future<Either<Failure, DashboardStats>> getDashboard();

  /// Tous les biens du collaborateur, quel que soit leur statut.
  Future<Either<Failure, List<Property>>> getMyProperties();

  /// Les dossiers clients suivis par le collaborateur.
  Future<Either<Failure, List<Dossier>>> getDossiers();

  /// Ouvre un dossier client sur l'un de ses biens.
  Future<Either<Failure, Dossier>> createDossier({
    required int propertyId,
    required String clientName,
    String? clientPhone,
    String? note,
  });

  /// Fait avancer un dossier d'une étape à l'autre.
  Future<Either<Failure, Dossier>> updateDossierStage({
    required int dossierId,
    required DossierStage stage,
  });

  /// Crée le bien : il part en vérification, sans fichier pour l'instant.
  Future<Either<Failure, Property>> createProperty(PropertyDraft draft);

  /// Envoie UN fichier (photo ou justificatif) pour un bien existant.
  Future<Either<Failure, Unit>> uploadFile({
    required int propertyId,
    required PickedFile file,
    required DocumentType propertyDocumentType,
    UploadProgress? onProgress,
  });

  /// Grille des formules (tarifs indicatifs).
  Future<Either<Failure, List<SubscriptionPlan>>> getPlans();

  /// Mes demandes d'abonnement, la plus récente en premier.
  Future<Either<Failure, List<Subscription>>> getSubscriptions();

  /// Demande un abonnement ; l'équipe EstoraCI l'active après paiement.
  Future<Either<Failure, Subscription>> requestSubscription({
    required String plan,
    String? paymentReference,
  });
}
