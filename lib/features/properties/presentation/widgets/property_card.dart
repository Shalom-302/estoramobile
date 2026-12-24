import 'package:flutter/material.dart';

import '../../../../core/config/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/property.dart';
import 'legal_badge.dart';
import 'property_illustration.dart';

/// Carte d'un bien dans les listes (Explorer, Favoris).
///
/// Widget « bête » : il affiche un [Property] et remonte deux événements
/// ([onTap], [onToggleFavorite]). Il ne connaît ni Riverpod ni le réseau.
class PropertyCard extends StatelessWidget {
  const PropertyCard({
    super.key,
    required this.property,
    required this.onTap,
    required this.onToggleFavorite,
  });

  final Property property;
  final VoidCallback onTap;
  final VoidCallback onToggleFavorite;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final photoCount = property.photos.length;

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      clipBehavior: Clip.antiAlias,
      elevation: 1,
      shadowColor: AppColors.ink.withValues(alpha: 0.25),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Photo plein cadre (3:2, le format des photos d'annonce).
            AspectRatio(
              aspectRatio: 3 / 2,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  PropertyIllustration(
                    kind: property.kind,
                    seed: property.id.hashCode,
                    photoUrl:
                        property.photos.isEmpty ? null : property.photos.first,
                    semanticLabel: '${property.title}, ${property.place}',
                  ),
                  // Voile sombre en bas : garde le prix lisible sur toute
                  // photo, claire ou sombre.
                  const Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: 84,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0x00000000), Color(0xB3000000)],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 12,
                    left: 12,
                    child: LegalBadge(property: property),
                  ),
                  Positioned(
                    top: 6,
                    right: 6,
                    child: _FavoriteButton(
                      isFavorite: property.isFavorite,
                      title: property.title,
                      onPressed: onToggleFavorite,
                    ),
                  ),
                  // Prix en forme courte (« 450 M FCFA ») : lisible d'un
                  // coup d'œil. Le montant exact est sous la photo.
                  Positioned(
                    left: 14,
                    bottom: 10,
                    right: photoCount > 1 ? 76 : 14,
                    child: Text(
                      Formatters.fcfaShort(property.price),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.display(
                        size: 22,
                        weight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  if (photoCount > 1)
                    Positioned(
                      right: 12,
                      bottom: 12,
                      child: _PhotoCount(count: photoCount),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    property.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodyLarge
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 16,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          property.place,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 14,
                    runSpacing: 6,
                    children: [
                      _Spec(
                        icon: Icons.straighten_rounded,
                        label: Formatters.area(property.areaM2),
                      ),
                      if (!property.isLand && property.bedrooms != null)
                        _Spec(
                          icon: Icons.bed_outlined,
                          label: '${property.bedrooms} ch.',
                          semanticLabel: '${property.bedrooms} chambres',
                        ),
                      if (!property.isLand && property.bathrooms != null)
                        _Spec(
                          icon: Icons.shower_outlined,
                          label: '${property.bathrooms} sdb',
                          semanticLabel:
                              '${property.bathrooms} salles de bain',
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Divider(height: 1, color: AppColors.border),
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Expanded(
                        child: Text(
                          Formatters.fcfa(property.price),
                          style: AppTheme.display(size: 16),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        Formatters.fcfaPerM2(property.pricePerM2),
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pastille « nombre de photos » posée sur la photo de couverture.
class _PhotoCount extends StatelessWidget {
  const _PhotoCount({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$count photos',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(999),
        ),
        child: ExcludeSemantics(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.photo_library_outlined,
                size: 14,
                color: Colors.white,
              ),
              const SizedBox(width: 5),
              Text(
                '$count',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Une caractéristique en ligne : icône + valeur (« 800 m² », « 4 ch. »).
class _Spec extends StatelessWidget {
  const _Spec({required this.icon, required this.label, this.semanticLabel});

  final IconData icon;
  final String label;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel ?? label,
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: AppColors.primary),
            const SizedBox(width: 5),
            Text(
              label,
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Cœur « favori » avec une petite animation d'échelle au changement d'état.
class _FavoriteButton extends StatelessWidget {
  const _FavoriteButton({
    required this.isFavorite,
    required this.title,
    required this.onPressed,
  });

  final bool isFavorite;
  final String title;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      tooltip: isFavorite
          ? 'Retirer des favoris : $title'
          : 'Ajouter aux favoris : $title',
      style: IconButton.styleFrom(
        backgroundColor: Colors.white,
        minimumSize: const Size(44, 44),
      ),
      icon: AnimatedSwitcher(
        duration: const Duration(milliseconds: 180),
        transitionBuilder: (child, animation) =>
            ScaleTransition(scale: animation, child: child),
        child: Icon(
          isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
          // La clé force AnimatedSwitcher à animer le changement d'icône.
          key: ValueKey(isFavorite),
          color: isFavorite ? AppColors.accent : AppColors.primary,
          size: 22,
        ),
      ),
    );
  }
}
