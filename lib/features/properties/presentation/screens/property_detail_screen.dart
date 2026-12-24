import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/config/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../visits/domain/entities/visit.dart';
import '../../../visits/presentation/widgets/schedule_visit_sheet.dart';
import '../../domain/entities/property.dart';
import '../controllers/property_list_controller.dart';
import '../providers/property_providers.dart';
import '../widgets/legal_badge.dart';
import '../widgets/photo_viewer.dart';
import '../widgets/property_illustration.dart';
import '../widgets/report_property_sheet.dart';

/// Écran de détail d'un bien.
///
/// Sections : galerie (balayable, ouvrable en plein écran avec zoom), prix
/// et prix au m², localisation, caractéristiques, équipements, description,
/// statut juridique, annonceur, puis les actions collées en bas (visite
/// sur place / visite vidéo WhatsApp si l'annonceur a un numéro).
class PropertyDetailScreen extends ConsumerWidget {
  const PropertyDetailScreen({super.key, required this.propertyId});

  final int propertyId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(propertyDetailProvider(propertyId));

    return state.when(
      loading: () => Scaffold(
        appBar: AppBar(),
        body: const LoadingSpinner(),
      ),
      error: (error, _) => Scaffold(
        appBar: AppBar(),
        body: ErrorView(
          error: error,
          onRetry: () => ref.invalidate(propertyDetailProvider(propertyId)),
        ),
      ),
      data: (property) => _DetailBody(property: property),
    );
  }
}

class _DetailBody extends ConsumerWidget {
  const _DetailBody({required this.property});

  final Property property;

  /// Ouvre la position du bien dans l'application de cartes du téléphone.
  static Future<void> _openMap(BuildContext context, Property property) async {
    final messenger = ScaffoldMessenger.of(context);
    final uri = Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': '${property.latitude},${property.longitude}',
    });
    var opened = false;
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      opened = false;
    }
    if (!opened) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'La carte n\'a pas pu s\'ouvrir sur cet appareil.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          _Gallery(
            property: property,
            onToggleFavorite: () => ref
                .read(propertyListControllerProvider(false).notifier)
                .toggleFavorite(property.id),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _PriceBlock(property: property),
                const SizedBox(height: 12),
                Text(property.title, style: textTheme.titleLarge),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.location_on_outlined,
                        size: 17, color: AppColors.textSecondary),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        property.place,
                        style: textTheme.bodyMedium
                            ?.copyWith(color: AppColors.textSecondary),
                      ),
                    ),
                  ],
                ),
                if (property.hasLocation)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () => _openMap(context, property),
                      icon: const Icon(Icons.map_outlined, size: 18),
                      label: const Text('Voir sur la carte'),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        minimumSize: const Size(48, 48),
                      ),
                    ),
                  ),
                SizedBox(height: property.hasLocation ? 6 : 18),
                _Characteristics(property: property),
                if (property.features.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Text('Équipements', style: textTheme.titleMedium),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final feature in property.features)
                        _FeatureChip(label: feature),
                    ],
                  ),
                ],
                if (property.description.trim().isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Text('Description', style: textTheme.titleMedium),
                  const SizedBox(height: 6),
                  Text(
                    property.description,
                    style: textTheme.bodyLarge?.copyWith(height: 1.5),
                  ),
                ],
                const SizedBox(height: 20),
                _LegalStatusCard(property: property),
                const SizedBox(height: 20),
                Text('Annonceur', style: textTheme.titleMedium),
                const SizedBox(height: 10),
                _CollaboratorCard(collaborator: property.collaborator),
                const SizedBox(height: 8),
                Center(
                  child: TextButton.icon(
                    onPressed: () =>
                        ReportPropertySheet.show(context, property.id),
                    icon: const Icon(Icons.flag_outlined, size: 18),
                    label: const Text('Signaler cette annonce'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: _ActionBar(property: property),
    );
  }
}

/// Galerie balayable (PageView) avec indicateur « n / total ».
///
/// Affiche les vraies photos du bien ; sans photo, une illustration. Un
/// appui sur une photo l'ouvre en plein écran, où l'on peut zoomer.
class _Gallery extends StatefulWidget {
  const _Gallery({required this.property, required this.onToggleFavorite});

  final Property property;
  final VoidCallback onToggleFavorite;

  @override
  State<_Gallery> createState() => _GalleryState();
}

