import 'package:dio/dio.dart';

import '../../../../core/config/app_environment.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/network/error_mapper.dart';
import '../../../auth/data/models/user_model.dart';
import '../../../properties/data/models/property_model.dart';
import '../../../properties/domain/entities/property.dart';
import '../../domain/entities/dashboard_stats.dart';
import '../../domain/entities/dossier.dart';
import '../../domain/entities/property_draft.dart';
import '../../domain/entities/subscription.dart';
import '../../domain/repositories/collaborator_repository.dart';
import '../models/collaborator_models.dart';

/// Contrat de la source de données distante de l'espace collaborateur.
abstract interface class CollaboratorRemoteDataSource {
  /// Ouvre l'espace pro. Renvoie les rôles de l'utilisateur après l'appel.
  Future<List<String>> join({String? agencyName, String? zone});

  Future<DashboardStats> getDashboard();

  Future<List<Property>> getMyProperties();

  Future<List<Dossier>> getDossiers();

  Future<Dossier> createDossier({
    required int propertyId,
    required String clientName,
    String? clientPhone,
    String? note,
  });

  Future<Dossier> updateDossierStage({
    required int dossierId,
    required DossierStage stage,
  });

  /// Crée le bien (statut `en_verification`).
  Future<Property> createProperty(PropertyDraft draft);

  /// Envoie une photo du bien (champ multipart `file`).
  Future<void> uploadPhoto({
    required int propertyId,
    required PickedPhoto photo,
    UploadProgress? onProgress,
  });

  /// Envoie un justificatif (champs multipart `file` + `doc_type`).
  Future<void> uploadDocument({
    required int propertyId,
    required PickedDocument document,
    required String docType,
    UploadProgress? onProgress,
  });

  Future<List<SubscriptionPlan>> getPlans();

  Future<List<Subscription>> getSubscriptions();

  Future<Subscription> requestSubscription({
    required String plan,
    String? paymentReference,
  });
}

/// Implémentation réelle (API FastAPI).
///
/// L'enveloppe `{"code", "msg", "data"}` est déjà retirée par
/// l'intercepteur : `response.data` est directement la liste ou l'objet.
class CollaboratorRemoteDataSourceImpl implements CollaboratorRemoteDataSource {
  CollaboratorRemoteDataSourceImpl(this._dio);

  final Dio _dio;

  Map<String, dynamic> _map(dynamic data) =>
      data is Map ? data.cast<String, dynamic>() : const {};

