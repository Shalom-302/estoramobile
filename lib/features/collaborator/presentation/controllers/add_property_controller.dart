import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../properties/domain/entities/property.dart';
import '../../domain/entities/property_draft.dart';
import '../../domain/usecases/collaborator_usecases.dart';
import '../providers/collaborator_providers.dart';
import 'dashboard_controller.dart';

/// Où en est l'envoi d'un fichier.
enum UploadStatus { waiting, uploading, done, failed }

/// Suivi de l'envoi d'UN fichier (photo ou justificatif).
class FileUpload extends Equatable {
  const FileUpload({
    this.status = UploadStatus.waiting,
    this.progress = 0,
    this.error,
  });

  final UploadStatus status;

  /// Fraction envoyée, de 0 à 1.
  final double progress;

  /// Raison de l'échec, affichable telle quelle.
  final String? error;

  @override
  List<Object?> get props => [status, progress, error];
}

/// État du formulaire guidé d'ajout de bien (5 étapes), puis de l'envoi.
///
/// La soumission se fait en DEUX temps :
/// 1. le bien est créé sur le serveur ([created] devient non nul) ;
/// 2. chaque fichier est envoyé, avec son propre suivi dans [uploads].
///
/// Si un fichier échoue, rien n'est perdu : le bien existe déjà, les
/// fichiers envoyés le restent, et l'utilisateur réessaie les autres.
class AddPropertyState extends Equatable {
  const AddPropertyState({
    this.step = 0,
    this.kind,
    this.title = '',
    this.description = '',
    this.commune,
    this.quartier = '',
    this.price = 0,
    this.areaM2 = 0,
    this.bedrooms,
    this.bathrooms,
    this.documentType,
    this.photos = const [],
    this.documents = const [],
    this.uploads = const {},
    this.isSubmitting = false,
    this.errorMessage,
    this.created,
    this.submitted,
  });

  /// Nombre d'étapes : Type, Localisation, Photos, Justificatifs,
  /// Récapitulatif.
  static const int stepCount = 5;

  final int step;
  final PropertyKind? kind;
  final String title;
  final String description;
  final String? commune;
  final String quartier;
  final int price;
  final int areaM2;
  final int? bedrooms;
  final int? bathrooms;
  final DocumentType? documentType;
  final List<PickedPhoto> photos;
  final List<PickedDocument> documents;

  /// Suivi des envois, par clé de fichier ([PickedFile.key]).
  final Map<String, FileUpload> uploads;
  final bool isSubmitting;
  final String? errorMessage;

  /// Le bien créé sur le serveur. Non nul = la fiche existe, on en est à
  /// l'envoi des fichiers (le formulaire n'est plus modifiable).
  final Property? created;

  /// Non nul = tout est terminé (écran de confirmation).
  final Property? submitted;

  /// Prix au m², recalculé à chaque frappe.
  int get pricePerM2 => areaM2 > 0 ? (price / areaM2).round() : 0;

  bool get isLastStep => step == stepCount - 1;

  /// Tous les fichiers à envoyer : photos d'abord, puis justificatifs.
  List<PickedFile> get files => [...photos, ...documents];

  FileUpload uploadOf(PickedFile file) => uploads[file.key] ?? const FileUpload();

  /// Fichiers dont l'envoi a échoué.
  List<PickedFile> get failedFiles => [
        for (final file in files)
          if (uploadOf(file).status == UploadStatus.failed) file,
      ];

  int get uploadedCount => files
      .where((file) => uploadOf(file).status == UploadStatus.done)
      .length;

  /// Contrôle l'étape courante. Renvoie le message à afficher, ou `null`
  /// si l'utilisateur peut continuer.
  String? validateCurrentStep() {
    switch (step) {
      case 0:
        if (kind == null) return 'Choisissez le type de bien.';
        if (title.trim().length < CreatePropertyUseCase.minTitleLength) {
          return 'Donnez un titre à l\'annonce '
              '(${CreatePropertyUseCase.minTitleLength} caractères minimum).';
        }
        return null;
      case 1:
        if (commune == null) return 'Choisissez la commune.';
        if (quartier.trim().isEmpty) return 'Indiquez le quartier.';
        if (areaM2 <= 0) return 'Indiquez la superficie en m².';
        if (price <= 0) return 'Indiquez le prix en FCFA.';
        return null;
      case 2:
        // Les photos sont recommandées mais facultatives : on peut
        // continuer sans, et les ajouter plus tard.
        return null;
      case 3:
        if (documentType == null) return 'Choisissez le type de document foncier.';
        // `titre` = le scan du document foncier lui-même (obligatoire).
        if (!documents.any((d) => d.docType == 'titre')) {
          return 'Ajoutez le scan ou la photo du document foncier.';
        }
        return null;
      default:
        return null;
    }
  }