class _GalleryState extends State<_Gallery> {
  final _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Ouvre la visionneuse plein écran, puis replace la galerie sur la
  /// dernière photo regardée.
  Future<void> _openViewer(int index) async {
    final property = widget.property;
    final last = await PhotoViewerScreen.open(
      context,
      photos: property.photos,
      title: property.title,
      initialIndex: index,
    );
    if (!mounted || last == null || last == _page) return;
    _controller.jumpToPage(last);
  }

  @override
  Widget build(BuildContext context) {
    final property = widget.property;
    final photos = property.photos;
    final count = photos.isEmpty ? 1 : photos.length;
    // Photo plein cadre : 3:2 sur toute la largeur, bornée pour laisser
    // voir le prix sans défiler sur un petit écran.
    final size = MediaQuery.sizeOf(context);
    final height =
        (size.width * 2 / 3).clamp(260.0, size.height * 0.46).toDouble();

    return SizedBox(
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          PageView.builder(
            controller: _controller,
            itemCount: count,
            onPageChanged: (page) => setState(() => _page = page),
            itemBuilder: (context, index) {
              final picture = PropertyIllustration(
                kind: property.kind,
                seed: property.id.hashCode + index,
                photoUrl: photos.isEmpty ? null : photos[index],
                semanticLabel:
                    'Vue ${index + 1} sur $count : ${property.title}',
              );
              if (photos.isEmpty) return picture;
              return Semantics(
                button: true,
                hint: 'Ouvrir la photo en plein écran',
                child: GestureDetector(
                  onTap: () => _openViewer(index),
                  child: picture,
                ),
              );
            },
          ),
          // Boutons flottants : retour et favori.
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _RoundButton(
                    icon: Icons.arrow_back_rounded,
                    tooltip: 'Retour',
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                  const Spacer(),
                  _RoundButton(
                    icon: property.isFavorite
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    color: property.isFavorite ? AppColors.accent : null,
                    tooltip: property.isFavorite
                        ? 'Retirer des favoris'
                        : 'Ajouter aux favoris',
                    onPressed: widget.onToggleFavorite,
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 16,
            bottom: 14,
            child: LegalBadge(property: property),
          ),
          // Indicateur « n / total » (seulement s'il y a plusieurs photos).
          if (photos.length > 1)
            Positioned(
              right: 16,
              bottom: 14,
              child: IgnorePointer(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.photo_library_outlined,
                        size: 14,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${_page + 1} / $count',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Bloc prix : montant complet, puis prix au m² et nature du bien.
class _PriceBlock extends StatelessWidget {
  const _PriceBlock({required this.property});

  final Property property;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final sold = property.status == PropertyStatus.vendu;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          Formatters.fcfa(property.price),
          style: AppTheme.display(size: 26, weight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (property.pricePerM2 > 0)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.acdBg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  Formatters.fcfaPerM2(property.pricePerM2),
                  style: const TextStyle(
                    color: AppColors.acdFg,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            Text(
              sold
                  ? '${property.kind.label} · Vendu'
                  : '${property.kind.label} à vendre',
              style: textTheme.bodyMedium
                  ?.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
      ],
    );
  }
}

/// Un équipement, en pastille.
class _FeatureChip extends StatelessWidget {
  const _FeatureChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 12, 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.check_rounded, size: 16, color: AppColors.primary),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.color,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      style: IconButton.styleFrom(
        backgroundColor: Colors.white,
        minimumSize: const Size(48, 48),
      ),
      icon: Icon(icon, color: color ?? AppColors.primary),
    );
  }
}

/// Grille des caractéristiques (2 colonnes).
class _Characteristics extends StatelessWidget {
  const _Characteristics({required this.property});

  final Property property;

  @override
  Widget build(BuildContext context) {
    final items = <(IconData, String, String)>[
      (Icons.straighten_rounded, 'Superficie', Formatters.area(property.areaM2)),
      (
        property.isLand ? Icons.landscape_outlined : Icons.home_outlined,
        'Type',
        property.kind.label,
      ),
      if (property.bedrooms != null)
        (Icons.bed_outlined, 'Chambres', '${property.bedrooms}'),
      if (property.bathrooms != null)
        (Icons.shower_outlined, 'Salles de bain', '${property.bathrooms}'),
      (
        Icons.description_outlined,
        'Type de titre',
        property.documentType.shortLabel,
      ),
      if (property.quartier.isNotEmpty)
        (Icons.map_outlined, 'Quartier', property.quartier),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final tileWidth = (constraints.maxWidth - 10) / 2;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final (icon, label, value) in items)
              Container(
                width: tileWidth,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Row(
                  children: [
                    Icon(icon, color: AppColors.primary, size: 22),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(label,
                              style: Theme.of(context).textTheme.bodySmall),
                          const SizedBox(height: 2),
                          Text(
                            value,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Encart « Statut juridique » : document présenté, date du contrôle et
/// points vérifiés. Sa couleur suit le résultat de la vérification.
class _LegalStatusCard extends StatelessWidget {
  const _LegalStatusCard({required this.property});

  final Property property;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final verified = property.isVerified;
    final fg = verified ? AppColors.acdFg : AppColors.pendingFg;
    final bg = verified ? AppColors.acdBg : AppColors.pendingBg;

    final checklist = verified
        ? <String>[
            '${property.documentType.shortLabel} disponible et contrôlé',
            if (property.verificationNote != null) property.verificationNote!,
            '${property.documentsCount} justificatifs au dossier',
          ]
        : <String>[
            if (property.verificationNote != null) property.verificationNote!,
            '${property.documentsCount} justificatifs reçus, contrôle à terminer',
          ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                verified ? Icons.verified_user : Icons.hourglass_top_rounded,
                color: fg,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  verified
                      ? 'Statut juridique vérifié'
                      : 'Vérification juridique en cours',
                  style: AppTheme.display(size: 16, color: fg),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            property.documentType.label,
            style: textTheme.bodyLarge
                ?.copyWith(fontWeight: FontWeight.w600, color: fg),
          ),
          if (property.verifiedAt != null)
            Text(
              'Contrôlé par EstoraCI le ${Formatters.date(property.verifiedAt!)}',
              style: textTheme.bodySmall?.copyWith(color: fg, fontSize: 13),
            ),
          const SizedBox(height: 10),
          for (final line in checklist)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    verified ? Icons.check_circle_rounded : Icons.schedule_rounded,
                    size: 18,
                    color: fg,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      line,
                      style: textTheme.bodyMedium?.copyWith(color: fg),
                    ),
                  ),
                ],
              ),
            ),
          if (!verified)
            Text(
              'Ne versez aucun acompte avant la fin de la vérification.',
              style: textTheme.bodySmall
                  ?.copyWith(color: fg, fontWeight: FontWeight.w700),
            ),
        ],
      ),
    );
  }
}

