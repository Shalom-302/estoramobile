/// Configuration d'environnement de l'application.
///
/// Centralise tout ce qui change entre développement, pré-production et
/// production : URL du backend, activation des données simulées, etc.
enum Environment { dev, staging, prod }

class AppEnvironment {
  const AppEnvironment._();

  /// Environnement courant.
  /// - [Environment.dev]     : backend local (émulateur Android → `10.0.2.2`).
  /// - [Environment.staging] : backend de pré-production (À CONFIGURER).
  /// - [Environment.prod]    : backend de production (À CONFIGURER).
  static const Environment current = Environment.dev;

  /// Si `true`, les *datasources* distantes renvoient des données simulées
  /// en mémoire : l'application tourne SANS backend. À passer à `false`
  /// dès que l'API FastAPI (`estorabackend`) est démarrée.
  ///
  /// Surchargeable au build, sans toucher au code :
  /// `--dart-define=USE_MOCK=false`.
  static const bool useMockData =
      bool.fromEnvironment('USE_MOCK', defaultValue: true);

  /// URL d'API imposée au build (prioritaire sur [current]) :
  /// `--dart-define=API_BASE_URL=https://mon-domaine/api/v1`.
  /// C'est la voie utilisée pour l'APK de release.
  static const String _apiBaseUrlOverride =
      String.fromEnvironment('API_BASE_URL');

  /// URL de base du backend FastAPI selon l'environnement.
  ///
  /// Sur l'émulateur Android, `10.0.2.2` est l'alias du `localhost` de la
  /// machine de développement. Le backend EstoraCI est exposé sur le port
  /// **8003** de l'hôte (voir `estorabackend/docker-compose.yml`).
  static String get apiBaseUrl {
    if (_apiBaseUrlOverride.isNotEmpty) return _apiBaseUrlOverride;
    switch (current) {
      case Environment.dev:
        return 'http://10.0.2.2:8003/api/v1';
      case Environment.staging:
        return 'https://estora.kortex.sbs/api/v1';
      case Environment.prod:
        // Backend déployé sur Dokploy (image GHCR de la branche `prod`).
        return 'https://estora.kortex.sbs/api/v1';
    }
  }

  /// ORIGINE du backend (schéma + hôte + port, sans `/api/v1`).
  ///
  /// Les photos des biens arrivent sous forme de chemins absolus
  /// (`/api/v1/media/properties/3/ab12.jpg`) : on les préfixe par l'origine,
  /// PAS par [apiBaseUrl] (sinon `/api/v1` serait doublé).
  static String get apiOrigin => originOf(apiBaseUrl);

  /// Extrait l'origine d'une URL : `https://hote:port/chemin` → `https://hote:port`.
  static String originOf(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) return url;
    return uri.hasPort
        ? '${uri.scheme}://${uri.host}:${uri.port}'
        : '${uri.scheme}://${uri.host}';
  }

  /// Transforme un chemin de média renvoyé par l'API en URL complète.
  /// Une URL déjà absolue (`http…`) est renvoyée telle quelle.
  static String mediaUrl(String path) {
    if (path.startsWith('http://') || path.startsWith('https://')) return path;
    return '$apiOrigin${path.startsWith('/') ? '' : '/'}$path';
  }

  /// Délais d'attente des requêtes HTTP.
  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 20);

  /// Envoi de fichiers (photos, justificatifs) : réseau mobile parfois lent.
  static const Duration uploadTimeout = Duration(seconds: 90);
}