  @override
  Future<List<String>> join({String? agencyName, String? zone}) async {
    try {
      final response = await _dio.post(
        ApiEndpoints.collaboratorJoin,
        data: {
          if (agencyName != null) 'agency_name': agencyName,
          if (zone != null) 'zone': zone,
        },
      );
      return UserModel.parseRoles(_map(response.data)['roles']);
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  @override
  Future<DashboardStats> getDashboard() async {
    try {
      final response = await _dio.get(ApiEndpoints.collaboratorDashboard);
      return DashboardStatsModel.fromJson(_map(response.data));
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  @override
  Future<List<Property>> getMyProperties() async {
    try {
      final response = await _dio.get(ApiEndpoints.collaboratorProperties);
      return PropertyModel.listFromJson(response.data);
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  @override
  Future<List<Dossier>> getDossiers() async {
    try {
      final response = await _dio.get(ApiEndpoints.collaboratorDossiers);
      return DossierModel.listFromJson(response.data);
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  @override
  Future<Dossier> createDossier({
    required int propertyId,
    required String clientName,
    String? clientPhone,
    String? note,
  }) async {
    try {
      final response = await _dio.post(
        ApiEndpoints.collaboratorDossiers,
        data: {
          'property_id': propertyId,
          'client_name': clientName,
          if (clientPhone != null) 'client_phone': clientPhone,
          if (note != null) 'note': note,
        },
      );
      return DossierModel.fromJson(_map(response.data));
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  @override
  Future<Dossier> updateDossierStage({
    required int dossierId,
    required DossierStage stage,
  }) async {
    try {
      final response = await _dio.put(
        ApiEndpoints.collaboratorDossierStage(dossierId),
        data: {'stage': stage.apiValue},
      );
      return DossierModel.fromJson(_map(response.data));
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  @override
  Future<Property> createProperty(PropertyDraft draft) async {
    try {
      final response = await _dio.post(
        ApiEndpoints.properties,
        // Corps JSON conforme à `CreatePropertyParam`.
        data: {
          'title': draft.title,
          'kind': draft.kind.apiValue,
          'price': draft.price,
          'surface_m2': draft.areaM2,
          'commune': draft.commune,
          if (draft.quartier.isNotEmpty) 'quartier': draft.quartier,
          if (draft.description.isNotEmpty) 'description': draft.description,
          if (draft.bedrooms != null) 'bedrooms': draft.bedrooms,
          if (draft.bathrooms != null) 'bathrooms': draft.bathrooms,
          'features': draft.features,
          'document_type': draft.documentType.apiValue,
        },
      );
      return PropertyModel.fromJson(_map(response.data));
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  @override
  Future<void> uploadPhoto({
    required int propertyId,
    required PickedPhoto photo,
    UploadProgress? onProgress,
  }) {
    return _upload(
      ApiEndpoints.propertyPhotos(propertyId),
      file: photo,
      onProgress: onProgress,
    );
  }

  @override
  Future<void> uploadDocument({
    required int propertyId,
    required PickedDocument document,
    required String docType,
    UploadProgress? onProgress,
  }) {
    return _upload(
      ApiEndpoints.propertyDocuments(propertyId),
      file: document,
      fields: {'doc_type': docType},
      onProgress: onProgress,
    );
  }

  /// Envoi `multipart/form-data` : le format attendu par FastAPI
  /// (`UploadFile`). Le délai est allongé pour les réseaux mobiles lents.
  Future<void> _upload(
    String endpoint, {
    required PickedFile file,
    Map<String, String> fields = const {},
    UploadProgress? onProgress,
  }) async {
    final path = file.path;
    if (path == null) {
      throw const ServerException(
        message: 'Ce fichier est illisible. Choisissez-le à nouveau.',
      );
    }
    try {
      final MultipartFile part;
      try {
        part = await MultipartFile.fromFile(path, filename: file.fileName);
      } catch (_) {
        // Fichier déplacé, supprimé ou accès retiré depuis la sélection.
        throw const ServerException(
          message: 'Fichier introuvable sur l\'appareil. '
              'Choisissez-le à nouveau.',
        );
      }
      await _dio.post(
        endpoint,
        data: FormData.fromMap({...fields, 'file': part}),
        options: Options(
          sendTimeout: AppEnvironment.uploadTimeout,
          receiveTimeout: AppEnvironment.uploadTimeout,
        ),
        onSendProgress: (sent, total) {
          if (onProgress != null && total > 0) {
            onProgress((sent / total).clamp(0.0, 1.0));
          }
        },
      );
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  @override
  Future<List<SubscriptionPlan>> getPlans() async {
    try {
      final response = await _dio.get(ApiEndpoints.collaboratorPlans);
      return SubscriptionPlanModel.listFromJson(response.data);
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  @override
  Future<List<Subscription>> getSubscriptions() async {
    try {
      final response = await _dio.get(ApiEndpoints.collaboratorSubscriptions);
      return SubscriptionModel.listFromJson(response.data);
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  @override
  Future<Subscription> requestSubscription({
    required String plan,
    String? paymentReference,
  }) async {
    try {
      final response = await _dio.post(
        ApiEndpoints.collaboratorSubscriptions,
        data: {
          'plan': plan,
          if (paymentReference != null) 'payment_reference': paymentReference,
        },
      );
      return SubscriptionModel.fromJson(_map(response.data));
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }
}
