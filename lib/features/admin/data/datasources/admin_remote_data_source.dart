import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/network/api_envelope.dart';
import '../../../../core/network/error_mapper.dart';
import '../../../collaborator/domain/entities/subscription.dart';
import '../../../properties/data/models/property_model.dart';
import '../../../properties/domain/entities/property.dart';
import '../../domain/entities/admin_entities.dart';
import '../models/admin_models.dart';

/// Contrat de la source de données distante du back-office.
abstract interface class AdminRemoteDataSource {
  Future<List<Property>> getPendingProperties();

  Future<List<PropertyDocumentInfo>> getDocuments(int propertyId);

  Future<DocumentContent> downloadDocument({
    required int propertyId,
    required int documentId,
  });

  Future<Property> decideProperty(VerificationDecision decision);

  Future<List<AdminSubscription>> getSubscriptions(SubscriptionStatus status);

  Future<AdminSubscription> activateSubscription({
    required int id,
    required int months,
    String? adminNote,
  });

  Future<AdminSubscription> cancelSubscription({
    required int id,
    String? adminNote,
  });

  Future<List<PropertyReport>> getReports(ReportStatus status);

  Future<PropertyReport> resolveReport({
    required int id,
    required ReportStatus status,
    required bool unpublish,
    String? resolutionNote,
  });

  Future<List<Member>> getMembers({String? query});

  Future<Member> setMemberRole({required int id, required MemberRole role});

  Future<Member> setMemberCertification({
    required int id,
    required bool isCertified,
  });
}

/// Corps de la décision de vérification (fonction pure, testée).
Map<String, dynamic> verificationBody(VerificationDecision decision) => {
      'status': decision.publish
          ? PropertyStatus.publie.apiValue
          : PropertyStatus.rejete.apiValue,
      'legal_status': decision.legalStatus.apiValue,
      if (decision.note != null) 'note': decision.note,
    };

/// Implémentation réelle (API FastAPI, routes `/backoffice`).
///
/// L'enveloppe `{"code", "msg", "data"}` est déjà retirée par
/// l'intercepteur : `response.data` est directement la liste ou l'objet.
class AdminRemoteDataSourceImpl implements AdminRemoteDataSource {
  AdminRemoteDataSourceImpl(this._dio);

  final Dio _dio;

  Map<String, dynamic> _map(dynamic data) =>
      data is Map ? data.cast<String, dynamic>() : const {};

  @override
  Future<List<Property>> getPendingProperties() async {
    try {
      final response = await _dio.get(ApiEndpoints.adminPendingProperties);
      return PropertyModel.listFromJson(response.data);
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  @override
  Future<List<PropertyDocumentInfo>> getDocuments(int propertyId) async {
    try {
      final response =
          await _dio.get(ApiEndpoints.propertyDocuments(propertyId));
      return PropertyDocumentInfoModel.listFromJson(response.data);
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  @override
  Future<DocumentContent> downloadDocument({
    required int propertyId,
    required int documentId,
  }) async {
    try {
      // Octets bruts : cette route ne renvoie PAS d'enveloppe JSON.
      final response = await _dio.get<List<int>>(
        ApiEndpoints.propertyDocumentDownload(propertyId, documentId),
        options: Options(responseType: ResponseType.bytes),
      );
      final bytes = response.data;
      if (bytes == null || bytes.isEmpty) {
        throw const ServerException(message: 'Le document est vide.');
      }
      final type = response.headers.value(Headers.contentTypeHeader) ??
          'application/octet-stream';
      return DocumentContent(
        bytes: Uint8List.fromList(bytes),
        contentType: type.split(';').first.trim(),
      );
    } on DioException catch (e) {
      throw mapDioError(_withDecodedError(e));
    }
  }

  /// En mode « octets », le corps d'une erreur arrive lui aussi en octets :
  /// on le redécode en JSON pour retrouver le message du serveur.
  DioException _withDecodedError(DioException e) {
    final response = e.response;
    final data = response?.data;
    if (response == null || data is! List<int>) return e;
    try {
      final decoded = jsonDecode(utf8.decode(data));
      if (isEnvelope(decoded)) response.data = decoded;
    } catch (_) {
      // Corps illisible : le message générique s'appliquera.
    }
    return e;
  }

  @override
  Future<Property> decideProperty(VerificationDecision decision) async {
    try {
      final response = await _dio.put(
        ApiEndpoints.adminVerification(decision.propertyId),
        data: verificationBody(decision),
      );
      return PropertyModel.fromJson(_map(response.data));
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  @override
  Future<List<AdminSubscription>> getSubscriptions(
    SubscriptionStatus status,
  ) async {
    try {
      final response = await _dio.get(
        ApiEndpoints.adminSubscriptions,
        queryParameters: {'status': status.apiValue},
      );
      return AdminSubscriptionModel.listFromJson(response.data);
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  @override
  Future<AdminSubscription> activateSubscription({
    required int id,
    required int months,
    String? adminNote,
  }) async {
    try {
      final response = await _dio.put(
        ApiEndpoints.adminSubscriptionActivate(id),
        data: {
          'months': months,
          if (adminNote != null) 'admin_note': adminNote,
        },
      );
      return AdminSubscriptionModel.fromJson(_map(response.data));
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  @override
  Future<AdminSubscription> cancelSubscription({
    required int id,
    String? adminNote,
  }) async {
    try {
      final response = await _dio.put(
        ApiEndpoints.adminSubscriptionCancel(id),
        data: {if (adminNote != null) 'admin_note': adminNote},
      );
      return AdminSubscriptionModel.fromJson(_map(response.data));
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  @override
  Future<List<PropertyReport>> getReports(ReportStatus status) async {
    try {
      final response = await _dio.get(
        ApiEndpoints.adminReports,
        queryParameters: {'status': status.apiValue},
      );
      return PropertyReportModel.listFromJson(response.data);
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  @override
  Future<PropertyReport> resolveReport({
    required int id,
    required ReportStatus status,
    required bool unpublish,
    String? resolutionNote,
  }) async {
    try {
      final response = await _dio.put(
        ApiEndpoints.adminReport(id),
        data: {
          'status': status.apiValue,
          'unpublish': unpublish,
          if (resolutionNote != null) 'resolution_note': resolutionNote,
        },
      );
      return PropertyReportModel.fromJson(_map(response.data));
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  @override
  Future<List<Member>> getMembers({String? query}) async {
    try {
      final response = await _dio.get(
        ApiEndpoints.adminMembers,
        queryParameters: {if (query != null) 'q': query},
      );
      return MemberModel.listFromJson(response.data);
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  @override
  Future<Member> setMemberRole({
    required int id,
    required MemberRole role,
  }) async {
    try {
      final response = await _dio.put(
        ApiEndpoints.adminMemberRole(id),
        data: {'role': role.apiValue},
      );
      return MemberModel.fromJson(_map(response.data));
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  @override
  Future<Member> setMemberCertification({
    required int id,
    required bool isCertified,
  }) async {
    try {
      final response = await _dio.put(
        ApiEndpoints.adminMemberCertification(id),
        data: {'is_certified': isCertified},
      );
      return MemberModel.fromJson(_map(response.data));
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }
}
