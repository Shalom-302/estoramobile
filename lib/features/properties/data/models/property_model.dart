import '../../../../core/config/app_environment.dart';
import '../../../../core/utils/api_date.dart';
import '../../domain/entities/property.dart';

/// Modèle de la couche DATA : sait se construire depuis le JSON de l'API
/// (schéma `GetPropertyDetail` du backend).
///
/// Il étend l'entité [Property] : le reste de l'app manipule donc une
/// entité pure, sans savoir qu'elle vient d'un JSON.
class PropertyModel extends Property {
  const PropertyModel({
    required super.id,
    required super.title,
    required super.description,
    required super.kind,
    required super.price,
    required super.areaM2,
    required super.commune,
    required super.quartier,
    required super.documentType,
    required super.legalStatus,
    required super.status,
    required super.createdAt,
    required super.collaborator,
    super.bedrooms,
    super.bathrooms,
    super.verifiedAt,
    super.verificationNote,
    super.photos,
    super.features,
    super.isFavorite,
    super.documentsCount,
    super.latitude,
    super.longitude,
  });

  factory PropertyModel.fromJson(Map<String, dynamic> json) {
    final collab =
        (json['collaborator'] as Map?)?.cast<String, dynamic>() ?? const {};
    final whatsapp = (collab['whatsapp'] ?? '')
        .toString()
        .replaceAll(RegExp(r'[^0-9]'), '');

    return PropertyModel(
      id: _int(json['id']),
      title: (json['title'] as String?) ?? '',
      description: (json['description'] as String?) ?? '',
      kind: PropertyKind.fromApi(json['kind'] as String?),
      price: _int(json['price']),
      // L'API parle de `surface_m2`.
      areaM2: _int(json['surface_m2']),
      commune: (json['commune'] as String?) ?? '',
      quartier: (json['quartier'] as String?) ?? '',
      bedrooms: json['bedrooms'] == null ? null : _int(json['bedrooms']),
      bathrooms: json['bathrooms'] == null ? null : _int(json['bathrooms']),
      documentType: DocumentType.fromApi(json['document_type'] as String?),
      legalStatus: LegalStatus.fromApi(json['legal_status'] as String?),
      status: PropertyStatus.fromApi(json['status'] as String?),
      verifiedAt: parseApiDate(json['verified_at']),
      verificationNote: json['verification_note'] as String?,
      // Les photos arrivent en chemins (`/api/v1/media/…`) : on les
      // transforme ici en URL complètes, préfixées par l'ORIGINE de l'API.
      photos: _strings(json['photos']).map(AppEnvironment.mediaUrl).toList(),
      features: _strings(json['features']),
      isFavorite: (json['is_favorite'] as bool?) ?? false,
      documentsCount: _int(json['documents_count']),
      createdAt: parseApiDate(json['created_time']) ?? DateTime.now(),
      latitude: _double(json['latitude']),
      longitude: _double(json['longitude']),
      collaborator: PropertyCollaborator(
        id: _int(collab['id']),
        fullName: _text(collab['name']) ?? 'Collaborateur EstoraCI',
        agencyName: _text(collab['agency_name']),
        zone: _text(collab['zone']),
        isCertified: (collab['is_certified'] as bool?) ?? false,
        salesCount: _int(collab['sales_count']),
        phone: whatsapp.isEmpty ? null : whatsapp,
      ),
    );
  }

  /// Convertit la liste JSON d'un endpoint (`GET /properties`,
  /// `GET /collaborator/properties`). Tolère une réponse paginée
  /// (`{"items": [...]}`) au cas où le serveur l'adopterait.
  static List<Property> listFromJson(dynamic data) {
    final list = data is Map ? data['items'] : data;
    if (list is! List) return const [];
    return [
      for (final item in list)
        if (item is Map) PropertyModel.fromJson(item.cast<String, dynamic>()),
    ];
  }

  // Le backend peut renvoyer un entier ou un décimal : on normalise.
  static int _int(dynamic value) =>
      value is num ? value.round() : int.tryParse('$value') ?? 0;

  static double? _double(dynamic value) =>
      value is num ? value.toDouble() : double.tryParse('${value ?? ''}');

  /// Texte non vide, sinon `null`.
  static String? _text(dynamic value) {
    if (value is! String) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  static List<String> _strings(dynamic value) => value is List
      ? value.map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
      : const [];
}
