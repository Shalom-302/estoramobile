import 'package:dio/dio.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/network/error_mapper.dart';
import '../../../../shared/mock/mock_store.dart';
import '../../domain/entities/visit.dart';
import '../models/visit_model.dart';

/// Contrat de la source de données distante des visites.
abstract interface class VisitRemoteDataSource {
  /// [received] : `false` = les visites que J'AI demandées ; `true` = celles
  /// reçues sur mes biens (collaborateur).
  Future<List<Visit>> getVisits({bool received = false});

  Future<Visit> requestVisit({
    required int propertyId,
    required VisitMode mode,
    required DateTime scheduledAt,
    String? note,
  });

  /// Confirme, clôture ou annule une visite.
  Future<Visit> updateStatus({required int visitId, required VisitStatus status});
}

/// Implémentation réelle (API FastAPI).
class VisitRemoteDataSourceImpl implements VisitRemoteDataSource {
  VisitRemoteDataSourceImpl(this._dio);

  final Dio _dio;

  @override
  Future<List<Visit>> getVisits({bool received = false}) async {
    try {
      final response = await _dio.get(
        ApiEndpoints.visits,
        queryParameters: {if (received) 'received': true},
      );
      return VisitModel.listFromJson(response.data);
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  @override
  Future<Visit> requestVisit({
    required int propertyId,
    required VisitMode mode,
    required DateTime scheduledAt,
    String? note,
  }) async {
    try {
      final response = await _dio.post(
        ApiEndpoints.visits,
        data: {
          'property_id': propertyId,
          'kind': mode.apiValue,
          // UTC explicite (`…Z`) : aucune ambiguïté de fuseau côté serveur.
          'scheduled_at': scheduledAt.toUtc().toIso8601String(),
          if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
        },
      );
      return VisitModel.fromJson(
        (response.data as Map).cast<String, dynamic>(),
      );
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  @override
  Future<Visit> updateStatus({
    required int visitId,
    required VisitStatus status,
  }) async {
    try {
      final response = await _dio.put(
        ApiEndpoints.visitStatus(visitId),
        data: {'status': status.apiValue},
      );
      return VisitModel.fromJson(
        (response.data as Map).cast<String, dynamic>(),
      );
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }
}

/// Implémentation SIMULÉE : lit et alimente le [MockStore].
class VisitRemoteDataSourceMock implements VisitRemoteDataSource {
  final MockStore _store = MockStore.instance;

  @override
  Future<List<Visit>> getVisits({bool received = false}) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final source = received ? _store.myReceivedVisits : _store.visits;
    return [...source]..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
  }

  @override
  Future<Visit> requestVisit({
    required int propertyId,
    required VisitMode mode,
    required DateTime scheduledAt,
    String? note,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    final property = _store.properties.firstWhere(
      (p) => p.id == propertyId,
      orElse: () => throw const ServerException(
        message: 'Ce bien n\'est plus disponible.',
        statusCode: 404,
      ),
    );
    final visit = Visit(
      id: _store.nextId(),
      propertyId: propertyId,
      propertyTitle: property.title,
      propertyPlace: property.place,
      mode: mode,
      scheduledAt: scheduledAt,
      status: VisitStatus.demandee,
      note: note,
    );
    _store.visits.add(visit);
    return visit;
  }

  @override
  Future<Visit> updateStatus({
    required int visitId,
    required VisitStatus status,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    for (final list in [_store.visits, _store.receivedVisits]) {
      final index = list.indexWhere((v) => v.id == visitId);
      if (index < 0) continue;
      final old = list[index];
      if (old.status.isClosed) {
        throw const ServerException(
          message: 'Cette visite est déjà clôturée.',
          statusCode: 403,
        );
      }
      final updated = Visit(
        id: old.id,
        propertyId: old.propertyId,
        propertyTitle: old.propertyTitle,
        propertyPlace: old.propertyPlace,
        mode: old.mode,
        scheduledAt: old.scheduledAt,
        status: status,
        note: old.note,
        buyerName: old.buyerName,
        buyerPhone: old.buyerPhone,
      );
      list[index] = updated;
      return updated;
    }
    throw const ServerException(message: 'Visite introuvable.', statusCode: 404);
  }
}
