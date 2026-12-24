import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/phone.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../properties/domain/entities/property.dart';
import '../../../properties/presentation/widgets/property_illustration.dart';
import '../../domain/entities/admin_entities.dart';
import '../controllers/admin_controllers.dart';
import '../widgets/admin_common.dart';
import 'document_viewer_screen.dart';

/// Écran de vérification d'une annonce : tout ce qu'il faut pour décider
/// (photos, informations, collaborateur, justificatifs), puis la décision.
class PropertyReviewScreen extends ConsumerStatefulWidget {
  const PropertyReviewScreen({super.key, required this.property});

  final Property property;

  @override
  ConsumerState<PropertyReviewScreen> createState() =>
      _PropertyReviewScreenState();
}

class _PropertyReviewScreenState extends ConsumerState<PropertyReviewScreen> {
  final _noteController = TextEditingController();
  LegalStatus _legalStatus = LegalStatus.enCours;
  bool _sending = false;

  /// Message d'erreur sous le champ « motif » (rejet sans motif).
  String? _noteError;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Property get _property => widget.property;

  Future<void> _decide({required bool publish}) async {
    final note = _noteController.text.trim();
    final messenger = ScaffoldMessenger.of(context);

    // Un rejet sans motif laisserait l'annonceur sans explication.
    if (!publish && note.isEmpty) {
      setState(
        () => _noteError = 'Écrivez le motif du rejet : il sera montré '
            'à l\'annonceur.',
      );
      return;
    }
    // Déclarer un titre « vérifié » sans aucune pièce n'a pas de sens.
    final documents =
        ref.read(propertyDocumentsProvider(_property.id)).valueOrNull;
    if (publish &&
        _legalStatus == LegalStatus.verifie &&
        (documents == null || documents.isEmpty)) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Sans justificatif consulté, le titre ne peut pas être '
            'déclaré vérifié.',
          ),
        ),
      );
      return;
    }

    final legalStatus = publish ? _legalStatus : _rejectedLegalStatus;
    final confirmed = await confirmAdminAction(
      context,
      title: publish ? 'Publier cette annonce ?' : 'Rejeter cette annonce ?',
      message: publish
          ? '« ${_property.title} » sera visible de tous les acheteurs, '
              'avec la mention « ${_legalLabel(legalStatus)} ».'
          : '« ${_property.title} » ne sera pas publiée. L\'annonceur verra '
              'votre motif et pourra corriger son annonce.',
      confirmLabel: publish ? 'Publier' : 'Rejeter',
      destructive: !publish,
    );
    if (!confirmed || !mounted) return;

    setState(() => _sending = true);
    final result =
        await ref.read(pendingPropertiesControllerProvider.notifier).decide(
              VerificationDecision(
                propertyId: _property.id,
                publish: publish,
                legalStatus: legalStatus,
                note: note,
              ),
            );
    if (!mounted) return;
    result.fold(
      (failure) {
        setState(() => _sending = false);
        messenger.showSnackBar(SnackBar(content: Text(failure.message)));
      },
      (_) {
        Navigator.of(context).pop();
        messenger.showSnackBar(
          SnackBar(
            content: Text(publish ? 'Annonce publiée.' : 'Annonce rejetée.'),
          ),
        );
      },
    );
  }

  /// Une annonce rejetée ne garde jamais un titre « vérifié ».
  LegalStatus get _rejectedLegalStatus =>
      _legalStatus == LegalStatus.verifie ? LegalStatus.enCours : _legalStatus;

  static String _legalLabel(LegalStatus status) => switch (status) {
        LegalStatus.verifie => 'Titre vérifié',
        LegalStatus.enCours => 'Vérification en cours',
        LegalStatus.nonVerifie => 'Non vérifié',
      };

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final property = _property;
    final photos = property.photos;

    return Scaffold(
      appBar: AppBar(title: const Text('Vérifier l\'annonce')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            SizedBox(
              height: 220,
              child: PageView.builder(
                itemCount: photos.isEmpty ? 1 : photos.length,
                itemBuilder: (context, index) => PropertyIllustration(
                  kind: property.kind,
                  seed: property.id.hashCode + index,
                  photoUrl: photos.isEmpty ? null : photos[index],
                  semanticLabel: 'Photo ${index + 1} : ${property.title}',
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    photos.isEmpty
                        ? 'Aucune photo jointe (illustration)'
                        : '${photos.length} photo${photos.length > 1 ? 's' : ''}'
                            ' · balayez pour les voir',
                    style: textTheme.bodySmall
                        ?.copyWith(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 10),
                  Text(property.title, style: textTheme.titleLarge),
                  const SizedBox(height: 4),
                  Text(
                    property.place,
                    style: textTheme.bodyMedium
                        ?.copyWith(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    Formatters.fcfa(property.price),
                    style: AppTheme.display(size: 22),
                  ),
                  const SizedBox(height: 12),
                  _InfoTable(
                    rows: {
                      'Type': property.kind.label,
                      'Superficie': Formatters.area(property.areaM2),
                      'Prix au m²': Formatters.fcfaPerM2(property.pricePerM2),
                      if (property.bedrooms != null)
                        'Chambres': '${property.bedrooms}',
                      if (property.bathrooms != null)
                        'Salles de bain': '${property.bathrooms}',
                      'Titre déclaré': property.documentType.label,
                      'Soumise le': Formatters.date(property.createdAt),
                    },
                  ),
                  if (property.features.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        for (final feature in property.features)
                          Chip(
                            label: Text(feature),
                            visualDensity: VisualDensity.compact,
                          ),
                      ],
                    ),
                  ],
                  if (property.description.trim().isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(property.description, style: textTheme.bodyMedium),
                  ],
                  if ((property.verificationNote ?? '').trim().isNotEmpty) ...[
                    const SizedBox(height: 12),
                    _Notice(
                      icon: Icons.history_rounded,
                      text: 'Décision précédente : '
                          '${property.verificationNote!.trim()}',
                    ),
                  ],
                  const SizedBox(height: 20),
                  Text('Annonceur', style: textTheme.titleMedium),
                  const SizedBox(height: 8),
                  _CollaboratorCard(collaborator: property.collaborator),
                  const SizedBox(height: 20),
                  Text('Justificatifs', style: textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(
                    'Visibles uniquement par l\'annonceur et l\'administration.',
                    style: textTheme.bodySmall
                        ?.copyWith(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 8),
                  _DocumentsSection(propertyId: property.id),
                  const SizedBox(height: 20),
                  Text('Votre décision', style: textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Text('Statut du titre', style: textTheme.labelLarge),
                  const SizedBox(height: 6),
                  for (final status in LegalStatus.values)
                    RadioListTile<LegalStatus>(
                      value: status,
                      groupValue: _legalStatus,
                      onChanged: _sending
                          ? null
                          : (value) => setState(() => _legalStatus = value!),
                      title: Text(_legalLabel(status)),
                      subtitle: Text(_legalHint(status)),
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      activeColor: AppColors.primary,
                    ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _noteController,
                    enabled: !_sending,
                    maxLines: 3,
                    maxLength: 2000,
                    onChanged: (_) {
                      if (_noteError != null) setState(() => _noteError = null);
                    },
                    decoration: InputDecoration(
                      labelText: 'Motif ou commentaire',
                      helperText: 'Obligatoire pour un rejet. Montré à '
                          'l\'annonceur.',
                      errorText: _noteError,
                      alignLabelWithHint: true,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.error,
                            side: const BorderSide(color: AppColors.error),
                          ),
                          onPressed:
                              _sending ? null : () => _decide(publish: false),
                          child: const Text('Rejeter'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed:
                              _sending ? null : () => _decide(publish: true),
                          child: Text(_sending ? 'Envoi...' : 'Publier'),
                        ),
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

  static String _legalHint(LegalStatus status) => switch (status) {
        LegalStatus.verifie =>
          'Vous avez contrôlé le titre : le badge « vérifié » sera affiché.',
        LegalStatus.enCours => 'Publication possible, contrôle du titre à finir.',
        LegalStatus.nonVerifie => 'Aucun titre contrôlable n\'a été fourni.',
      };
}

/// Tableau « libellé : valeur » des caractéristiques.
class _InfoTable extends StatelessWidget {
  const _InfoTable({required this.rows});

  final Map<String, String> rows;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          for (final entry in rows.entries)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      entry.key,
                      style: textTheme.bodyMedium
                          ?.copyWith(color: AppColors.textSecondary),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Text(
                      entry.value,
                      textAlign: TextAlign.end,
                      style: textTheme.bodyMedium
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.pendingBg,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.pendingFg),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: AppColors.pendingFg),
            ),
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
    final details = [
      if ((collaborator.agencyName ?? '').isNotEmpty) collaborator.agencyName!,
      if ((collaborator.zone ?? '').isNotEmpty) collaborator.zone!,
      if ((collaborator.phone ?? '').isNotEmpty) formatPhone(collaborator.phone),
    ];
    return AdminCard(
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: AppColors.acdBg,
            foregroundColor: AppColors.primary,
            child: Text(collaborator.initials),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(collaborator.fullName, style: textTheme.titleSmall),
                for (final line in details)
                  Text(
                    line,
                    style: textTheme.bodySmall
                        ?.copyWith(color: AppColors.textSecondary),
                  ),
                const SizedBox(height: 4),
                Text(
                  collaborator.isCertified
                      ? 'Collaborateur certifié · '
                          '${collaborator.salesCount} vente'
                          '${collaborator.salesCount > 1 ? 's' : ''}'
                      : 'Non certifié · ${collaborator.salesCount} vente'
                          '${collaborator.salesCount > 1 ? 's' : ''}',
                  style: textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: collaborator.isCertified
                        ? AppColors.acdFg
                        : AppColors.pendingFg,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Liste des justificatifs, avec ses propres états de chargement, de vide
/// et d'erreur (l'annonce reste lisible si cette liste échoue).
class _DocumentsSection extends ConsumerWidget {
  const _DocumentsSection({required this.propertyId});

  final int propertyId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(propertyDocumentsProvider(propertyId));
    return state.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: LoadingSpinner(),
      ),
      error: (error, _) => ErrorView(
        error: error,
        onRetry: () => ref.invalidate(propertyDocumentsProvider(propertyId)),
      ),
      data: (documents) => documents.isEmpty
          ? const _Notice(
              icon: Icons.warning_amber_rounded,
              text: 'Aucun justificatif joint à cette annonce. Le titre ne '
                  'peut pas être déclaré vérifié.',
            )
          : Column(
              children: [
                for (final document in documents) ...[
                  _DocumentTile(propertyId: propertyId, document: document),
                  const SizedBox(height: 8),
                ],
              ],
            ),
    );
  }
}

class _DocumentTile extends StatelessWidget {
  const _DocumentTile({required this.propertyId, required this.document});

  final int propertyId;
  final PropertyDocumentInfo document;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final canOpen = document.isImage;
    return AdminCard(
      onTap: canOpen
          ? () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => DocumentViewerScreen(
                    propertyId: propertyId,
                    document: document,
                  ),
                ),
              )
          : null,
      child: Row(
        children: [
          Icon(
            document.isPdf
                ? Icons.picture_as_pdf_outlined
                : Icons.image_outlined,
            color: AppColors.primary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(document.typeLabel, style: textTheme.titleSmall),
                Text(
                  '${document.fileName} · ${document.sizeLabel}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall
                      ?.copyWith(color: AppColors.textSecondary),
                ),
                if (!canOpen)
                  Text(
                    document.isPdf
                        ? 'PDF à consulter depuis un ordinateur'
                        : 'Fichier à consulter depuis un ordinateur',
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.pendingFg,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ),
          if (canOpen)
            const Icon(
              Icons.open_in_full_rounded,
              size: 18,
              color: AppColors.textSecondary,
            ),
        ],
      ),
    );
  }
}
