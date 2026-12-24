import '../../../../core/utils/api_date.dart';
import '../../domain/entities/visit.dart';

/// Modèle DATA d'une visite : conversion depuis le JSON de l'API
/// (schéma `GetVisitDetail`).
class VisitModel extends Visit {
  const VisitModel({
    required super.id,
    required super.propertyId,
    required super.propertyTitle,
    required super.mode,
    required super.scheduledAt,
    required super.status,
    super.propertyPlace,
    super.note,
    super.buyerName,
    super.buyerPhone,
  });

  factory VisitModel.fromJson(Map<String, dynamic> json) {
    return VisitModel(
      id: _int(json['id']),
      propertyId: _int(json['property_id']),
      propertyTitle: (json['property_title'] as String?) ?? '',
      propertyPlace: (json['property_place'] as String?) ?? '',
      // Le mode de visite s'appelle `kind` côté API.
      mode: VisitMode.fromApi(json['kind'] as String?),
      // `parseApiDate` accepte l'ISO 8601 comme le format « AAAA-MM-JJ
      // HH:MM:SS » et renvoie l'heure du téléphone.
      scheduledAt: parseApiDate(json['scheduled_at']) ?? DateTime.now(),
      status: VisitStatus.fromApi(json['status'] as String?),
      note: json['note'] as String?,
      buyerName: json['buyer_name'] as String?,
      buyerPhone: json['buyer_phone'] as String?,
    );
  }

  static List<Visit> listFromJson(dynamic data) {
    final list = data is Map ? data['items'] : data;
    if (list is! List) return const [];
    return [
      for (final item in list)
        if (item is Map) VisitModel.fromJson(item.cast<String, dynamic>()),
    ];
  }

  static int _int(dynamic value) =>
      value is num ? value.round() : int.tryParse('$value') ?? 0;
}