  AddPropertyState copyWith({
    int? step,
    PropertyKind? kind,
    String? title,
    String? description,
    String? commune,
    String? quartier,
    int? price,
    int? areaM2,
    int? bedrooms,
    bool clearBedrooms = false,
    int? bathrooms,
    bool clearBathrooms = false,
    DocumentType? documentType,
    List<PickedPhoto>? photos,
    List<PickedDocument>? documents,
    Map<String, FileUpload>? uploads,
    bool? isSubmitting,
    String? errorMessage,
    bool clearError = false,
    Property? created,
    Property? submitted,
  }) {
    return AddPropertyState(
      step: step ?? this.step,
      kind: kind ?? this.kind,
      title: title ?? this.title,
      description: description ?? this.description,
      commune: commune ?? this.commune,
      quartier: quartier ?? this.quartier,
      price: price ?? this.price,
      areaM2: areaM2 ?? this.areaM2,
      bedrooms: clearBedrooms ? null : (bedrooms ?? this.bedrooms),
      bathrooms: clearBathrooms ? null : (bathrooms ?? this.bathrooms),
      documentType: documentType ?? this.documentType,
      photos: photos ?? this.photos,
      documents: documents ?? this.documents,
      uploads: uploads ?? this.uploads,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      created: created ?? this.created,
      submitted: submitted ?? this.submitted,
    );
  }

  @override
  List<Object?> get props => [
        step,
        kind,
        title,
        description,
        commune,
        quartier,
        price,
        areaM2,
        bedrooms,
        bathrooms,
        documentType,
        photos,
        documents,
        uploads,
        isSubmitting,
        errorMessage,
        created,
        submitted,
      ];
}

/// Contrôleur du formulaire d'ajout.
///
/// `AutoDisposeNotifier` : l'état est détruit quand on quitte l'écran, donc
/// chaque nouvelle ouverture repart d'un formulaire vide.
class AddPropertyController extends AutoDisposeNotifier<AddPropertyState> {
  /// Faux dès que l'écran est fermé : un envoi en cours ne doit plus
  /// toucher à un état détruit.
  bool _alive = true;

  @override
  AddPropertyState build() {
    ref.onDispose(() => _alive = false);
    return const AddPropertyState();
  }

  // --- Saisie ---
  void setKind(PropertyKind kind) => state = state.copyWith(
        kind: kind,
        clearBedrooms: kind == PropertyKind.terrain,
        clearBathrooms: kind == PropertyKind.terrain,
        clearError: true,
      );

  void setTitle(String v) => state = state.copyWith(title: v, clearError: true);

  void setDescription(String v) => state = state.copyWith(description: v);

  void setCommune(String? v) =>
      state = state.copyWith(commune: v, clearError: true);

  void setQuartier(String v) =>
      state = state.copyWith(quartier: v, clearError: true);

  void setPrice(int v) => state = state.copyWith(price: v, clearError: true);

  void setArea(int v) => state = state.copyWith(areaM2: v, clearError: true);

  void setBedrooms(int? v) => state = v == null
      ? state.copyWith(clearBedrooms: true)
      : state.copyWith(bedrooms: v);

  void setBathrooms(int? v) => state = v == null
      ? state.copyWith(clearBathrooms: true)
      : state.copyWith(bathrooms: v);

  void setDocumentType(DocumentType v) =>
      state = state.copyWith(documentType: v, clearError: true);

  /// Ajoute des photos en écartant les doublons, les fichiers trop lourds
  /// et ce qui dépasse le maximum. Renvoie un message s'il y a eu des
  /// refus (à afficher), sinon `null`.
  String? addPhotos(List<PickedPhoto> picked) {
    final photos = [...state.photos];
    var tooLarge = 0;
    var overflow = 0;
    for (final photo in picked) {
      if (photos.any((p) => p.key == photo.key)) continue;
      if (photo.isTooLarge) {
        tooLarge++;
      } else if (photos.length >= PickedPhoto.maxCount) {
        overflow++;
      } else {
        photos.add(photo);
      }
    }
    state = state.copyWith(photos: photos, clearError: true);

    final messages = [
      if (tooLarge > 0)
        '$tooLarge photo(s) de plus de 10 Mo n\'ont pas été ajoutées.',
      if (overflow > 0) '${PickedPhoto.maxCount} photos maximum par bien.',
    ];
    return messages.isEmpty ? null : messages.join(' ');
  }

