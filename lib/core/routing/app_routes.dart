/// Chemins (URL) centralisés de toutes les routes de l'application.
///
/// On évite d'écrire les chaînes de caractères « en dur » dans le code :
/// une faute de frappe dans une route deviendrait une erreur silencieuse.
class AppRoutes {
  const AppRoutes._();

  /// Écran de démarrage : le temps de vérifier si une session existe.
  static const String splash = '/splash';

  /// Écran d'accueil pour les visiteurs non connectés.
  static const String welcome = '/welcome';

  /// Connexion par numéro WhatsApp (numéro → code → nom).
  static const String login = '/login';

  /// Application principale (barre de navigation + 5 onglets).
  static const String home = '/home';

  /// Détail d'un bien. Le segment `:id` est l'identifiant du bien.
  static const String propertyDetail = '/properties/:id';
  static String propertyDetailOf(int id) => '/properties/$id';

  /// Formulaire guidé d'ajout de bien (collaborateur).
  static const String addProperty = '/collaborator/add-property';
}
