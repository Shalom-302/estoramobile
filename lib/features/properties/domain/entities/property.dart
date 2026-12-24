import 'package:equatable/equatable.dart';

/// Nature du bien.
enum PropertyKind {
  terrain('terrain', 'Terrain'),
  maison('maison', 'Maison');

  const PropertyKind(this.apiValue, this.label);

  /// Valeur échangée avec le backend.
  final String apiValue;

  /// Libellé affiché.
  final String label;

  static PropertyKind fromApi(String? value) =>
      values.firstWhere((k) => k.apiValue == value, orElse: () => terrain);
}

/// Type de document foncier présenté pour le bien.
enum DocumentType {
  acd('acd', 'ACD', 'Arrêté de Concession Définitive'),
  titreFoncier('titre_foncier', 'Titre Foncier', 'Titre Foncier'),
  attestationVillageoise(
    'attestation_villageoise',
    'Attestation villageoise',
    'Attestation villageoise',
  ),
  lettreAttribution(
    'lettre_attribution',
    'Lettre d\'attribution',
    'Lettre d\'attribution',
  ),
  autre('autre', 'Autre document', 'Autre document');

  const DocumentType(this.apiValue, this.shortLabel, this.label);

  final String apiValue;
  final String shortLabel;
  final String label;

  static DocumentType fromApi(String? value) =>
      values.firstWhere((d) => d.apiValue == value, orElse: () => autre);
}

/// Résultat du contrôle juridique mené par EstoraCI.
enum LegalStatus {
  verifie('verifie'),
  enCours('en_cours'),
  nonVerifie('non_verifie');

  const LegalStatus(this.apiValue);

  final String apiValue;

  static LegalStatus fromApi(String? value) =>
      values.firstWhere((s) => s.apiValue == value, orElse: () => nonVerifie);
}

/// Cycle de vie d'une annonce.
enum PropertyStatus {
  brouillon('brouillon', 'Brouillon'),
  enVerification('en_verification', 'En vérification'),
  publie('publie', 'Publié'),
  rejete('rejete', 'À corriger'),
  vendu('vendu', 'Vendu');

  const PropertyStatus(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static PropertyStatus fromApi(String? value) =>
      values.firstWhere((s) => s.apiValue == value, orElse: () => brouillon);
}

/// Le collaborateur qui publie et suit le bien (vue allégée).
class PropertyCollaborator extends Equatable {
  const PropertyCollaborator({
    required this.id,
    required this.fullName,
    this.agencyName,
    this.zone,
    this.isCertified = false,
    this.salesCount = 0,
    this.phone,
  });

  final int id;
  final String fullName;

  /// Agence ou société du collaborateur, si renseignée.
  final String? agencyName;

  /// Zone couverte (ex. « Cocody, Bingerville »).
  final String? zone;

  /// Collaborateur dont l'identité et l'activité ont été vérifiées.
  final bool isCertified;

  /// Nombre de ventes conclues via EstoraCI.
  final int salesCount;

  /// Numéro WhatsApp : chiffres uniquement, indicatif compris
  /// (`2250700000002`), prêt pour un lien `wa.me`.
  final String? phone;

  /// Initiales affichées dans l'avatar quand il n'y a pas de photo.
  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    return parts.take(2).map((p) => p.isEmpty ? '' : p[0].toUpperCase()).join();
  }

  @override
  List<Object?> get props =>
      [id, fullName, agencyName, zone, isCertified, salesCount, phone];
}

/// Entité métier : un bien (terrain ou maison) mis en vente.
///
/// Entité PURE : aucune dépendance à Flutter ni au format JSON. La
/// conversion depuis l'API vit dans `PropertyModel` (couche data).
class Property extends Equatable {
  const Property({
    required this.id,
    required this.title,
    required this.description,
    required this.kind,
    required this.price,
    required this.areaM2,
    required this.commune,
    required this.quartier,
    required this.documentType,
    required this.legalStatus,
    required this.status,
    required this.createdAt,
    required this.collaborator,
    this.bedrooms,
    this.bathrooms,
    this.verifiedAt,
    this.verificationNote,
    this.photos = const [],
    this.features = const [],
    this.isFavorite = false,
    this.documentsCount = 0,
    this.latitude,
    this.longitude,
  });

  /// Identifiant numérique côté serveur.
  final int id;
  final String title;
  final String description;
  final PropertyKind kind;

  /// Prix total en FCFA.
  final int price;

  /// Superficie en mètres carrés.
  final int areaM2;
  final String commune;
  final String quartier;

  /// Nombre de chambres (maisons uniquement).
  final int? bedrooms;

  /// Nombre de salles de bain (maisons uniquement).
  final int? bathrooms;
  final DocumentType documentType;
  final LegalStatus legalStatus;
  final PropertyStatus status;
  final DateTime? verifiedAt;
  final String? verificationNote;

  /// Photos du bien : URL COMPLÈTES (l'origine de l'API est déjà ajoutée
  /// par la couche data) ou, en mode démonstration, chemins d'assets
  /// embarqués (`assets/showcase/…`).
  final List<String> photos;
  final List<String> features;
  final bool isFavorite;
  final int documentsCount;
  final DateTime createdAt;
  final PropertyCollaborator collaborator;

  /// Position du bien (degrés décimaux), si le serveur la connaît.
  final double? latitude;
  final double? longitude;

  bool get hasLocation => latitude != null && longitude != null;

  /// Prix au m², recalculé localement pour rester cohérent avec [price].
  int get pricePerM2 => areaM2 > 0 ? (price / areaM2).round() : 0;

  /// Localisation lisible : « Féh Kessé, Bingerville ».
  String get place => quartier.isEmpty ? commune : '$quartier, $commune';

  bool get isVerified => legalStatus == LegalStatus.verifie;
  bool get isLand => kind == PropertyKind.terrain;

  /// [verifiedAt] et [verificationNote] ne sont remplacés que si
  /// [replaceVerification] est vrai (ils peuvent alors redevenir `null`).
  Property copyWith({
    bool? isFavorite,
    List<String>? photos,
    PropertyStatus? status,
    LegalStatus? legalStatus,
    bool replaceVerification = false,
    DateTime? verifiedAt,
    String? verificationNote,
  }) {
    return Property(
      id: id,
      title: title,
      description: description,
      kind: kind,
      price: price,
      areaM2: areaM2,
      commune: commune,
      quartier: quartier,
      bedrooms: bedrooms,
      bathrooms: bathrooms,
      documentType: documentType,
      legalStatus: legalStatus ?? this.legalStatus,
      status: status ?? this.status,
      verifiedAt: replaceVerification ? verifiedAt : this.verifiedAt,
      verificationNote:
          replaceVerification ? verificationNote : this.verificationNote,
      photos: photos ?? this.photos,
      features: features,
      isFavorite: isFavorite ?? this.isFavorite,
      documentsCount: documentsCount,
      createdAt: createdAt,
      collaborator: collaborator,
      latitude: latitude,
      longitude: longitude,
    );
  }

  @override
  List<Object?> get props => [
        id,
        title,
        description,
        kind,
        price,
        areaM2,
        commune,
        quartier,
        bedrooms,
        bathrooms,
        documentType,
        legalStatus,
        status,
        verifiedAt,
        verificationNote,
        photos,
        features,
        isFavorite,
        documentsCount,
        createdAt,
        collaborator,
        latitude,
        longitude,
      ];
}
