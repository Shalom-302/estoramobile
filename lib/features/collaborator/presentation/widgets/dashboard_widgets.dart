import 'package:flutter/material.dart';

import '../../../../core/config/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../properties/domain/entities/property.dart';
import '../../domain/entities/dossier.dart';

/// Carte des commissions : le montant validé en grand, l'estimé en dessous.
class CommissionCard extends StatelessWidget {
  const CommissionCard({
    super.key,
    required this.validated,
    required this.estimated,
  });

  final int validated;
  final int estimated;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Commissions validées',
            style: TextStyle(color: Color(0xFFCFE3DB), fontSize: 13),
          ),
          const SizedBox(height: 4),
          Text(
            Formatters.fcfa(validated),
            style: AppTheme.display(
              size: 26,
              weight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Row(
              children: [
                const Icon(Icons.trending_up_rounded,
                    color: AppColors.accentLight, size: 20),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Estimées sur dossiers en cours',
                    style: TextStyle(color: Colors.white, fontSize: 13),
                  ),
                ),
                Text(
                  Formatters.fcfa(estimated),
                  style: AppTheme.display(size: 14, color: AppColors.accentLight),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Tuile de statistique (chiffre + libellé).
class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.value,
    required this.label,
    required this.icon,
  });

  final int value;
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.primary, size: 20),
          const SizedBox(height: 8),
          Text('$value', style: AppTheme.display(size: 20)),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

/// Pastille de statut générique (fond teinté + texte).
class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.label,
    required this.background,
    required this.foreground,
  });

  /// Pastille correspondant au statut d'une annonce.
  factory StatusPill.forProperty(PropertyStatus status) {
    final (bg, fg) = switch (status) {
      PropertyStatus.publie || PropertyStatus.vendu => (
          AppColors.acdBg,
          AppColors.acdFg
        ),
      PropertyStatus.enVerification => (
          AppColors.pendingBg,
          AppColors.pendingFg
        ),
      PropertyStatus.rejete => (const Color(0xFFFBE4E2), AppColors.error),
      PropertyStatus.brouillon => (AppColors.border, AppColors.ink),
    };
    return StatusPill(label: status.label, background: bg, foreground: fg);
  }

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: foreground,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Barre de progression d'un dossier : 6 segments, un par étape.
class StageProgress extends StatelessWidget {
  const StageProgress({super.key, required this.stage});

  final DossierStage stage;

  @override
  Widget build(BuildContext context) {
    final abandoned = stage == DossierStage.abandonne;
    return Semantics(
      label: abandoned
          ? 'Dossier abandonné'
          : 'Étape ${stage.step} sur ${DossierStage.totalSteps} : ${stage.label}',
      child: Row(
        children: [
          for (var i = 1; i <= DossierStage.totalSteps; i++)
            Expanded(
              child: Container(
                height: 6,
                margin: EdgeInsets.only(
                  right: i == DossierStage.totalSteps ? 0 : 4,
                ),
                decoration: BoxDecoration(
                  color: i <= stage.step ? AppColors.accent : AppColors.border,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
