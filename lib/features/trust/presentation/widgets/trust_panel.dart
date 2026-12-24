import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../properties/domain/entities/property.dart';
import '../../data/trust_demo_store.dart';
import '../../domain/trust_entities.dart';
import '../screens/audit_tracking_screen.dart';
import '../screens/evidence_vault_screen.dart';
import 'audit_order_sheet.dart';
import 'trust_badge.dart';

/// Bloc « Confiance » de la fiche d'un bien : niveau atteint, qui a contrôlé
/// quoi, et l'action suivante (commander un audit, le suivre, ou sécuriser
/// l'achat chez le notaire).
class TrustPanel extends ConsumerWidget {
  const TrustPanel({super.key, required this.property});

  final Property property;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(trustDemoStoreProvider);
    final store = ref.read(trustDemoStoreProvider.notifier);
    final user = ref.watch(authControllerProvider).user;
    final textTheme = Theme.of(context).textTheme;

    final level = store.levelOf(property);
    final lastAudit = store.lastFinished(property.id);
    final active = user == null ? null : store.activeFor(property.id, user.id);
    final docs = store.documentsOf(property);
    final sealed = docs.where((d) => d.isSealed).length;
    final style = trustStyle(level);
    // Le panneau garde un fond clair, même au niveau « Audité ».
    final fg = level == TrustLevel.declare
        ? AppColors.pendingFg
        : AppColors.acdFg;
    final bg = level == TrustLevel.declare
        ? AppColors.pendingBg
        : AppColors.acdBg;

    final subtitle = switch (level) {
      TrustLevel.audite =>
        'Audité par ${TrustDemoStore.notary.name} le '
            '${Formatters.date(lastAudit!.finishedAt!)}',
      TrustLevel.dossierComplet =>
        property.verifiedAt == null
            ? 'Pièces lisibles, complètes et à jour'
            : 'Contrôlé techniquement le '
                  '${Formatters.date(property.verifiedAt!)}',
      TrustLevel.declare => 'Le dossier n\'est pas encore complet',
    };

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(style.icon, color: fg),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  level.label,
                  style: AppTheme.display(size: 16, color: fg),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: textTheme.bodySmall?.copyWith(color: fg, fontSize: 13),
          ),
          const SizedBox(height: 14),
          _LevelSteps(level: level),
          const SizedBox(height: 14),
          Text(
            property.documentType.label,
            style: textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.w600,
              color: fg,
            ),
          ),
          const SizedBox(height: 6),
          Text(switch (level) {
            TrustLevel.audite =>
              '${lastAudit!.conclusion!.label}. ${lastAudit.observations ?? ''}',
            TrustLevel.dossierComplet =>
              'EstoraCI a contrôlé que le dossier est complet. Elle ne '
                  'certifie pas le titre : seul un notaire ou un géomètre '
                  'agréé peut le faire.',
            TrustLevel.declare =>
              'Ces pièces viennent du vendeur. Personne ne les a encore '
                  'contrôlées.',
          }, style: textTheme.bodyMedium?.copyWith(color: fg)),
          if (lastAudit != null && !lastAudit.isFavorable) ...[
            const SizedBox(height: 8),
            Text(
              'Un audit du ${Formatters.date(lastAudit.finishedAt!)} a rendu '
              'une conclusion défavorable.',
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.error,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          const SizedBox(height: 12),
          InkWell(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => EvidenceVaultScreen(property: property),
              ),
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.lock_outline_rounded,
                    size: 20,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Coffre-fort de preuves : $sealed '
                      '${sealed > 1 ? 'pièces scellées' : 'pièce scellée'}',
                      style: textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (active != null)
            FilledButton.icon(
              onPressed: () => _openTracking(context, active.id),
              icon: const Icon(Icons.timeline_rounded),
              label: const Text('Suivre mon audit'),
            )
          else if (level == TrustLevel.dossierComplet)
            FilledButton.icon(
              onPressed: user == null
                  ? null
                  : () async {
                      final orderId = await showAuditOrderSheet(
                        context,
                        property: property,
                      );
                      if (orderId != null && context.mounted) {
                        _openTracking(context, orderId);
                      }
                    },
              icon: const Icon(Icons.verified_outlined),
              label: const Text('Commander un audit Estora Check'),
            )
          else if (level == TrustLevel.audite)
            FilledButton.icon(
              onPressed: () => _showEscrowSheet(context),
              icon: const Icon(Icons.account_balance_outlined),
              label: const Text('Sécuriser l\'achat chez le notaire'),
            )
          else
            Text(
              'L\'audit par un partenaire agréé sera proposé dès que le '
              'dossier sera complet.',
              style: textTheme.bodySmall?.copyWith(
                color: fg,
                fontWeight: FontWeight.w700,
              ),
            ),
          const SizedBox(height: 12),
          const PaymentWarningBanner(),
        ],
      ),
    );
  }

  static void _openTracking(BuildContext context, int orderId) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AuditTrackingScreen(orderId: orderId),
      ),
    );
  }

  static void _showEscrowSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        final textTheme = Theme.of(context).textTheme;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Sécuriser l\'achat', style: textTheme.titleLarge),
                const SizedBox(height: 12),
                for (final (index, line) in const [
                  'EstoraCI transmet le dossier complet et les rapports à '
                      'l\'étude notariale.',
                  'Vous versez le prix sur le compte séquestre du notaire, '
                      'par virement ou chèque de banque.',
                  'À la signature de l\'acte, le notaire reverse le prix au '
                      'vendeur.',
                ].indexed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          radius: 12,
                          backgroundColor: AppColors.acdBg,
                          child: Text(
                            '${index + 1}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.acdFg,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(child: Text(line)),
                      ],
                    ),
                  ),
                const SizedBox(height: 4),
                const PaymentWarningBanner(),
                const SizedBox(height: 12),
                Text(
                  'Démonstration : la mise en relation avec l\'étude n\'est '
                  'pas encore active.',
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Les trois niveaux côte à côte, avec celui atteint mis en avant.
class _LevelSteps extends StatelessWidget {
  const _LevelSteps({required this.level});

  final TrustLevel level;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final l in TrustLevel.values) ...[
          if (l.index > 0)
            Expanded(
              child: Container(
                height: 2,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                color: l.index <= level.index
                    ? AppColors.primary
                    : AppColors.border,
              ),
            ),
          Column(
            children: [
              Icon(
                l.index <= level.index
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 20,
                color: l.index <= level.index
                    ? AppColors.primary
                    : AppColors.textSecondary,
              ),
              const SizedBox(height: 2),
              Text(
                switch (l) {
                  TrustLevel.declare => 'Déclaré',
                  TrustLevel.dossierComplet => 'Complet',
                  TrustLevel.audite => 'Audité',
                },
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: l == level ? FontWeight.w800 : FontWeight.w500,
                  color: AppColors.ink,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
