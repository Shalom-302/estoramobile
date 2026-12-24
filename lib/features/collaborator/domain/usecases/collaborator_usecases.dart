import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../properties/domain/entities/property.dart';
import '../entities/dashboard_stats.dart';
import '../entities/dossier.dart';
import '../entities/property_draft.dart';
import '../entities/subscription.dart';
import '../repositories/collaborator_repository.dart';

/// Use Case : ouvrir son espace pro (un acheteur devient collaborateur).
class JoinCollaboratorUseCase implements UseCase<List<String>, JoinParams> {
  const JoinCollaboratorUseCase(this._repository);

  final CollaboratorRepository _repository;

  @override
  Future<Either<Failure, List<String>>> call(JoinParams params) {
    String? clean(String? v) => (v == null || v.trim().isEmpty) ? null : v.trim();
    return _repository.join(
      agencyName: clean(params.agencyName),
      zone: clean(params.zone),
    );
  }
}

class JoinParams extends Equatable {
  const JoinParams({this.agencyName, this.zone});

  final String? agencyName;
  final String? zone;

  @override
  List<Object?> get props => [agencyName, zone];
}

/// Use Case : charger les chiffres du tableau de bord.
class GetDashboardUseCase implements UseCase<DashboardStats, NoParams> {
  const GetDashboardUseCase(this._repository);

  final CollaboratorRepository _repository;

  @override
  Future<Either<Failure, DashboardStats>> call(NoParams params) {
    return _repository.getDashboard();
  }
}

/// Use Case : lister les biens du collaborateur.
class GetMyPropertiesUseCase implements UseCase<List<Property>, NoParams> {
  const GetMyPropertiesUseCase(this._repository);

  final CollaboratorRepository _repository;

  @override
  Future<Either<Failure, List<Property>>> call(NoParams params) {
    return _repository.getMyProperties();
  }
}

/// Use Case : lister les dossiers clients.
class GetDossiersUseCase implements UseCase<List<Dossier>, NoParams> {
  const GetDossiersUseCase(this._repository);

  final CollaboratorRepository _repository;

  @override
  Future<Either<Failure, List<Dossier>>> call(NoParams params) {
    return _repository.getDossiers();
  }
}

/// Use Case : ouvrir un dossier client.
class CreateDossierUseCase implements UseCase<Dossier, CreateDossierParams> {
  const CreateDossierUseCase(this._repository);

  final CollaboratorRepository _repository;

  @override
  Future<Either<Failure, Dossier>> call(CreateDossierParams params) async {
    final name = params.clientName.trim();
    if (name.length < 2) {
      return const Left(ValidationFailure('Indiquez le nom du client.'));
    }
    final phone = params.clientPhone?.trim() ?? '';
    final note = params.note?.trim() ?? '';
    return _repository.createDossier(
      propertyId: params.propertyId,
      clientName: name,
      clientPhone: phone.isEmpty ? null : phone,
      note: note.isEmpty ? null : note,
    );
  }
}

class CreateDossierParams extends Equatable {
  const CreateDossierParams({
    required this.propertyId,
    required this.clientName,
    this.clientPhone,
    this.note,
  });

  final int propertyId;
  final String clientName;
  final String? clientPhone;
  final String? note;

  @override
  List<Object?> get props => [propertyId, clientName, clientPhone, note];
}

/// Use Case : faire avancer un dossier.
class UpdateDossierStageUseCase
    implements UseCase<Dossier, UpdateDossierStageParams> {
  const UpdateDossierStageUseCase(this._repository);

  final CollaboratorRepository _repository;

  @override
  Future<Either<Failure, Dossier>> call(UpdateDossierStageParams params) {
    return _repository.updateDossierStage(
      dossierId: params.dossierId,
      stage: params.stage,
    );
  }
}

class UpdateDossierStageParams extends Equatable {
  const UpdateDossierStageParams({required this.dossierId, required this.stage});

  final int dossierId;
  final DossierStage stage;

  @override
  List<Object?> get props => [dossierId, stage];
}

/// Use Case : créer un bien (il part en vérification).
///
/// Les règles de validation « métier » vivent ici, pas dans l'écran : un
/// bien sans titre, sans prix ou sans superficie n'est pas soumis.
class CreatePropertyUseCase implements UseCase<Property, PropertyDraft> {
  const CreatePropertyUseCase(this._repository);

  /// Longueur minimale du titre imposée par le serveur.
  static const int minTitleLength = 5;

  final CollaboratorRepository _repository;

  @override
  Future<Either<Failure, Property>> call(PropertyDraft params) async {
    if (params.title.trim().length < minTitleLength) {
      return const Left(
        ValidationFailure(
          'Donnez un titre à l\'annonce ($minTitleLength caractères minimum).',
        ),
      );
    }
    if (params.price <= 0 || params.areaM2 <= 0) {
      return const Left(
        ValidationFailure('Indiquez un prix et une superficie valides.'),
      );
    }
    return _repository.createProperty(params);
  }
}

/// Use Case : envoyer un fichier (photo ou justificatif) d'un bien.
class UploadPropertyFileUseCase implements UseCase<Unit, UploadFileParams> {
  const UploadPropertyFileUseCase(this._repository);

  final CollaboratorRepository _repository;

  @override
  Future<Either<Failure, Unit>> call(UploadFileParams params) async {
    final file = params.file;
    if (file.path == null) {
      return const Left(
        ValidationFailure('Ce fichier est illisible. Choisissez-le à nouveau.'),
      );
    }
    if (file.isTooLarge) {
      return const Left(
        ValidationFailure('Fichier trop volumineux (10 Mo maximum).'),
      );
    }
    return _repository.uploadFile(
      propertyId: params.propertyId,
      file: file,
      propertyDocumentType: params.propertyDocumentType,
      onProgress: params.onProgress,
    );
  }
}

class UploadFileParams {
  const UploadFileParams({
    required this.propertyId,
    required this.file,
    required this.propertyDocumentType,
    this.onProgress,
  });

  final int propertyId;
  final PickedFile file;
  final DocumentType propertyDocumentType;
  final UploadProgress? onProgress;
}

/// Use Case : lire la grille des formules d'abonnement.
class GetPlansUseCase implements UseCase<List<SubscriptionPlan>, NoParams> {
  const GetPlansUseCase(this._repository);

  final CollaboratorRepository _repository;

  @override
  Future<Either<Failure, List<SubscriptionPlan>>> call(NoParams params) {
    return _repository.getPlans();
  }
}

/// Use Case : lister mes demandes d'abonnement.
class GetSubscriptionsUseCase implements UseCase<List<Subscription>, NoParams> {
  const GetSubscriptionsUseCase(this._repository);

  final CollaboratorRepository _repository;

  @override
  Future<Either<Failure, List<Subscription>>> call(NoParams params) {
    return _repository.getSubscriptions();
  }
}

/// Use Case : demander un abonnement.
class RequestSubscriptionUseCase
    implements UseCase<Subscription, RequestSubscriptionParams> {
  const RequestSubscriptionUseCase(this._repository);

  final CollaboratorRepository _repository;

  @override
  Future<Either<Failure, Subscription>> call(RequestSubscriptionParams params) {
    final reference = params.paymentReference?.trim() ?? '';
    return _repository.requestSubscription(
      plan: params.plan,
      paymentReference: reference.isEmpty ? null : reference,
    );
  }
}

class RequestSubscriptionParams extends Equatable {
  const RequestSubscriptionParams({required this.plan, this.paymentReference});

  final String plan;
  final String? paymentReference;

  @override
  List<Object?> get props => [plan, paymentReference];
}
