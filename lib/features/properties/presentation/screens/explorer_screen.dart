import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/app_theme.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../domain/entities/property.dart';
import '../../domain/entities/property_filter.dart';
import '../controllers/property_list_controller.dart';
import '../widgets/property_card.dart';

/// Écran Explorer : recherche, filtres rapides et liste des biens.
///
/// Le même écran sert l'onglet **Favoris** : avec `favoritesOnly: true`,
/// il lit l'autre instance des providers `family` et ne montre que les
/// biens enregistrés.
class ExplorerScreen extends ConsumerStatefulWidget {
  const ExplorerScreen({super.key, this.favoritesOnly = false});

  final bool favoritesOnly;

  @override
  ConsumerState<ExplorerScreen> createState() => _ExplorerScreenState();
}

class _ExplorerScreenState extends ConsumerState<ExplorerScreen> {
  final _searchController = TextEditingController();
  Timer? _debounce;

  bool get _fav => widget.favoritesOnly;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  /// Anti-rebond : on attend 300 ms sans frappe avant de lancer la
  /// recherche, pour ne pas appeler l'API à chaque lettre.
  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      ref.read(propertyFilterProvider(_fav).notifier).setQuery(value);
    });
  }

  void _reset() {
    _searchController.clear();
    ref.read(propertyFilterProvider(_fav).notifier).reset();
  }

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(propertyFilterProvider(_fav));
    final filterCtrl = ref.read(propertyFilterProvider(_fav).notifier);
    final listState = ref.watch(propertyListControllerProvider(_fav));
    final listCtrl = ref.read(propertyListControllerProvider(_fav).notifier);

    return Scaffold(
      body: Column(
        children: [
          _Header(
            title: _fav ? 'Vos biens favoris' : 'Trouvez un bien vérifié',
            searchController: _searchController,
            onSearchChanged: _onSearchChanged,
            selectedZone: filter.commune,
            onZoneTap: filterCtrl.toggleCommune,
          ),
          _FilterBar(filter: filter, controller: filterCtrl, onReset: _reset),
          Expanded(
            child: RefreshIndicator(
              onRefresh: listCtrl.refresh,
              child: listState.when(
                loading: () => const LoadingSpinner(),
                error: (error, _) =>
                    ErrorView(error: error, onRetry: listCtrl.refresh),
                data: (properties) => _PropertyList(
                  properties: properties,
                  favoritesOnly: _fav,
                  filterIsEmpty: filter.isEmpty,
                  onReset: _reset,
                  onToggleFavorite: listCtrl.toggleFavorite,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// En-tête émeraude : localisation, titre, recherche et zones.
class _Header extends StatelessWidget {
  const _Header({
    required this.title,
    required this.searchController,
    required this.onSearchChanged,
    required this.selectedZone,
    required this.onZoneTap,
  });

  final String title;
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final String? selectedZone;
  final ValueChanged<String> onZoneTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.primary,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.location_on_outlined,
                      size: 15, color: Color(0xFFCFE3DB)),
                  SizedBox(width: 5),
                  Text(
                    'Abidjan et environs',
                    style: TextStyle(color: Color(0xFFCFE3DB), fontSize: 13),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                title,
                style: AppTheme.display(size: 21, color: Colors.white),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: searchController,
                onChanged: onSearchChanged,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Quartier, commune, type de bien…',
                  prefixIcon: const Icon(Icons.search_rounded),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 40,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: AppConstants.zones.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final zone = AppConstants.zones[index];
                    final selected = zone == selectedZone;
                    return _Pill(
                      label: zone,
                      selected: selected,
                      onTap: () => onZoneTap(zone),
                      background:
                          selected ? AppColors.accentLight : Colors.transparent,
                      foreground:
                          selected ? const Color(0xFF1E1A0F) : Colors.white,
                      border: selected
                          ? AppColors.accentLight
                          : Colors.white.withValues(alpha: 0.45),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Rangée de filtres rapides : Tous, Terrains, Maisons, Vérifié ACD,
/// Titre Foncier, budget maximal et superficie minimale.
class _FilterBar extends StatelessWidget {
  const _FilterBar({
    required this.filter,
    required this.controller,
    required this.onReset,
  });

  /// Seuils des deux raccourcis « budget » et « superficie ».
  static const int _budgetCap = 25000000;
  static const int _surfaceFloor = 500;

  final PropertyFilter filter;
  final PropertyFilterController controller;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final chips = <(String, bool, VoidCallback)>[
      ('Tous', filter.isEmpty, onReset),
      (
        'Terrains',
        filter.kind == PropertyKind.terrain,
        () => controller.toggleKind(PropertyKind.terrain),
      ),
      (
        'Maisons',
        filter.kind == PropertyKind.maison,
        () => controller.toggleKind(PropertyKind.maison),
      ),
      (
        'Vérifié ACD',
        filter.documentType == DocumentType.acd && filter.verifiedOnly,
        controller.toggleVerifiedAcd,
      ),
      (
        'Titre Foncier',
        filter.documentType == DocumentType.titreFoncier,
        controller.toggleTitreFoncier,
      ),
      // Budget et superficie : appliqués par le serveur, comme les autres.
      (
        '25 M FCFA max',
        filter.maxPrice == _budgetCap,
        () => controller.toggleMaxPrice(_budgetCap),
      ),
      (
        '500 m² et plus',
        filter.minSurface == _surfaceFloor,
        () => controller.toggleMinSurface(_surfaceFloor),
      ),
    ];

    return SizedBox(
      height: 64,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        itemCount: chips.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final (label, selected, onTap) = chips[index];
          return _Pill(
            label: label,
            selected: selected,
            onTap: onTap,
            background: selected ? AppColors.primary : AppColors.surface,
            foreground: selected ? Colors.white : AppColors.ink,
            border: selected ? AppColors.primary : const Color(0xFFD3DCD7),
          );
        },
      ),
    );
  }
}

/// Pastille sélectionnable, avec transition de couleur.
class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.background,
    required this.foreground,
    required this.border,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color background;
  final Color foreground;
  final Color border;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: border),
            ),
            child: Text(
              label,
              style: TextStyle(
                color: foreground,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PropertyList extends StatelessWidget {
  const _PropertyList({
    required this.properties,
    required this.favoritesOnly,
    required this.filterIsEmpty,
    required this.onReset,
    required this.onToggleFavorite,
  });

  final List<Property> properties;
  final bool favoritesOnly;
  final bool filterIsEmpty;
  final VoidCallback onReset;
  final ValueChanged<int> onToggleFavorite;

  @override
  Widget build(BuildContext context) {
    if (properties.isEmpty) {
      // ListView (et non Center) pour que « tirer pour rafraîchir » marche
      // aussi sur l'état vide.
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 40),
          if (favoritesOnly && filterIsEmpty)
            const EmptyState(
              icon: Icons.favorite_border_rounded,
              title: 'Aucun favori pour le moment',
              message: 'Touchez le cœur d\'une annonce dans Explorer pour la '
                  'retrouver ici.',
            )
          else
            EmptyState(
              icon: Icons.search_off_rounded,
              title: 'Aucun bien ne correspond à ces critères',
              message: 'Élargissez la zone ou retirez un filtre.',
              actionLabel: 'Réinitialiser les filtres',
              onAction: onReset,
            ),
        ],
      );
    }

    final count = properties.length;
    final countLabel =
        count == 1 ? '1 bien disponible' : '$count biens disponibles';

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      itemCount: count + 1,
      separatorBuilder: (_, __) => const SizedBox(height: 14),
      itemBuilder: (context, index) {
        if (index == 0) {
          return Row(
            children: [
              Expanded(
                child: Text(
                  countLabel,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              Text(
                'Les plus récents',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          );
        }
        final property = properties[index - 1];
        return PropertyCard(
          property: property,
          onTap: () => context.push(AppRoutes.propertyDetailOf(property.id)),
          onToggleFavorite: () => onToggleFavorite(property.id),
        );
      },
    );
  }
}
