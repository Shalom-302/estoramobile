import 'package:equatable/equatable.dart';

import 'property.dart';

/// Critères de recherche de l'écran Explorer.
///
/// Objet immuable : chaque changement de filtre produit une NOUVELLE
/// instance via [copyWith], ce qui déclenche le rechargement de la liste.
class PropertyFilter extends Equatable {
  const PropertyFilter({
    this.kind,
    this.commune,
    this.documentType,
    this.verifiedOnly = false,
    this.query = '',
    this.favoritesOnly = false,
    this.minPrice,
    this.maxPrice,
    this.minSurface,
    this.maxSurface,
  });

  /// `null` = terrains ET maisons.
  final PropertyKind? kind;

  /// Zone sélectionnée (Cocody, Bingerville…), `null` = toutes.
  final String? commune;

  /// Filtre sur le document foncier (ACD, Titre Foncier).
  final DocumentType? documentType;

  /// Ne garder que les biens dont le document a été vérifié.
  final bool verifiedOnly;

  /// Recherche libre (quartier, commune, type de bien).
  final String query;

  /// Onglet Favoris : uniquement les biens enregistrés.
  final bool favoritesOnly;

  /// Fourchette de prix en FCFA (bornes incluses, `null` = sans limite).
  final int? minPrice;
  final int? maxPrice;

  /// Fourchette de superficie en m² (bornes incluses).
  final int? minSurface;
  final int? maxSurface;

  /// Vrai si aucun critère n'est actif (hors `favoritesOnly`).
  bool get isEmpty =>
      kind == null &&
      commune == null &&
      documentType == null &&
      !verifiedOnly &&
      minPrice == null &&
      maxPrice == null &&
      minSurface == null &&
      maxSurface == null &&
      query.trim().isEmpty;

  /// Les paramètres `clearX` permettent de remettre un champ à `null`
  /// (impossible avec un simple `x ?? this.x`).
  PropertyFilter copyWith({
    PropertyKind? kind,
    bool clearKind = false,
    String? commune,
    bool clearCommune = false,
    DocumentType? documentType,
    bool clearDocumentType = false,
    bool? verifiedOnly,
    String? query,
    int? minPrice,
    bool clearMinPrice = false,
    int? maxPrice,
    bool clearMaxPrice = false,
    int? minSurface,
    bool clearMinSurface = false,
    int? maxSurface,
    bool clearMaxSurface = false,
  }) {
    return PropertyFilter(
      kind: clearKind ? null : (kind ?? this.kind),
      commune: clearCommune ? null : (commune ?? this.commune),
      documentType:
          clearDocumentType ? null : (documentType ?? this.documentType),
      verifiedOnly: verifiedOnly ?? this.verifiedOnly,
      query: query ?? this.query,
      favoritesOnly: favoritesOnly,
      minPrice: clearMinPrice ? null : (minPrice ?? this.minPrice),
      maxPrice: clearMaxPrice ? null : (maxPrice ?? this.maxPrice),
      minSurface: clearMinSurface ? null : (minSurface ?? this.minSurface),
      maxSurface: clearMaxSurface ? null : (maxSurface ?? this.maxSurface),
    );
  }

  /// Paramètres de requête envoyés à `GET /properties` : TOUS les critères
  /// sont appliqués par le serveur, rien n'est filtré côté téléphone.
  Map<String, dynamic> toQueryParameters() {
    final q = query.trim();
    return {
      if (kind != null) 'kind': kind!.apiValue,
      if (commune != null) 'commune': commune,
      if (documentType != null) 'document_type': documentType!.apiValue,
      if (verifiedOnly) 'verified_only': true,
      if (minPrice != null) 'min_price': minPrice,
      if (maxPrice != null) 'max_price': maxPrice,
      if (minSurface != null) 'min_surface': minSurface,
      if (maxSurface != null) 'max_surface': maxSurface,
      if (q.isNotEmpty) 'q': q,
      if (favoritesOnly) 'favorites_only': true,
    };
  }

  /// Applique le filtre à un bien : sert UNIQUEMENT aux données simulées,
  /// pour reproduire le comportement du serveur.
  bool matches(Property p) {
    if (kind != null && p.kind != kind) return false;
    if (commune != null && p.commune != commune) return false;
    if (documentType != null && p.documentType != documentType) return false;
    if (verifiedOnly && !p.isVerified) return false;
    if (favoritesOnly && !p.isFavorite) return false;
    if (minPrice != null && p.price < minPrice!) return false;
    if (maxPrice != null && p.price > maxPrice!) return false;
    if (minSurface != null && p.areaM2 < minSurface!) return false;
    if (maxSurface != null && p.areaM2 > maxSurface!) return false;
    final q = query.trim().toLowerCase();
    if (q.isNotEmpty) {
      final haystack =
          '${p.title} ${p.quartier} ${p.commune} ${p.kind.label}'.toLowerCase();
      if (!haystack.contains(q)) return false;
    }
    return true;
  }

  @override
  List<Object?> get props =>
      [
        kind,
        commune,
        documentType,
        verifiedOnly,
        query,
        favoritesOnly,
        minPrice,
        maxPrice,
        minSurface,
        maxSurface,
      ];
}
