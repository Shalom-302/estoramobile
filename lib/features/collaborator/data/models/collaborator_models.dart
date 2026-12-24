import '../../../../core/utils/api_date.dart';
import '../../domain/entities/dashboard_stats.dart';
import '../../domain/entities/dossier.dart';
import '../../domain/entities/subscription.dart';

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

/// Modèle DATA des chiffres du tableau de bord (`DashboardDetail`).
class DashboardStatsModel extends DashboardStats {
  const DashboardStatsModel({
    required super.name,
    required super.isCertified,
    required super.publishedCount,
    required super.pendingCount,
    required super.rejectedCount,
    required super.soldCount,
    required super.openVisits,
    required super.commissionEstimated,
    required super.commissionValidated,
    required super.commissionPaid,
  });

  factory DashboardStatsModel.fromJson(Map<String, dynamic> json) {
    return DashboardStatsModel(
      name: (json['name'] as String?) ?? '',
      // Absent ou invalide = NON certifié : on n'affiche jamais le badge
      // par défaut.
      isCertified: json['is_certified'] == true,
      publishedCount: _int(json['properties_published']),
      pendingCount: _int(json['properties_pending']),
      rejectedCount: _int(json['properties_rejected']),
      soldCount: _int(json['properties_sold']),
      openVisits: _int(json['open_visits']),
      commissionEstimated: _int(json['commission_estimated']),
      commissionValidated: _int(json['commission_validated']),
      commissionPaid: _int(json['commission_paid']),
    );
  }
}

/// Modèle DATA d'un dossier client (`GetDossierDetail`).
class DossierModel extends Dossier {
  const DossierModel({
    required super.id,
    required super.clientName,
    required super.propertyId,
    required super.propertyTitle,
    required super.stage,
    required super.commissionAmount,
    required super.commissionStatus,
    required super.createdAt,
    super.clientPhone,
    super.note,
  });

  factory DossierModel.fromJson(Map<String, dynamic> json) {
    return DossierModel(
      id: _int(json['id']),
      clientName: (json['client_name'] as String?) ?? '',
      clientPhone: _text(json['client_phone']),
      propertyId: _int(json['property_id']),
      propertyTitle: (json['property_title'] as String?) ?? '',
      stage: DossierStage.fromApi(json['stage'] as String?),
      commissionAmount: _int(json['commission_amount']),
      commissionStatus:
          CommissionStatus.fromApi(json['commission_status'] as String?),
      note: _text(json['note']),
      createdAt: parseApiDate(json['created_time']) ?? DateTime.now(),
    );
  }

  static List<Dossier> listFromJson(dynamic data) =>
      _list<Dossier>(data, DossierModel.fromJson);
}

/// Modèle DATA d'une formule d'abonnement (`PlanDetail`).
class SubscriptionPlanModel extends SubscriptionPlan {
  const SubscriptionPlanModel({
    required super.code,
    required super.name,
    required super.priceMonthly,
    required super.description,
    super.maxActiveListings,
  });

  factory SubscriptionPlanModel.fromJson(Map<String, dynamic> json) {
    final code = (json['code'] ?? '').toString();
    return SubscriptionPlanModel(
      code: code,
      name: _text(json['name']) ?? code,
      priceMonthly: _int(json['price_monthly']),
      maxActiveListings: json['max_active_listings'] == null
          ? null
          : _int(json['max_active_listings']),
      description: (json['description'] as String?) ?? '',
    );
  }

  static List<SubscriptionPlan> listFromJson(dynamic data) =>
      _list<SubscriptionPlan>(data, SubscriptionPlanModel.fromJson);
}

/// Modèle DATA d'une demande d'abonnement (`GetSubscriptionDetail`).
class SubscriptionModel extends Subscription {
  const SubscriptionModel({
    required super.id,
    required super.plan,
    required super.status,
    required super.amount,
    required super.requestedAt,
    super.paymentReference,
    super.activatedAt,
    super.expiresAt,
    super.isOverdue,
    super.adminNote,
  });

  factory SubscriptionModel.fromJson(Map<String, dynamic> json) {
    return SubscriptionModel(
      id: _int(json['id']),
      plan: (json['plan'] ?? '').toString(),
      status: SubscriptionStatus.fromApi(json['status'] as String?),
      amount: _int(json['amount']),
      paymentReference: _text(json['payment_reference']),
      requestedAt: parseApiDate(json['requested_at']) ?? DateTime.now(),
      activatedAt: parseApiDate(json['activated_at']),
      expiresAt: parseApiDate(json['expires_at']),
      isOverdue: json['is_overdue'] == true,
      adminNote: _text(json['admin_note']),
    );
  }

  static List<Subscription> listFromJson(dynamic data) =>
      _list<Subscription>(data, SubscriptionModel.fromJson);
}
