import 'package:equatable/equatable.dart';

import '../../../properties/domain/entities/property.dart';

/// Un fichier choisi sur l'appareil, en attente d'envoi : une PHOTO du bien
/// ou un JUSTIFICATIF foncier.
///
/// `sealed` : les deux sous-types sont connus, un `switch` peut être
/// exhaustif.
sealed class PickedFile extends Equatable {
  const PickedFile({required this.fileName, this.path, this.sizeBytes});

  /// Taille maximale acceptée par le serveur : 10 Mo.
  static const int maxBytes = 10 * 1024 * 1024;

  final String fileName;

  /// Chemin local du fichier (absent sur le web).
  final String? path;

  /// Taille en octets, si le sélecteur l'a fournie.
  final int? sizeBytes;

  /// Clé stable qui identifie ce fichier dans le suivi des envois.
  String get key;

  bool get isTooLarge => (sizeBytes ?? 0) > maxBytes;
}

/// Une photo du bien (JPG, PNG ou WEBP).
class PickedPhoto extends PickedFile {
  const PickedPhoto({required super.fileName, super.path, super.sizeBytes});

  static const allowedExtensions = ['jpg', 'jpeg', 'png', 'webp'];

  /// Nombre maximal de photos par bien (règle du serveur).
  static const int maxCount = 12;

  @override
  String get key => 'photo:${path ?? fileName}';

  @override
  List<Object?> get props => [fileName, path, sizeBytes];
}

/// Un justificatif (PDF ou image), montré uniquement à l'équipe EstoraCI.
class PickedDocument extends PickedFile {
  const PickedDocument({
    required this.docType,
    required super.fileName,
    super.path,
    super.sizeBytes,
  });

  static const allowedExtensions = ['pdf', 'jpg', 'jpeg', 'png'];

  /// Emplacement dans le formulaire : `titre` (le document foncier
  /// lui-même, obligatoire), `plan` ou `piece_identite`.
  final String docType;

  /// Valeur `doc_type` attendue par l'API : le type de document foncier du
  /// bien pour le titre, `plan` ou `piece_identite` pour les pièces annexes.
  String apiDocType(DocumentType propertyDocumentType) => switch (docType) {
        'titre' => propertyDocumentType.apiValue,
        'plan' => 'plan',
        'piece_identite' => 'piece_identite',
        _ => 'autre',
      };

  @override
  String get key => 'doc:$docType';

  @override
  List<Object?> get props => [docType, fileName, path, sizeBytes];
}

/// Les données saisies dans le formulaire d'ajout, prêtes à être soumises
/// (`CreatePropertyParam`). Les fichiers sont envoyés ensuite, un par un.
class PropertyDraft extends Equatable {
  const PropertyDraft({
    required this.title,
    required this.description,
    required this.kind,
    required this.price,
    required this.areaM2,
    required this.commune,
    required this.quartier,
    required this.documentType,
    this.bedrooms,
    this.bathrooms,
    this.features = const [],
  });

  final String title;
  final String description;
  final PropertyKind kind;
  final int price;
  final int areaM2;
  final String commune;
  final String quartier;
  final int? bedrooms;
  final int? bathrooms;
  final DocumentType documentType;
  final List<String> features;

  @override
  List<Object?> get props => [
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
        features,
      ];
}
