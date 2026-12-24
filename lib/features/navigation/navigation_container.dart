import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../admin/presentation/screens/admin_screen.dart';
import '../auth/presentation/controllers/auth_controller.dart';
import '../collaborator/presentation/screens/become_collaborator_screen.dart';
import '../collaborator/presentation/screens/dashboard_screen.dart';
import '../profile/presentation/screens/profile_screen.dart';
import '../properties/presentation/screens/explorer_screen.dart';
import '../trust/presentation/screens/partner_screens.dart';
import '../visits/presentation/screens/visits_screen.dart';

/// Coquille de l'application connectée : 5 onglets et leur barre de
/// navigation, 6 pour un administrateur.
///
/// - L'onglet « Espace pro » dépend du rôle : tableau de bord pour un
///   collaborateur, écran d'explication pour un acheteur.
/// - L'onglet « Admin » (back-office) n'existe que pour le rôle `admin`.
///   Avec 6 onglets, « Espace pro » est abrégé en « Pro » pour tenir sur un
///   petit écran.
class NavigationContainer extends ConsumerStatefulWidget {
  const NavigationContainer({super.key});

  @override
  ConsumerState<NavigationContainer> createState() =>
      _NavigationContainerState();
}

class _NavigationContainerState extends ConsumerState<NavigationContainer> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).user;
    final isCollaborator = user?.isCollaborator ?? false;
    final isAdmin = user?.isAdmin ?? false;
    // V2 : un partenaire agréé voit ses missions à la place de l'espace pro.
    final isPartner = user?.isPartner ?? false;

    final screens = <Widget>[
      const ExplorerScreen(), // 0
      const ExplorerScreen(favoritesOnly: true), // 1
      const VisitsScreen(), // 2
      isPartner
          ? const PartnerHomeScreen()
          : isCollaborator
              ? const DashboardScreen()
              : const BecomeCollaboratorScreen(), // 3
      if (isAdmin) const AdminScreen(), // 4 (administrateur uniquement)
      const ProfileScreen(), // 4, ou 5 pour un administrateur
    ];

    // Le nombre d'onglets change avec le rôle : on reste dans les bornes.
    final selectedIndex =
        _selectedIndex < screens.length ? _selectedIndex : screens.length - 1;

    return Scaffold(
      // IndexedStack préserve l'état (position de scroll, filtres) de
      // chaque onglet quand on passe de l'un à l'autre.
      body: IndexedStack(index: selectedIndex, children: screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedIndex = index),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore_rounded),
            label: 'Explorer',
          ),
          const NavigationDestination(
            icon: Icon(Icons.favorite_border_rounded),
            selectedIcon: Icon(Icons.favorite_rounded),
            label: 'Favoris',
          ),
          const NavigationDestination(
            icon: Icon(Icons.event_available_outlined),
            selectedIcon: Icon(Icons.event_available_rounded),
            label: 'Visites',
          ),
          if (isPartner)
            const NavigationDestination(
              icon: Icon(Icons.assignment_outlined),
              selectedIcon: Icon(Icons.assignment_rounded),
              label: 'Missions',
            )
          else
            NavigationDestination(
              icon: const Icon(Icons.work_outline_rounded),
              selectedIcon: const Icon(Icons.work_rounded),
              label: isAdmin ? 'Pro' : 'Espace pro',
              tooltip: 'Espace pro',
            ),
          if (isAdmin)
            const NavigationDestination(
              icon: Icon(Icons.admin_panel_settings_outlined),
              selectedIcon: Icon(Icons.admin_panel_settings_rounded),
              label: 'Admin',
              tooltip: 'Administration',
            ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}
