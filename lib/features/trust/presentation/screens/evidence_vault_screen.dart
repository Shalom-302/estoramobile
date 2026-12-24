import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../properties/domain/entities/property.dart';
import '../../data/trust_demo_store.dart';
import '../../domain/trust_entities.dart';

/// Coffre-fort de preuves d'un bien.
///
/// Réservé au vendeur, à l'administration et au partenaire désigné : un
/// acheteur n'y accède jamais (données personnelles du propriétaire).
/// Chaque ouverture d'une pièce est inscrite au journal, où les partenaires
/// apparaissent sans leur nom, sauf pour l'administration.
class EvidenceVaultScreen extends ConsumerWidget {
  const EvidenceVaultScreen({super.key, required this.property});

  final Property property;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(trustDemoStoreProvider);
    final store = ref.read(trustDemoStoreProvider.notifier);
    final user = ref.watch(authControllerProvider).user;
    final textTheme = Theme.of(context).textTheme;

    final docs = store.documentsOf(property);
    final canOpen =
        user != null &&
        (user.isAdmin || user.isPartner || user.id == property.collaborator.id);
    final log = state.log.where((e) => e.propertyId == property.id).toList()
      ..sort((a, b) => b.at.compareTo(a.at));

    return Scaffold(
      appBar: AppBar(title: const Text('Coffre-fort de preuves')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Text(property.title, style: textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            'Chaque pièce reçoit une empreinte unique à son dépôt. Si le '
            'fichier change d\'un seul caractère, l\'empreinte ne correspond '
            'plus. Une pièce déposée ne peut être ni modifiée ni supprimée.',
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          for (final doc in docs)
            _DocTile(
              doc: doc,
              canOpen: canOpen,
              onOpen: () {
                store.logAccess(
                  propertyId: property.id,
                  // Un partenaire reste anonyme dans le journal.
                  actor: user!.isPartner
                      ? TrustDemoStore.anonymousNotary
                      : user.displayName,
                  realName: user.isPartner ? user.displayName : null,
                  docLabel: doc.label,
                );
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Consultation inscrite au journal. Démonstration : '
                        'le fichier n\'est pas affiché.',
                      ),
                    ),
                  );
              },
            ),
          const SizedBox(height: 18),
          Text('Journal des accès', style: textTheme.titleMedium),
          const SizedBox(height: 6),
          if (!canOpen)
            Text(
              'Le journal et le contenu des pièces sont réservés au '
              'collaborateur, à l\'administration et aux partenaires agréés '
              'désignés sur ce dossier.',
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
              ),
            )
          else if (log.isEmpty)
            Text(
              'Aucun accès enregistré pour le moment.',
              style: textTheme.bodyMedium,
            )
          else
            Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Column(
                children: [
                  for (final entry in log)
                    ListTile(
                      dense: true,
                      leading: const Icon(
                        Icons.history_rounded,
                        color: AppColors.textSecondary,
                      ),
                      title: Text(
                        '${entry.actor}'
                        '${user.isAdmin && entry.realName != null ? ' (${entry.realName})' : ''}'
                        ' ${entry.action}',
                      ),
                      subtitle: Text(Formatters.dateTime(entry.at)),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _DocTile extends StatelessWidget {
  const _DocTile({
    required this.doc,
    required this.canOpen,
    required this.onOpen,
  });

  final EvidenceDoc doc;
  final bool canOpen;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final (IconData icon, Color color, String status) = switch (doc.status) {
      EvidenceStatus.acceptee => (
        Icons.lock_rounded,
        AppColors.primary,
        'Scellée',
      ),
      EvidenceStatus.aControler => (
        Icons.hourglass_top_rounded,
        AppColors.pendingFg,
        'Déposée, à contrôler',
      ),
      EvidenceStatus.manquante => (
        Icons.error_outline_rounded,
        AppColors.error,
        'Manquante',
      ),
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(doc.label, style: textTheme.titleSmall),
                const SizedBox(height: 2),
                Text(
                  status,
                  style: textTheme.bodySmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (doc.isSealed) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Empreinte ${doc.shortHash}',
                    style: textTheme.bodySmall?.copyWith(
                      fontFamily: 'monospace',
                      color: AppColors.ink,
                    ),
                  ),
                  Text(
                    'Déposée le ${Formatters.dateTime(doc.uploadedAt!)} '
                    'par ${doc.uploadedBy}',
                    style: textTheme.bodySmall,
                  ),
                ],
              ],
            ),
          ),
          if (doc.isSealed && canOpen)
            IconButton(
              tooltip: 'Consulter la pièce',
              onPressed: onOpen,
              icon: const Icon(Icons.visibility_outlined),
            ),
        ],
      ),
    );
  }
}
