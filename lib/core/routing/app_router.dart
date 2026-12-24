import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/controllers/auth_controller.dart';
import '../../features/auth/presentation/controllers/auth_state.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/splash_screen.dart';
import '../../features/auth/presentation/screens/welcome_screen.dart';
import '../../features/collaborator/presentation/screens/add_property_screen.dart';
import '../../features/navigation/navigation_container.dart';
import '../../features/properties/presentation/screens/property_detail_screen.dart';
import 'app_routes.dart';

/// Pont entre Riverpod et GoRouter.
///
/// GoRouter sait se rafraîchir quand un [Listenable] le notifie. On écoute
/// donc l'état d'authentification : à chaque changement, on appelle
/// `notifyListeners()`, ce qui force GoRouter à ré-évaluer `redirect`
/// (par exemple juste après une connexion réussie).
class _AuthRefreshNotifier extends ChangeNotifier {
  _AuthRefreshNotifier(Ref ref) {
    ref.listen(authControllerProvider, (_, __) => notifyListeners());
  }
}

/// Le routeur de l'application, exposé comme un provider.
///
/// La fonction `redirect` est le véritable « portail » de l'app : elle est
/// rejouée à chaque navigation et décide, selon le statut d'authentification,
/// où l'utilisateur a le droit d'aller.
final appRouterProvider = Provider<GoRouter>((ref) {
  final refresh = _AuthRefreshNotifier(ref);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: refresh,
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider);
      final location = state.matchedLocation;

      final onSplash = location == AppRoutes.splash;
      final onAuthFlow =
          location == AppRoutes.welcome || location == AppRoutes.login;

      // Statut encore inconnu : on reste sur le splash le temps du contrôle.
      if (auth.status == AuthStatus.unknown) {
        return onSplash ? null : AppRoutes.splash;
      }

      // Non connecté : seul le tunnel d'authentification est autorisé.
      if (auth.status == AuthStatus.unauthenticated) {
        return onAuthFlow ? null : AppRoutes.welcome;
      }

      // Connecté mais profil incomplet (premier passage) : l'écran de
      // connexion affiche l'étape « Votre nom complet », on y reste.
      if (auth.needsProfile) {
        return location == AppRoutes.login ? null : AppRoutes.login;
      }

      // Connecté : on interdit le splash et le tunnel d'auth.
      if (onSplash || onAuthFlow) return AppRoutes.home;

      // Le formulaire d'ajout est réservé aux collaborateurs.
      if (location == AppRoutes.addProperty &&
          !(auth.user?.isCollaborator ?? false)) {
        return AppRoutes.home;
      }

      // `null` = aucune redirection, on laisse passer.
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.welcome,
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => const NavigationContainer(),
      ),
      GoRoute(
        path: AppRoutes.propertyDetail,
        // L'identifiant d'un bien est un entier ; une URL invalide (-1)
        // affichera simplement l'état « bien introuvable ».
        builder: (context, state) => PropertyDetailScreen(
          propertyId: int.tryParse(state.pathParameters['id'] ?? '') ?? -1,
        ),
      ),
      GoRoute(
        path: AppRoutes.addProperty,
        builder: (context, state) => const AddPropertyScreen(),
      ),
    ],
  );
});