class _CollaboratorCard extends StatelessWidget {
  const _CollaboratorCard({required this.collaborator});

  final PropertyCollaborator collaborator;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 26,
            backgroundColor: AppColors.primary,
            child: Text(
              collaborator.initials,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(collaborator.fullName, style: textTheme.titleMedium),
                if (collaborator.agencyName != null)
                  Text(
                    collaborator.agencyName!,
                    style: textTheme.bodyMedium
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                if (collaborator.zone != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 1),
                          child: Icon(
                            Icons.place_outlined,
                            size: 15,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            'Zone : ${collaborator.zone}',
                            style: textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 3),
                if (collaborator.isCertified)
                  const Row(
                    children: [
                      Icon(Icons.workspace_premium_rounded,
                          size: 16, color: AppColors.accentText),
                      SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          'Collaborateur certifié',
                          style: TextStyle(
                            color: AppColors.accentText,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 3),
                Text(
                  collaborator.salesCount > 0
                      ? '${collaborator.salesCount} ventes conclues via EstoraCI'
                      : 'Suit ce bien pour EstoraCI',
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Barre d'actions collée en bas de l'écran.
class _ActionBar extends StatelessWidget {
  const _ActionBar({required this.property});

  final Property property;

  @override
  Widget build(BuildContext context) {
    final phone = property.collaborator.phone;
    final hasWhatsApp = phone != null && phone.trim().isNotEmpty;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton.icon(
                onPressed: () => showScheduleVisitSheet(
                  context,
                  property: property,
                  mode: VisitMode.physique,
                ),
                icon: const Icon(Icons.event_available_rounded),
                label: const Text('Planifier une visite'),
              ),
              // Sans numéro WhatsApp chez l'annonceur, la visite vidéo ne
              // peut pas avoir lieu : le bouton n'est pas proposé.
              if (hasWhatsApp) ...[
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () => showScheduleVisitSheet(
                    context,
                    property: property,
                    mode: VisitMode.videoWhatsapp,
                  ),
                  icon: const Icon(Icons.videocam_outlined),
                  label: const Text('Visite vidéo WhatsApp'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
