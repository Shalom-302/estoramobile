import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_theme.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/formatters.dart';
import '../../../properties/domain/entities/property.dart';
import '../../domain/entities/property_draft.dart';
import '../controllers/add_property_controller.dart';

/// Formulaire guidé d'ajout de bien, en 5 étapes :
/// Type → Localisation et caractéristiques → Photos → Justificatifs →
/// Récapitulatif.
///
/// À la soumission, le bien est créé puis les fichiers sont envoyés un par
/// un : l'écran montre l'avancement de chaque envoi et permet de réessayer
/// ceux qui ont échoué, sans jamais perdre la saisie.
///
/// L'écran ne garde que les contrôleurs de champs texte ; toute la logique
/// (validation par étape, navigation, soumission) vit dans
/// [AddPropertyController].
class AddPropertyScreen extends ConsumerStatefulWidget {
  const AddPropertyScreen({super.key});

  @override
  ConsumerState<AddPropertyScreen> createState() => _AddPropertyScreenState();
}

class _AddPropertyScreenState extends ConsumerState<AddPropertyScreen> {
  static const _stepTitles = [
    'Type de bien',
    'Localisation et caractéristiques',
    'Photos du bien',
    'Justificatifs',
    'Récapitulatif',
  ];

  final _title = TextEditingController();
  final _description = TextEditingController();
  final _quartier = TextEditingController();
  final _area = TextEditingController();
  final _price = TextEditingController();
  final _bedrooms = TextEditingController();
  final _bathrooms = TextEditingController();

  @override
  void dispose() {
    for (final c in [
      _title,
      _description,
      _quartier,
      _area,
      _price,
      _bedrooms,
      _bathrooms,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  AddPropertyController get _ctrl =>
      ref.read(addPropertyControllerProvider.notifier);

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// Message commun quand le sélecteur de fichiers ne s'ouvre pas
  /// (autorisation refusée, aucun gestionnaire de fichiers…). La saisie
  /// n'est pas touchée : l'utilisateur peut réessayer ou continuer.
  void _showPickerError() {
    _showMessage(
      'Impossible d\'ouvrir vos fichiers. Autorisez l\'accès aux photos et '
      'fichiers dans les réglages du téléphone, puis réessayez. Vous pouvez '
      'aussi continuer sans.',
    );
  }

  /// Ouvre le sélecteur du téléphone pour choisir une ou plusieurs photos.
  ///
  /// Le sélecteur système d'Android ne demande aucune autorisation
  /// particulière ; on protège quand même l'appel, car il peut échouer.
  Future<void> _pickPhotos() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: PickedPhoto.allowedExtensions,
        allowMultiple: true,
      );
      // `null` = l'utilisateur a refermé le sélecteur : rien à faire.
      if (result == null || result.files.isEmpty) return;
      final warning = _ctrl.addPhotos([
        for (final file in result.files)
          PickedPhoto(
            fileName: file.name,
            path: file.path,
            sizeBytes: file.size,
          ),
      ]);
      if (warning != null) _showMessage(warning);
    } catch (_) {
      _showPickerError();
    }
  }

