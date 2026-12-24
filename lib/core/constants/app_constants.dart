/// Constantes « produit » globales et stables de l'application.
///
/// Le constructeur privé `._()` empêche d'instancier la classe : on
/// l'utilise uniquement comme conteneur de constantes statiques.
class AppConstants {
  const AppConstants._();

  static const String appName = 'EstoraCI';
  static const String appTagline =
      'Terrains et maisons vérifiés en Côte d\'Ivoire.';

  /// Clés utilisées pour le stockage sécurisé (flutter_secure_storage).
  static const String accessTokenKey = 'estora_access_token';
  static const String refreshTokenKey = 'estora_refresh_token';
  static const String cachedUserKey = 'estora_cached_user';

  /// Nom du cookie dans lequel le backend lit le jeton de rafraîchissement.
  static const String refreshCookieName = 'estora_refresh_token';

  /// Indicatif appliqué aux numéros saisis sans indicatif (Côte d'Ivoire).
  static const String defaultCountryCode = '225';

  /// Nombre de chiffres du code reçu sur WhatsApp.
  static const int otpLength = 6;

  /// Taille de page par défaut pour les listes paginées.
  static const int defaultPageSize = 20;

  /// Zones proposées en raccourci dans l'écran Explorer.
  ///
  /// Le filtre compare la commune EXACTE de l'annonce : les libellés sont
  /// ceux des communes du catalogue (« Assinie-Mafia », pas « Assinie »).
  static const List<String> zones = [
    'Cocody',
    'Bingerville',
    'Assinie-Mafia',
    'Jacqueville',
  ];

  /// Communes proposées dans le formulaire d'ajout de bien.
  static const List<String> communes = [
    'Cocody',
    'Bingerville',
    'Assinie',
    'Assinie-Mafia',
    'Songon',
    'Grand-Bassam',
    'Jacqueville',
    'Bonoua',
    'Yopougon',
    'Marcory',
    'Anyama',
  ];
}
