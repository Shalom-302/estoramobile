import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../properties/presentation/providers/property_providers.dart';
import '../../data/trust_demo_store.dart';
import '../../domain/trust_entities.dart';
import 'audit_tracking_screen.dart';
import 'evidence_vault_screen.dart';

/// Onglet « Missions » d'un partenaire agréé (ici : l'étude notariale).
class PartnerHomeScreen extends ConsumerWidget {
  const PartnerHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(trustDemoStoreProvider).orders;
    final textTheme = Theme.of(context).textTheme;

    final todo = orders.where((o) => o.awaitsNotary).toList();
    final done = orders
        .where((o) => o.done.containsKey(AuditStep.rapportNotaire))
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Missions')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Text(TrustDemoStore.notary.name, style: textTheme.titleLarge),
          Text(
            '${TrustDemoStore.notary.kind.label} · '
            '${TrustDemoStore.notary.zone}',
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: 18),
          Text('À traiter (${todo.length})', style: textTheme.titleMedium),
          const SizedBox(height: 8),
          if (todo.isEmpty)
            const EmptyState(
              icon: Icons.inbox_outlined,
              title: 'Aucune mission en attente',
              message: 'Les dossiers transmis par EstoraCI apparaîtront ici.',
            ),
          for (final order in todo) _MissionCard(order: order),
          if (done.isNotEmpty) ...[
            const SizedBox(height: 18),
            Text(
              'Rapports rendus (${done.length})',
              style: textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            for (final order in done) _MissionCard(order: order),
          ],
        ],
      ),
    );
  }
}

class _MissionCard extends StatelessWidget {
  const _MissionCard({required this.order});

  final AuditOrder order;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final waiting = order.awaitsNotary;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => MissionDetailScreen(orderId: order.id),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Icon(
                  waiting
                      ? Icons.assignment_late_outlined
                      : Icons.assignment_turned_in_outlined,
                  color: waiting ? AppColors.pendingFg : AppColors.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(order.propertyTitle, style: textTheme.titleSmall),
                      const SizedBox(height: 2),
                      Text(
                        waiting
                            ? 'Reçu le '
                                  '${Formatters.date(order.done[AuditStep.notaire]!)}'
                                  ' · forfait « ${order.package.name} »'
                            : 'Conclusion : ${order.conclusion?.label ?? ''}',
                        style: textTheme.bodySmall,
                      ),
                    ],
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
      ),
    );
  }
}

/// Détail d'une mission : le dossier à contrôler et le dépôt du rapport.
class MissionDetailScreen extends ConsumerStatefulWidget {
  const MissionDetailScreen({super.key, required this.orderId});

  final int orderId;

  @override
  ConsumerState<MissionDetailScreen> createState() =>
      _MissionDetailScreenState();
}

class _MissionDetailScreenState extends ConsumerState<MissionDetailScreen> {
  final _observations = TextEditingController();
  ReportConclusion _conclusion = ReportConclusion.favorable;
  bool _reportAttached = false;

  @override
  void dispose() {
    _observations.dispose();
    super.dispose();
  }

  void _submit() {
    ref
        .read(trustDemoStoreProvider.notifier)
        .submitNotaryReport(
          orderId: widget.orderId,
          conclusion: _conclusion,
          observations: _observations.text.trim(),
        );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _conclusion == ReportConclusion.defavorable
              ? 'Rapport déposé et scellé. Le bien ne reçoit pas le badge.'
              : 'Rapport déposé et scellé. Le bien porte maintenant le '
                    'badge « Audité ».',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final order = ref
        .watch(trustDemoStoreProvider)
        .orders
        .where((o) => o.id == widget.orderId)
        .firstOrNull;
    final textTheme = Theme.of(context).textTheme;

    if (order == null) {
      return Scaffold(appBar: AppBar(), body: const SizedBox.shrink());
    }
    final property = ref.watch(propertyDetailProvider(order.propertyId));

    return Scaffold(
      appBar: AppBar(title: const Text('Mission d\'audit')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Text(order.propertyTitle, style: textTheme.titleLarge),
          const SizedBox(height: 2),
          Text(
            '${order.propertyPlace} · dossier présenté par ${order.requesterName}',
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: 14),
          property.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(16),
              child: LoadingSpinner(),
            ),
            error: (_, __) => const Text('Dossier indisponible.'),
            data: (p) => Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: ListTile(
                leading: const Icon(
                  Icons.lock_outline_rounded,
                  color: AppColors.primary,
                ),
                title: const Text('Ouvrir le dossier du bien'),
                subtitle: Text(
                  '${p.documentType.label} · chaque consultation est '
                  'inscrite au journal',
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => EvidenceVaultScreen(property: p),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          if (order.awaitsNotary) ...[
            Text('Déposer mon rapport', style: textTheme.titleMedium),
            const SizedBox(height: 8),
            for (final c in ReportConclusion.values)
              RadioListTile<ReportConclusion>(
                contentPadding: EdgeInsets.zero,
                value: c,
                groupValue: _conclusion,
                onChanged: (v) => setState(() => _conclusion = v!),
                title: Text(c.label),
                subtitle: Text(c.detail),
              ),
            const SizedBox(height: 8),
            TextField(
              controller: _observations,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Observations',
                hintText: 'Ex. : titre authentique, aucune hypothèque',
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => setState(() => _reportAttached = true),
              icon: Icon(
                _reportAttached
                    ? Icons.check_circle_rounded
                    : Icons.attach_file_rounded,
              ),
              label: Text(
                _reportAttached
                    ? 'rapport_signe.pdf joint (démonstration)'
                    : 'Joindre le rapport signé (PDF)',
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _reportAttached ? _submit : null,
              child: const Text('Déposer et sceller le rapport'),
            ),
            const SizedBox(height: 6),
            Text(
              'Une fois déposé, le rapport ne peut plus être modifié.',
              style: textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ] else ...[
            Text('Suivi', style: textTheme.titleMedium),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.lg),
              ),
              child: AuditTimeline(order: order),
            ),
          ],
        ],
      ),
    );
  }
}

/// Liste des audits de l'acheteur connecté (ouverte depuis le Profil).
class MyAuditsScreen extends ConsumerWidget {
  const MyAuditsScreen({super.key, required this.requesterId});

  final int requesterId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref
        .watch(trustDemoStoreProvider)
        .orders
        .where((o) => o.requesterId == requesterId)
        .toList()
        .reversed
        .toList();
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Audits de mes biens')),
      body: orders.isEmpty
          ? const Center(
              child: EmptyState(
                icon: Icons.verified_outlined,
                title: 'Aucun audit pour le moment',
                message:
                    'Demandez un audit depuis la fiche d\'un de vos biens '
                    'dont le dossier est complet.',
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                for (final order in orders)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Material(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      child: ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.lg),
                        ),
                        leading: Icon(
                          order.isFinished
                              ? Icons.verified_rounded
                              : Icons.timeline_rounded,
                          color: AppColors.primary,
                        ),
                        title: Text(order.propertyTitle),
                        subtitle: Text(
                          order.isFinished
                              ? 'Terminé · ${order.conclusion?.label ?? ''}'
                              : 'En cours · ${order.currentStep.title}',
                          style: textTheme.bodySmall,
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                AuditTrackingScreen(orderId: order.id),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}
