import 'package:equatable/equatable.dart';

/// Mode de visite : sur place, ou à distance en appel vidéo WhatsApp
/// (pensé pour la diaspora). Champ `kind` de l'API.
enum VisitMode {
  physique('physique', 'Visite sur place'),
  videoWhatsapp('video_whatsapp', 'Visite vidéo WhatsApp');

  const VisitMode(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static VisitMode fromApi(String? value) =>
      values.firstWhere((m) => m.apiValue == value, orElse: () => physique);
}

/// Avancement d'une demande de visite.
enum VisitStatus {
  demandee('demandee', 'En attente de confirmation'),
  confirmee('confirmee', 'Confirmée'),
  effectuee('effectuee', 'Effectuée'),
  annulee('annulee', 'Annulée');

  const VisitStatus(this.apiValue, this.label);

  final String apiValue;
  final String label;

  /// Une visite effectuée ou annulée ne peut plus changer d'état.
  bool get isClosed => this == effectuee || this == annulee;

  static VisitStatus fromApi(String? value) =>
      values.firstWhere((s) => s.apiValue == value, orElse: () => demandee);
}

/// Entité métier : une demande de visite d'un bien.
class Visit extends Equatable {
  const Visit({
    required this.id,
    required this.propertyId,
    required this.propertyTitle,
    required this.mode,
    required this.scheduledAt,
    required this.status,
    this.propertyPlace = '',
    this.note,
    this.buyerName,
    this.buyerPhone,
  });

  final int id;
  final int propertyId;
  final String propertyTitle;

  /// Localisation lisible du bien (« Féh Kessé, Bingerville »).
  final String propertyPlace;
  final VisitMode mode;
  final DateTime scheduledAt;
  final VisitStatus status;
  final String? note;

  /// Nom et numéro du demandeur : renseignés uniquement pour le
  /// collaborateur qui reçoit la demande.
  final String? buyerName;
  final String? buyerPhone;

  @override
  List<Object?> get props => [
        id,
        propertyId,
        propertyTitle,
        propertyPlace,
        mode,
        scheduledAt,
        status,
        note,
        buyerName,
        buyerPhone,
      ];
}