  void removePhoto(PickedPhoto photo) {
    state = state.copyWith(
      photos: state.photos.where((p) => p.key != photo.key).toList(),
    );
  }

  /// Ajoute (ou remplace) le justificatif d'un type donné.
  void addDocument(PickedDocument document) {
    state = state.copyWith(
      documents: [
        ...state.documents.where((d) => d.docType != document.docType),
        document,
      ],
      clearError: true,
    );
  }

  void removeDocument(String docType) {
    state = state.copyWith(
      documents: state.documents.where((d) => d.docType != docType).toList(),
    );
  }

  // --- Navigation entre étapes ---

  /// Passe à l'étape suivante si l'étape courante est valide.
  void next() {
    final error = state.validateCurrentStep();
    if (error != null) {
      state = state.copyWith(errorMessage: error);
      return;
    }
    if (!state.isLastStep) {
      state = state.copyWith(step: state.step + 1, clearError: true);
    }
  }

  void previous() {
    if (state.step > 0) {
      state = state.copyWith(step: state.step - 1, clearError: true);
    }
  }

  // --- Soumission ---

  /// Crée le bien (une seule fois), puis envoie les fichiers.
  ///
  /// Peut être rappelée sans risque après un échec : la création n'est
  /// pas rejouée, et seuls les fichiers non envoyés repartent.
  Future<void> submit() async {
    if (state.isSubmitting) return;
    state = state.copyWith(isSubmitting: true, clearError: true);

    // 1. Création de la fiche (sautée si elle existe déjà).
    var property = state.created;
    if (property == null) {
      final result = await ref.read(createPropertyUseCaseProvider).call(
            PropertyDraft(
              title: state.title.trim(),
              description: state.description.trim(),
              kind: state.kind!,
              price: state.price,
              areaM2: state.areaM2,
              commune: state.commune!,
              quartier: state.quartier.trim(),
              bedrooms: state.bedrooms,
              bathrooms: state.bathrooms,
              documentType: state.documentType!,
            ),
          );
      if (!_alive) return;

      property = result.toNullable();
      if (property == null) {
        // Échec : le formulaire reste intact, l'utilisateur peut réessayer.
        state = state.copyWith(
          isSubmitting: false,
          errorMessage: result.getLeft().toNullable()?.message,
        );
        return;
      }
      state = state.copyWith(created: property);
      // Le tableau de bord doit montrer le nouveau bien « En vérification ».
      ref.invalidate(dashboardControllerProvider);
    }

    // 2. Envoi des fichiers, un par un (plus fiable sur réseau mobile).
    for (final file in state.files) {
      if (state.uploadOf(file).status == UploadStatus.done) continue;
      _setUpload(file, const FileUpload(status: UploadStatus.uploading));

      final result = await ref.read(uploadPropertyFileUseCaseProvider).call(
            UploadFileParams(
              propertyId: property.id,
              file: file,
              propertyDocumentType: state.documentType!,
              onProgress: (fraction) {
                if (!_alive) return;
                _setUpload(
                  file,
                  FileUpload(status: UploadStatus.uploading, progress: fraction),
                );
              },
            ),
          );
      if (!_alive) return;

      _setUpload(
        file,
        result.match(
          (failure) =>
              FileUpload(status: UploadStatus.failed, error: failure.message),
          (_) => const FileUpload(status: UploadStatus.done, progress: 1),
        ),
      );
    }

    // 3. Bilan.
    final failed = state.failedFiles.length;
    if (failed == 0) {
      state = state.copyWith(isSubmitting: false, submitted: property);
    } else {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: failed == 1
            ? 'Un fichier n\'a pas pu être envoyé. Votre bien est '
                'enregistré : réessayez l\'envoi.'
            : '$failed fichiers n\'ont pas pu être envoyés. Votre bien est '
                'enregistré : réessayez l\'envoi.',
      );
    }
    ref.invalidate(dashboardControllerProvider);
  }

  /// Termine malgré des envois en échec : le bien est déjà enregistré, les
  /// fichiers manquants pourront être transmis à l'équipe EstoraCI.
  void finishWithoutFailedFiles() {
    final property = state.created;
    if (property == null || state.isSubmitting) return;
    state = state.copyWith(submitted: property, clearError: true);
  }

  void _setUpload(PickedFile file, FileUpload upload) {
    state = state.copyWith(uploads: {...state.uploads, file.key: upload});
  }
}

final addPropertyControllerProvider =
    NotifierProvider.autoDispose<AddPropertyController, AddPropertyState>(
  AddPropertyController.new,
);
