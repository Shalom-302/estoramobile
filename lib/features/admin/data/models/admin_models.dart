import '../../../../core/utils/api_date.dart';
import '../../../collaborator/data/models/collaborator_models.dart';
import '../../domain/entities/admin_entities.dart';

int _int(dynamic value) =>
    value is num ? value.round() : int.tryParse('$value') ?? 0;

String? _text(dynamic value) {
  if (value is! String) return null;
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}

/// Convertit une liste JSON en liste d'objets, en ignorant les éléments
/// malformés. Tolère une réponse paginée (`{"items": [...]}`).
List<T> _list<T>(dynamic data, T Function(Map<String, dynamic>) fromJson) {
  final list = data is Map ? data['items'] : data;
  if (list is! List) return const [];
  return [
    for (final item in list)
      if (item is Map) fromJson(item.cast<String, dynamic>()),
  ];
}

/// Modèle DATA d'un justificatif (`GetDocumentDetail`).
class PropertyDocumentInfoModel extends PropertyDocumentInfo {
  const PropertyDocumentInfoModel({
    required super.id,
    required super.docType,
    required super.fileName,
    required super.contentType,
    required super.sizeBytes,
    super.createdAt,
  });

  factory PropertyDocumentInfoModel.fromJson(Map<String, dynamic> json) {
    return PropertyDocumentInfoModel(
      id: _int(json['id']),
      docType: _text(json['doc_type']) ?? 'autre',
      fileName: _text(json['file_name']) ?? 'document',
      contentType: _text(json['content_type']) ?? 'application/octet-stream',
      sizeBytes: _int(json['size_bytes']),
      createdAt: parseApiDate(json['created_time']),
    );
  }

  static List<PropertyDocumentInfo> listFromJson(dynamic data) =>
      _list<PropertyDocumentInfo>(data, PropertyDocumentInfoModel.fromJson);
}

/// Modèle DATA d'une demande d'abonnement vue par l'administration
/// (`GetSubscriptionDetail`, avec `subscriber_name` et `subscriber_phone`).
class AdminSubscriptionModel extends AdminSubscription {
  const AdminSubscriptionModel({
    required super.subscription,
    super.subscriberName,
    super.subscriberPhone,
  });

  factory AdminSubscriptionModel.fromJson(Map<String, dynamic> json) {
    return AdminSubscriptionModel(
      subscription: SubscriptionModel.fromJson(json),
      subscriberName: _text(json['subscriber_name']),
      subscriberPhone: _text(json['subscriber_phone']),
    );
  }

  static List<AdminSubscription> listFromJson(dynamic data) =>
      _list<AdminSubscription>(data, AdminSubscriptionModel.fromJson);
}

/// Modèle DATA d'un signalement (`GetReportDetail`).
class PropertyReportModel extends PropertyReport {
  const PropertyReportModel({
    required super.id,
    required super.propertyId,
    required super.propertyTitle,
    required super.reason,
    required super.status,
    required super.createdAt,
    super.details,
    super.resolutionNote,
    super.reporterName,
  });

  factory PropertyReportModel.fromJson(Map<String, dynamic> json) {
    return PropertyReportModel(
      id: _int(json['id']),
      propertyId: _int(json['property_id']),
      propertyTitle: _text(json['property_title']) ?? 'Annonce',
      reason: _text(json['reason']) ?? 'autre',
      details: _text(json['details']),
      status: ReportStatus.fromApi(json['status'] as String?),
      resolutionNote: _text(json['resolution_note']),
      reporterName: _text(json['reporter_name']),
      createdAt: parseApiDate(json['created_time']) ?? DateTime.now(),
    );
  }

  static List<PropertyReport> listFromJson(dynamic data) =>
      _list<PropertyReport>(data, PropertyReportModel.fromJson);
}

/// Modèle DATA d'un membre (`GetMemberDetail`).
class MemberModel extends Member {
  const MemberModel({
    required super.id,
    required super.name,
    required super.roles,
    super.phone,
    super.isCertified,
    super.isActive,
    super.joinedAt,
  });

  factory MemberModel.fromJson(Map<String, dynamic> json) {
    final roles = json['roles'];
    return MemberModel(
      id: _int(json['id']),
      name: _text(json['name']) ?? 'Membre EstoraCI',
      phone: _text(json['phone']),
      roles: roles is List
          ? roles.map((r) => r.toString()).where((r) => r.isNotEmpty).toList()
          : const [],
      // Absent ou invalide = NON certifié : jamais de badge par défaut.
      isCertified: json['is_certified'] == true,
      // `status` : vrai (ou 1) = compte actif.
      isActive: json['status'] != false && json['status'] != 0,
      joinedAt: parseApiDate(json['join_time']),
    );
  }

  static List<Member> listFromJson(dynamic data) =>
      _list<Member>(data, MemberModel.fromJson);
}
