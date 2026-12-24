import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_environment.dart';
import '../../../../core/config/app_theme.dart';
import '../../../../core/utils/phone.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../collaborator/presentation/controllers/dashboard_controller.dart';
import '../../../auth/data/datasources/auth_remote_data_source_mock.dart';
import '../../../properties/presentation/controllers/property_list_controller.dart';
import '../../../trust/presentation/screens/partner_screens.dart';
import '../../../visits/presentation/controllers/visits_controller.dart';

/// Onglet « Profil » : identité, rôle et déconnexion.
///
/// Pas de couche data/domain propre : l'écran lit simplement l'utilisateur
/// déjà chargé par la feature `auth`.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).user;
    final textTheme = Theme.of(context).textTheme;

    if (user == null) {
      return const Scaffold(body: SizedBox.shrink());
    }

    final initials = user.displayName
        .trim()
        .split(RegExp(r'\s+'))
        .take(2)
        .map((p) => p.isEmpty ? '' : p[0].toUpperCase())
        .join();

    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: AppColors.primary,
                  child: Text(
                    initials,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 18,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(user.displayName, style: textTheme.titleLarge),
                      const SizedBox(height: 2),
                      Text(formatPhone(user.phone), style: textTheme.bodySmall),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: user.isCollaborator
                              ? AppColors.titreFoncierBg
                              : AppColors.acdBg,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          user.roleLabel,
                          style: TextStyle(
                            color: user.isCollaborator
                                ? AppColors.titreFoncierFg
                                : AppColors.acdFg,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Seul le vendeur (collaborateur) demande des audits.
          if (user.isCollaborator && !user.isPartner) ...[
            const SizedBox(height: 12),
            Material(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.md),
              child: ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                leading: const Icon(
                  Icons.verified_outlined,
                  color: AppColors.primary,
                ),
                title: const Text('Audits de mes biens'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => MyAuditsScreen(requesterId: user.id),
                  ),
                ),
              ),
            ),
          ],
          if (AppEnvironment.useMockData) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.pendingBg,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Text(
                'Mode démonstration : les biens, visites et commissions '
                'affichés sont des exemples enregistrés dans l\'application.',
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.pendingFg,
                  fontSize: 13,
                ),
              ),
            ),
          ],
          if (AppEnvironment.useMockData) ...[
            const SizedBox(height: 16),
            Text(
              'Changer de rôle (démonstration)',
              style: textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final account in AuthRemoteDataSourceMock.demoAccounts)
                  ChoiceChip(
                    label: Text(account.roleLabel),
                    selected: account.id == user.id,
                    onSelected: (_) async {
                      await ref
                          .read(authControllerProvider.notifier)
                          .verifyOtp(
                            phone: account.phone,
                            code: AuthRemoteDataSourceMock.demoCode,
                          );
                      ref.invalidate(dashboardControllerProvider);
                      ref.invalidate(visitsControllerProvider);
                      ref.invalidate(propertyListControllerProvider);
                    },
                  ),
              ],
            ),
          ],
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: () async {
              await ref.read(authControllerProvider.notifier).logout();
              // Les listes en cache appartiennent à l'ancien utilisateur :
              // on les vide pour que le prochain compte reparte de zéro.
              ref.invalidate(dashboardControllerProvider);
              ref.invalidate(visitsControllerProvider);
              ref.invalidate(propertyListControllerProvider);
            },
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Se déconnecter'),
          ),
        ],
      ),
    );
  }
}
