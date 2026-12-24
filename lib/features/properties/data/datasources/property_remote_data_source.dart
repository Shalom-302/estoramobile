import 'package:dio/dio.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/error_mapper.dart';
import '../../domain/entities/property.dart';
import '../../domain/entities/property_filter.dart';
import '../models/property_model.dart';

/// Contrat de la source de données distante des biens.
abstract interface class PropertyRemoteDataSource {
  Future<List<Property>> getProperties(PropertyFilter filter);

  Future<Property> getProperty(int id);

  /// Renvoie le nouvel état « favori » du bien.
  Future<bool> toggleFavorite(int id);

  /// Signale une annonce à l'équipe EstoraCI (`reason` = valeur de l'API).
  Future<void> reportProperty(int id, String reason, String? details);
}

/// Implémentation réelle : appelle l'API FastAPI via Dio.
///
/// L'enveloppe `{"code", "msg", "data"}` est déjà retirée par
/// l'intercepteur : `response.data` est directement la liste ou l'objet.
class PropertyRemoteDataSourceImpl implements PropertyRemoteDataSource {
  PropertyRemoteDataSourceImpl(this._dio);

  final Dio _dio;

  @override
  Future<List<Property>> getProperties(PropertyFilter filter) async {
    try {
      final response = await _dio.get(
        ApiEndpoints.properties,
        queryParameters: filter.toQueryParameters(),
      );
      return PropertyModel.listFromJson(response.data);
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  @override
  Future<Property> getProperty(int id) async {
    try {
      final response = await _dio.get(ApiEndpoints.property(id));
      return PropertyModel.fromJson(
        (response.data as Map).cast<String, dynamic>(),
      );
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  @override
  Future<bool> toggleFavorite(int id) async {
    try {
      final response = await _dio.post(ApiEndpoints.propertyFavorite(id));
      final data = response.data;
      return data is Map && data['is_favorite'] == true;
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }

  @override
  Future<void> reportProperty(int id, String reason, String? details) async {
    try {
      await _dio.post(
        ApiEndpoints.propertyReport(id),
        data: {
          'reason': reason,
          if (details != null && details.trim().isNotEmpty)
            'details': details.trim(),
        },
      );
    } on DioException catch (e) {
      throw mapDioError(e);
    }
  }
}
