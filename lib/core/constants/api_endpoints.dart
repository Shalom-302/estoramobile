/// Chemins relatifs des endpoints du backend EstoraCI (FastAPI).
///
/// Ces chemins ne contiennent PAS l'URL de base : celle-ci est ajoutée
/// automatiquement par Dio via `AppEnvironment.apiBaseUrl` (qui inclut déjà
/// le préfixe `/api/v1`). Tous les identifiants sont des ENTIERS.
class ApiEndpoints {
  const ApiEndpoints._();

  // --- Authentification : numéro WhatsApp + code à usage unique ---
  static const String requestOtp = '/auth/whatsapp/request-otp';
  static const String verifyOtp = '/auth/whatsapp/verify-otp';
  static const String refreshToken = '/auth/refresh';
  static const String currentUser = '/auth/me';
  static const String logout = '/auth/logout';

  // --- Biens (terrains et maisons) ---
  static const String properties = '/properties';
  static String property(int id) => '/properties/$id';
  static String propertyPhotos(int id) => '/properties/$id/photos';
  static String propertyDocuments(int id) => '/properties/$id/documents';
  static String propertyFavorite(int id) => '/properties/$id/favorite';
  static String propertyReport(int id) => '/properties/$id/report';

  // --- Visites (physiques ou vidéo WhatsApp) ---
  static const String visits = '/visits';
  static String visitStatus(int id) => '/visits/$id/status';

  // --- Espace collaborateur ---
  static const String collaboratorJoin = '/collaborator/join';
  static const String collaboratorDashboard = '/collaborator/dashboard';
  static const String collaboratorProperties = '/collaborator/properties';
  static const String collaboratorDossiers = '/collaborator/dossiers';
  static String collaboratorDossierStage(int id) =>
      '/collaborator/dossiers/$id/stage';
  static const String collaboratorPlans = '/collaborator/plans';
  static const String collaboratorSubscriptions = '/collaborator/subscriptions';

  // --- Back-office (rôle `admin` uniquement) ---
  static const String adminPendingProperties = '/backoffice/properties/pending';
  static String adminVerification(int id) =>
      '/backoffice/properties/$id/verification';
  static String propertyDocumentDownload(int propertyId, int documentId) =>
      '/properties/$propertyId/documents/$documentId/download';
  static const String adminSubscriptions = '/backoffice/subscriptions';
  static String adminSubscriptionActivate(int id) =>
      '/backoffice/subscriptions/$id/activate';
  static String adminSubscriptionCancel(int id) =>
      '/backoffice/subscriptions/$id/cancel';
  static const String adminReports = '/backoffice/reports';
  static String adminReport(int id) => '/backoffice/reports/$id';
  static const String adminMembers = '/backoffice/members';
  static String adminMemberRole(int id) => '/backoffice/members/$id/role';
  static String adminMemberCertification(int id) =>
      '/backoffice/members/$id/certification';
}