  /// Ouvre le sélecteur de fichiers pour un type de justificatif.
  Future<void> _pickDocument(String docType) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: PickedDocument.allowedExtensions,
      );
      if (result == null || result.files.isEmpty) return;
      final file = result.files.first;
      final document = PickedDocument(
        docType: docType,
        fileName: file.name,
        path: file.path,
        sizeBytes: file.size,
      );
      if (document.isTooLarge) {
        _showMessage('Fichier trop volumineux (10 Mo maximum).');
        return;
      }
      _ctrl.addDocument(document);
    } catch (_) {
      _showPickerError();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(addPropertyControllerProvider);

    if (state.submitted != null) {
      return _SuccessView(
        property: state.submitted!,
        missingFiles: state.failedFiles.length,
      );
    }

    // Le bien est créé : on est dans la phase d'envoi des fichiers.
    if (state.created != null) {
      return _UploadView(
        state: state,
        onRetry: _ctrl.submit,
        onFinish: _ctrl.finishWithoutFailedFiles,
      );
    }

    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ajouter un bien'),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          tooltip: 'Fermer',
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
      body: Column(
        children: [
          // --- Indicateur d'étapes ---
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    for (var i = 0; i < AddPropertyState.stepCount; i++)
                      Expanded(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          height: 6,
                          margin: EdgeInsets.only(
                            right: i == AddPropertyState.stepCount - 1 ? 0 : 6,
                          ),
                          decoration: BoxDecoration(
                            color: i <= state.step
                                ? AppColors.primary
                                : AppColors.border,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'Étape ${state.step + 1} sur ${AddPropertyState.stepCount}',
                  style: textTheme.bodySmall,
                ),
                Text(_stepTitles[state.step], style: textTheme.titleLarge),
              ],
            ),
          ),
          // --- Contenu de l'étape ---
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: KeyedSubtree(
                  key: ValueKey(state.step),
                  child: switch (state.step) {
                    0 => _buildTypeStep(state),
                    1 => _buildLocationStep(state),
                    2 => _buildPhotosStep(state),
                    3 => _buildDocumentsStep(state),
                    _ => _buildSummaryStep(state),
                  },
                ),
              ),
            ),
          ),
          // --- Erreur + actions ---
          Container(
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (state.errorMessage != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          children: [
                            const Icon(Icons.error_outline_rounded,
                                color: AppColors.error, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                state.errorMessage!,
                                style: const TextStyle(color: AppColors.error),
                              ),
                            ),
                          ],
                        ),
                      ),
                    Row(
                      children: [
                        if (state.step > 0) ...[
                          Expanded(
                            child: OutlinedButton(
                              onPressed:
                                  state.isSubmitting ? null : _ctrl.previous,
                              child: const Text('Retour'),
                            ),
                          ),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          flex: 2,
                          child: FilledButton(
                            onPressed: state.isSubmitting
                                ? null
                                : (state.isLastStep ? _ctrl.submit : _ctrl.next),
                            child: state.isSubmitting
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(
                                    state.isLastStep
                                        ? 'Soumettre pour vérification'
                                        : 'Continuer',
                                  ),
                          ),
                        ),
                      ],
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

  // -------------------------------------------------------------------------
  // Étape 1 : type de bien + titre
  // -------------------------------------------------------------------------
  Widget _buildTypeStep(AddPropertyState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: _ChoiceCard(
                icon: Icons.landscape_outlined,
                label: 'Terrain',
                selected: state.kind == PropertyKind.terrain,
                onTap: () => _ctrl.setKind(PropertyKind.terrain),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _ChoiceCard(
                icon: Icons.home_outlined,
                label: 'Maison',
                selected: state.kind == PropertyKind.maison,
                onTap: () => _ctrl.setKind(PropertyKind.maison),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        TextField(
          controller: _title,
          onChanged: _ctrl.setTitle,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(
            labelText: 'Titre de l\'annonce',
            hintText: 'Ex. Terrain 600 m² prêt à bâtir',
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _description,
          onChanged: _ctrl.setDescription,
          minLines: 3,
          maxLines: 5,
          decoration: const InputDecoration(
            labelText: 'Description (facultatif)',
            hintText: 'Accès, viabilisation, environnement…',
            alignLabelWithHint: true,
          ),
        ),
      ],
    );
  }

  // -------------------------------------------------------------------------
  // Étape 2 : localisation, superficie, prix (FCFA/m² calculé en direct)
  // -------------------------------------------------------------------------
  Widget _buildLocationStep(AddPropertyState state) {
    final digitsOnly = [FilteringTextInputFormatter.digitsOnly];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<String>(
          value: state.commune,
          decoration: const InputDecoration(labelText: 'Commune'),
          items: [
            for (final commune in AppConstants.communes)
              DropdownMenuItem(value: commune, child: Text(commune)),
          ],
          onChanged: _ctrl.setCommune,
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _quartier,
          onChanged: _ctrl.setQuartier,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(
            labelText: 'Quartier',
            hintText: 'Ex. Féh Kessé',
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _area,
          onChanged: (v) => _ctrl.setArea(int.tryParse(v) ?? 0),
          keyboardType: TextInputType.number,
          inputFormatters: digitsOnly,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(
            labelText: 'Superficie',
            suffixText: 'm²',
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _price,
          onChanged: (v) => _ctrl.setPrice(int.tryParse(v) ?? 0),
          keyboardType: TextInputType.number,
          inputFormatters: digitsOnly,
          decoration: InputDecoration(
            labelText: 'Prix de vente',
            suffixText: 'FCFA',
            // Rappel lisible du montant saisi, avec séparateurs.
            helperText: state.price > 0 ? Formatters.fcfa(state.price) : null,
          ),
        ),
        if (state.kind == PropertyKind.maison) ...[
          const SizedBox(height: 14),
          TextField(
            controller: _bedrooms,
            onChanged: (v) => _ctrl.setBedrooms(int.tryParse(v)),
            keyboardType: TextInputType.number,
            inputFormatters: digitsOnly,
            decoration: const InputDecoration(labelText: 'Nombre de chambres'),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _bathrooms,
            onChanged: (v) => _ctrl.setBathrooms(int.tryParse(v)),
            keyboardType: TextInputType.number,
            inputFormatters: digitsOnly,
            decoration: const InputDecoration(
              labelText: 'Salles d\'eau (facultatif)',
            ),
          ),
        ],
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.acdBg,
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: Row(
            children: [
              const Icon(Icons.calculate_outlined, color: AppColors.acdFg),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Prix au m²',
                  style: TextStyle(color: AppColors.acdFg),
                ),
              ),
              Text(
                state.pricePerM2 > 0
                    ? Formatters.fcfaPerM2(state.pricePerM2)
                    : 'Saisissez prix et superficie',
                style: AppTheme.display(size: 14, color: AppColors.acdFg),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // -------------------------------------------------------------------------
  // Étape 3 : photos du bien (facultatives, montrées aux acheteurs)
  // -------------------------------------------------------------------------
  Widget _buildPhotosStep(AddPropertyState state) {
    final textTheme = Theme.of(context).textTheme;
    final count = state.photos.length;
    final full = count >= PickedPhoto.maxCount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Les annonces avec photos reçoivent plus de demandes de visite. '
          'JPG, PNG ou WEBP, 10 Mo maximum par photo.',
          style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 14),
        OutlinedButton.icon(
          onPressed: full ? null : _pickPhotos,
          icon: const Icon(Icons.add_photo_alternate_outlined),
          label: Text(count == 0 ? 'Ajouter des photos' : 'Ajouter d\'autres photos'),
        ),
        const SizedBox(height: 6),
        Text(
          '$count sur ${PickedPhoto.maxCount} photos. La première sert de '
          'photo principale.',
          style: textTheme.bodySmall,
        ),
        const SizedBox(height: 12),
        if (count == 0)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: AppColors.border),
            ),
            child: Text(
              'Aucune photo pour l\'instant. Vous pouvez continuer sans : '
              'l\'annonce affichera une illustration.',
              style: textTheme.bodyMedium,
            ),
          )
        else
          for (final photo in state.photos)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 6, 4, 6),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.image_outlined, color: AppColors.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        photo.fileName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      onPressed: () => _ctrl.removePhoto(photo),
                      tooltip: 'Retirer ${photo.fileName}',
                      icon: const Icon(Icons.delete_outline_rounded),
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }

  // -------------------------------------------------------------------------
  // Étape 4 : type de document foncier + justificatifs
  // -------------------------------------------------------------------------
  Widget _buildDocumentsStep(AddPropertyState state) {
    final textTheme = Theme.of(context).textTheme;
    final mainDocLabel = state.documentType?.shortLabel ?? 'Document foncier';

    // (type technique, libellé, obligatoire)
    final rows = <(String, String, bool)>[
      ('titre', '$mainDocLabel (scan ou photo)', true),
      ('plan', 'Plan ou extrait topographique', false),
      ('piece_identite', 'Pièce d\'identité du vendeur', false),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Document foncier du bien', style: textTheme.labelLarge),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final type in DocumentType.values)
              ChoiceChip(
                label: Text(type.shortLabel),
                selected: state.documentType == type,
                onSelected: (_) => _ctrl.setDocumentType(type),
              ),
          ],
        ),
        const SizedBox(height: 18),
        Text('Justificatifs', style: textTheme.labelLarge),
        const SizedBox(height: 4),
        Text(
          'PDF, JPG ou PNG. Ils servent uniquement à la vérification et ne '
          'sont pas montrés aux acheteurs.',
          style: textTheme.bodySmall,
        ),
        const SizedBox(height: 10),
        for (final (docType, label, required) in rows)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _DocumentRow(
              label: required ? '$label · obligatoire' : label,
              picked: state.documents
                  .where((d) => d.docType == docType)
                  .firstOrNull,
              onPick: () => _pickDocument(docType),
              onRemove: () => _ctrl.removeDocument(docType),
            ),
          ),
      ],
    );
  }

  // -------------------------------------------------------------------------
  // Étape 5 : récapitulatif avant envoi
  // -------------------------------------------------------------------------
  Widget _buildSummaryStep(AddPropertyState state) {
    final lines = <(String, String)>[
      ('Type', state.kind?.label ?? ''),
      ('Titre', state.title.trim()),
      ('Localisation', '${state.quartier.trim()}, ${state.commune ?? ''}'),
      ('Superficie', Formatters.area(state.areaM2)),
      ('Prix', Formatters.fcfa(state.price)),
      ('Prix au m²', Formatters.fcfaPerM2(state.pricePerM2)),
      if (state.bedrooms != null) ('Chambres', '${state.bedrooms}'),
      if (state.bathrooms != null) ('Salles d\'eau', '${state.bathrooms}'),
      (
        'Photos',
        state.photos.isEmpty
            ? 'Aucune (illustration)'
            : '${state.photos.length} photo(s)',
      ),
      ('Document foncier', state.documentType?.label ?? ''),
      ('Justificatifs', '${state.documents.length} fichier(s) joint(s)'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          child: Column(
            children: [
              for (final (label, value) in lines)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 124,
                        child: Text(
                          label,
                          style: const TextStyle(color: AppColors.textSecondary),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          value,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'Après l\'envoi, EstoraCI contrôle les justificatifs. Le bien '
          'apparaît dans Explorer une fois la vérification terminée.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

/// Grande carte de choix (Terrain / Maison).
class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 22),
          decoration: BoxDecoration(
            color: selected ? AppColors.acdBg : AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              Icon(icon, size: 34, color: AppColors.primary),
              const SizedBox(height: 8),
              Text(label, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 4),
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 20,
                color: selected ? AppColors.primary : AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Ligne d'un justificatif : état (ajouté ou non) + action.
class _DocumentRow extends StatelessWidget {
  const _DocumentRow({
    required this.label,
    required this.picked,
    required this.onPick,
    required this.onRemove,
  });

  final String label;
  final PickedDocument? picked;
  final VoidCallback onPick;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final added = picked != null;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: added ? AppColors.acdFg : AppColors.border),
      ),
      child: Row(
        children: [
          Icon(
            added ? Icons.check_circle_rounded : Icons.upload_file_rounded,
            color: added ? AppColors.acdFg : AppColors.textSecondary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
                Text(
                  added ? picked!.fileName : 'Aucun fichier',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          if (added)
            IconButton(
              onPressed: onRemove,
              tooltip: 'Retirer le fichier',
              icon: const Icon(Icons.delete_outline_rounded),
            ),
          TextButton(
            onPressed: onPick,
            child: Text(added ? 'Remplacer' : 'Ajouter'),
          ),
        ],
      ),
    );
  }
}

/// Phase d'envoi : le bien est créé, les fichiers partent un par un.
///
/// Chaque fichier a son état (en attente, en cours avec pourcentage,
/// envoyé, échec avec la raison). En cas d'échec, l'utilisateur réessaie
/// les seuls fichiers concernés ou termine sans eux.
class _UploadView extends StatelessWidget {
  const _UploadView({
    required this.state,
    required this.onRetry,
    required this.onFinish,
  });

  final AddPropertyState state;
  final VoidCallback onRetry;
  final VoidCallback onFinish;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final files = state.files;
    final failed = state.failedFiles.length;
    final busy = state.isSubmitting;

    return PopScope(
      // Pendant un envoi, le bouton retour ne ferme pas l'écran.
      canPop: !busy,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Envoi des fichiers'),
          automaticallyImplyLeading: false,
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.acdBg,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Row(
                children: [
                  const Icon(Icons.check_circle_rounded, color: AppColors.acdFg),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '« ${state.created!.title} » est enregistré. '
                      '${state.uploadedCount} fichier(s) envoyé(s) sur '
                      '${files.length}.',
                      style: const TextStyle(color: AppColors.acdFg),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            for (final file in files)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _UploadRow(file: file, upload: state.uploadOf(file)),
              ),
            if (!busy && failed > 0) ...[
              const SizedBox(height: 8),
              Semantics(
                liveRegion: true,
                child: Text(
                  state.errorMessage ?? 'Certains fichiers n\'ont pas été envoyés.',
                  style: const TextStyle(color: AppColors.error),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Vérifiez votre connexion, puis réessayez. Les fichiers déjà '
                'envoyés ne repartent pas.',
                style: textTheme.bodySmall,
              ),
            ],
          ],
        ),
        bottomNavigationBar: busy || failed == 0
            ? null
            : SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      FilledButton(
                        onPressed: onRetry,
                        child: const Text('Réessayer l\'envoi'),
                      ),
                      const SizedBox(height: 6),
                      TextButton(
                        onPressed: onFinish,
                        child: const Text('Terminer sans ces fichiers'),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}

/// Une ligne de la phase d'envoi : nom du fichier + état.
class _UploadRow extends StatelessWidget {
  const _UploadRow({required this.file, required this.upload});

  final PickedFile file;
  final FileUpload upload;

  @override
  Widget build(BuildContext context) {
    final percent = (upload.progress * 100).round();
    final (IconData icon, Color color, String label) = switch (upload.status) {
      UploadStatus.waiting => (
          Icons.schedule_rounded,
          AppColors.textSecondary,
          'En attente',
        ),
      UploadStatus.uploading => (
          Icons.cloud_upload_outlined,
          AppColors.primary,
          'Envoi en cours… $percent %',
        ),
      UploadStatus.done => (
          Icons.check_circle_rounded,
          AppColors.acdFg,
          'Envoyé',
        ),
      UploadStatus.failed => (
          Icons.error_outline_rounded,
          AppColors.error,
          upload.error ?? 'Échec de l\'envoi',
        ),
    };

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
          color: upload.status == UploadStatus.failed
              ? AppColors.error
              : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      file.fileName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    Text(
                      file is PickedPhoto ? 'Photo · $label' : 'Justificatif · $label',
                      style: TextStyle(color: color, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (upload.status == UploadStatus.uploading) ...[
            const SizedBox(height: 8),
            LinearProgressIndicator(
              // Tant que rien n'est parti, barre indéterminée.
              value: upload.progress > 0 ? upload.progress : null,
              borderRadius: BorderRadius.circular(999),
            ),
          ],
        ],
      ),
    );
  }
}

/// Écran de confirmation après soumission.
class _SuccessView extends StatelessWidget {
  const _SuccessView({required this.property, this.missingFiles = 0});

  final Property property;

  /// Nombre de fichiers que l'utilisateur a renoncé à envoyer.
  final int missingFiles;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Align(
                child: CircleAvatar(
                  radius: 38,
                  backgroundColor: AppColors.acdBg,
                  child: Icon(Icons.check_rounded,
                      color: AppColors.acdFg, size: 42),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Bien soumis pour vérification',
                textAlign: TextAlign.center,
                style: textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                '« ${property.title} » est maintenant en vérification. Vous '
                'suivez son statut dans « Mes biens ».',
                textAlign: TextAlign.center,
                style: textTheme.bodyLarge
                    ?.copyWith(color: AppColors.textSecondary),
              ),
              if (missingFiles > 0) ...[
                const SizedBox(height: 12),
                Text(
                  '$missingFiles fichier(s) n\'ont pas été envoyés. '
                  'Transmettez-les à l\'équipe EstoraCI pour ne pas retarder '
                  'la vérification.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium
                      ?.copyWith(color: AppColors.pendingFg),
                ),
              ],
              const SizedBox(height: 28),
              FilledButton(
                onPressed: () => Navigator.of(context).maybePop(),
                child: const Text('Retour au tableau de bord'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
