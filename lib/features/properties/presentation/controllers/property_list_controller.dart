import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/property.dart';
import '../../domain/entities/property_filter.dart';
import '../providers/property_providers.dart';

/// Filtre courant d'une liste de biens.
///
/// Provider `family` paramétré par `favoritesOnly` : l'onglet Explorer
/// (`false`) et l'onglet Favoris (`true`) ont chacun leur propre filtre.
class PropertyFilterController extends FamilyNotifier<PropertyFilter, bool> {
  @override
  PropertyFilter build(bool arg) => PropertyFilter(favoritesOnly: arg);

  void setQuery(String query) => state = state.copyWith(query: query);

  /// Sélectionne une zone, ou la désélectionne si elle était déjà active.
  void toggleCommune(String commune) {
    state = state.commune == commune
        ? state.copyWith(clearCommune: true)
        : state.copyWith(commune: commune);
  }

  void toggleKind(PropertyKind kind) {
    state = state.kind == kind
        ? state.copyWith(clearKind: true)
        : state.copyWith(kind: kind);
  }

  /// « Vérifié ACD » : document ACD ET contrôle terminé.
  void toggleVerifiedAcd() {
    final active =
        state.documentType == DocumentType.acd && state.verifiedOnly;
    state = active
        ? state.copyWith(clearDocumentType: true, verifiedOnly: false)
        : state.copyWith(documentType: DocumentType.acd, verifiedOnly: true);
  }

  void toggleTitreFoncier() {
    final active = state.documentType == DocumentType.titreFoncier;
    state = active
        ? state.copyWith(clearDocumentType: true, verifiedOnly: false)
        : state.copyWith(
            documentType: DocumentType.titreFoncier,
            verifiedOnly: false,
          );
  }

  /// Budget maximal en FCFA : un second appui sur la même valeur le retire.
  void toggleMaxPrice(int value) {
    state = state.maxPrice == value
        ? state.copyWith(clearMaxPrice: true)
        : state.copyWith(maxPrice: value);
  }

  /// Superficie minimale en m² : un second appui la retire.
  void toggleMinSurface(int value) {
    state = state.minSurface == value
        ? state.copyWith(clearMinSurface: true)
        : state.copyWith(minSurface: value);
  }

  /// Retire tous les critères.
  void reset() => state = PropertyFilter(favoritesOnly: arg);
}

final propertyFilterProvider =
    NotifierProvider.family<PropertyFilterController, PropertyFilter, bool>(
  PropertyFilterController.new,
);

/// Contrôleur d'une liste de biens (Explorer ou Favoris).
///
/// [FamilyAsyncNotifier] expose un `AsyncValue<List<Property>>` : l'écran
/// gère chargement / erreur / données avec un simple `.when(...)`. La
/// liste est rechargée automatiquement à chaque changement de filtre,
/// parce que `build` *regarde* (`watch`) le provider du filtre.
class PropertyListController
    extends FamilyAsyncNotifier<List<Property>, bool> {
  @override
  Future<List<Property>> build(bool arg) {
    final filter = ref.watch(propertyFilterProvider(arg));
    return _fetch(filter);
  }

  Future<List<Property>> _fetch(PropertyFilter filter) async {
    final result = await ref.read(getPropertiesUseCaseProvider).call(filter);
    return result.match((failure) => throw failure, (list) => list);
  }

  /// Recharge la liste (tirer pour rafraîchir), sans écran de chargement.
  Future<void> refresh() async {
    final filter = ref.read(propertyFilterProvider(arg));
    state = await AsyncValue.guard(() => _fetch(filter));
  }

  /// Bascule le favori avec une **mise à jour optimiste** : l'interface
  /// réagit tout de suite, puis on synchronise avec le serveur. En cas
  /// d'échec, on recharge la liste (retour à l'état réel).
  Future<void> toggleFavorite(int propertyId) async {
    final current = state.valueOrNull;
    if (current != null) {
      state = AsyncData([
        for (final p in current)
          if (p.id == propertyId)
            // Dans l'onglet Favoris, un bien décoché quitte la liste.
            if (arg && p.isFavorite) ...[] else p.copyWith(isFavorite: !p.isFavorite)
          else
            p,
      ]);
    }

    final result =
        await ref.read(toggleFavoriteUseCaseProvider).call(propertyId);

    result.match((_) => refresh(), (_) {});

    // L'autre liste (Explorer ↔ Favoris) et le détail doivent suivre.
    ref.invalidate(propertyListControllerProvider(!arg));
    ref.invalidate(propertyDetailProvider(propertyId));
  }
}

final propertyListControllerProvider = AsyncNotifierProvider.family<
    PropertyListController, List<Property>, bool>(
  PropertyListController.new,
);
