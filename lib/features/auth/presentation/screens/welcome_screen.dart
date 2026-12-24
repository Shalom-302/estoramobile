import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/app_theme.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../shared/widgets/estora_logo.dart';

/// Écran d'accueil des visiteurs non connectés : la promesse en trois
/// points, puis une seule porte d'entrée : le numéro WhatsApp (le compte
/// est créé à la première connexion).
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Align(
                alignment: Alignment.centerLeft,
                child: EstoraLogo(size: 52, showName: false),
              ),
              const SizedBox(height: 24),
              Text(
                'Achetez un terrain ou une maison en toute confiance.',
                style: textTheme.headlineMedium,
              ),
              const SizedBox(height: 10),
              Text(
                'Depuis Abidjan ou depuis l\'étranger, chaque bien est suivi '
                'par un collaborateur certifié.',
                style: textTheme.bodyLarge
                    ?.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 28),
              const _Promise(
                icon: Icons.verified_user_outlined,
                title: 'Documents fonciers contrôlés',
                text: 'ACD, Titre Foncier : le statut juridique est affiché '
                    'sur chaque annonce.',
              ),
              const _Promise(
                icon: Icons.payments_outlined,
                title: 'Prix affichés en FCFA',
                text: 'Prix total et prix au m², sans intermédiaire caché.',
              ),
              const _Promise(
                icon: Icons.videocam_outlined,
                title: 'Visite sur place ou en vidéo',
                text: 'Un collaborateur vous fait visiter, même à distance '
                    'par WhatsApp.',
              ),
              const Spacer(),
              FilledButton(
                onPressed: () => context.push(AppRoutes.login),
                child: const Text('Continuer avec mon numéro WhatsApp'),
              ),
              const SizedBox(height: 10),
              Text(
                'Connexion ou création de compte en une minute, sans mot '
                'de passe.',
                textAlign: TextAlign.center,
                style: textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Une ligne de la promesse : icône + titre + phrase.
class _Promise extends StatelessWidget {
  const _Promise({required this.icon, required this.title, required this.text});

  final IconData icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.acdBg,
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Icon(icon, color: AppColors.primary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: textTheme.titleMedium),
                const SizedBox(height: 2),
                Text(
                  text,
                  style: textTheme.bodyMedium
                      ?.copyWith(color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
