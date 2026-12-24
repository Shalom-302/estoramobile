import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/network/error_mapper.dart';
import '../../../properties/domain/entities/property.dart';
import '../../domain/entities/dashboard_stats.dart';
import '../../domain/entities/dossier.dart';
import '../../domain/entities/property_draft.dart';
import '../../domain/entities/subscription.dart';
import '../../domain/repositories/collaborator_repository.dart';
import '../datasources/collaborator_remote_data_source.dart';

/// Implémentation du dépôt de l'espace collaborateur.
///
/// Les refus « métier » du serveur (rôle manquant, quota d'annonces
/// atteint…) arrivent avec un message en français : il est transmis tel
/// quel à l'écran par `guardRepository`.
class CollaboratorRepositoryImpl implements CollaboratorRepository {
  CollaboratorRepositoryImpl(this._remote);

  final CollaboratorRemoteDataSource _remote;

  @override
  Future<Either<Failure, List<String>>> join({
    String? agencyName,
    String? zone,
  }) {
    return guardRepository(
      () => _remote.join(agencyName: agencyName, zone: zone),
    );
  }

  @override
  Future<Either<Failure, DashboardStats>> getDashboard() {
    return guardRepository(_remote.getDashboard);
  }

  @override
  Future<Either<Failure, List<Property>>> getMyProperties() {
    return guardRepository(_remote.getMyProperties);
  }

  @override
  Future<Either<Failure, List<Dossier>>> getDossiers() {
    return guardRepository(_remote.getDossiers);
  }

  @override
  Future<Either<Failure, Dossier>> createDossier({
    required int propertyId,
    required String clientName,
    String? clientPhone,
    String? note,
  }) {
    return guardRepository(
      () => _remote.createDossier(
        propertyId: propertyId,
        clientName: clientName,
        clientPhone: clientPhone,
        note: note,
      ),
    );
  }

  @override
  Future<Either<Failure, Dossier>> updateDossierStage({
    required int dossierId,
    required DossierStage stage,
  }) {
    return guardRepository(
      () => _remote.updateDossierStage(dossierId: dossierId, stage: stage),
    );
  }

  @override
  Future<Either<Failure, Property>> createProperty(PropertyDraft draft) {
    return guardRepository(() => _remote.createProperty(draft));
  }

  /// Aiguille le fichier vers le bon endpoint selon son type. Le `switch`
  /// sur la classe `sealed` [PickedFile] est vérifié à la compilation.
  @override
  Future<Either<Failure, Unit>> uploadFile({
    required int propertyId,
    required PickedFile file,
    required DocumentType propertyDocumentType,
    UploadProgress? onProgress,
  }) {
    return guardRepository(() async {
      switch (file) {
        case PickedPhoto():
          await _remote.uploadPhoto(
            propertyId: propertyId,
            photo: file,
            onProgress: onProgress,
          );
        case PickedDocument():
          await _remote.uploadDocument(
            propertyId: propertyId,
            document: file,
            docType: file.apiDocType(propertyDocumentType),
            onProgress: onProgress,
          );
      }
      return unit;
    });
  }

  @override
  Future<Either<Failure, List<SubscriptionPlan>>> getPlans() {
    return guardRepository(_remote.getPlans);
  }

  @override
  Future<Either<Failure, List<Subscription>>> getSubscriptions() {
    return guardRepository(_remote.getSubscriptions);
  }

  @override
  Future<Either<Failure, Subscription>> requestSubscription({
    required String plan,
    String? paymentReference,
  }) {
    return guardRepository(
      () => _remote.requestSubscription(
        plan: plan,
        paymentReference: paymentReference,
      ),
    );
  }
}
