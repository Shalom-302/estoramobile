import 'package:equatable/equatable.dart';

/// Entité métier : l'utilisateur connecté.
///
/// Le champ [roles] est central dans EstoraCI : c'est lui qui détermine si
/// l'utilisateur voit l'espace pro (publication de biens, suivi des dossiers
/// et des commissions) ou seulement le parcours acheteur.
///
/// Rôles connus du backend : `user` (acheteur), `collaborateur`,
/// `agent_terrain`, `admin`. Un compte peut en porter plusieurs.
class AuthUser extends Equatable {
  const AuthUser({
    required this.id,
    required this.phone,
    this.fullName = '',
    this.pseudo,
    this.roles = const [],
  });

  /// Identifiant numérique côté serveur.
  final int id;

  /// Numéro WhatsApp, chiffres au format international (`2250700000004`).
  final String phone;

  /// Nom complet. VIDE tant que l'utilisateur ne l'a pas renseigné
  /// (première connexion) : voir [needsProfile].
  final String fullName;

  /// Pseudo optionnel.
  final String? pseudo;

  /// Noms des rôles, tels que renvoyés dans `user.roles[].name`.
  final List<String> roles;

  // --- Getters de permission (miroir des règles du backend) ---

  bool get isAdmin => roles.contains('admin');

  bool get isFieldAgent => roles.contains('agent_terrain');

  /// Partenaire agréé (V2) : étude notariale ou géomètre-expert.
  bool get isPartner => roles.contains('notaire') || roles.contains('geometre');

  /// Apporteur d'affaires, agent terrain ou admin : accès à l'espace pro.
  bool get isCollaborator =>
      roles.contains('collaborateur') || isFieldAgent || isAdmin;

  /// Vrai tant que le nom complet n'a pas été saisi : l'app affiche alors
  /// l'étape « Votre nom complet » avant d'ouvrir l'accueil.
  bool get needsProfile => fullName.trim().isEmpty;

  /// Libellé du rôle le plus élevé, affichable tel quel.
  String get roleLabel {
    if (isAdmin) return 'Administrateur';
    if (roles.contains('notaire')) return 'Notaire partenaire';
    if (roles.contains('geometre')) return 'Géomètre partenaire';
    if (isFieldAgent) return 'Agent terrain';
    if (roles.contains('collaborateur')) return 'Collaborateur immobilier';
    return 'Acheteur';
  }

  /// Nom à afficher : le nom complet, sinon le pseudo, sinon un libellé neutre.
  String get displayName {
    if (fullName.trim().isNotEmpty) return fullName.trim();
    final p = pseudo?.trim() ?? '';
    return p.isNotEmpty ? p : 'Utilisateur EstoraCI';
  }

  /// Prénom (premier mot du nom affiché), pour les salutations.
  String get firstName => displayName.split(' ').first;

  AuthUser copyWith({String? fullName, List<String>? roles}) {
    return AuthUser(
      id: id,
      phone: phone,
      fullName: fullName ?? this.fullName,
      pseudo: pseudo,
      roles: roles ?? this.roles,
    );
  }

  @override
  List<Object?> get props => [id, phone, fullName, pseudo, roles];
}
