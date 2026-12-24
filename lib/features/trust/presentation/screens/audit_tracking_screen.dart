import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_environment.dart';
import '../../../../core/config/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../data/trust_demo_store.dart';
import '../../domain/trust_entities.dart';

/// Suivi d'un audit Estora Check, étape par étape, comme un suivi de colis.
class AuditTrackingScreen extends ConsumerWidget {
  const AuditTrackingScreen({super.key, required this.orderId});

  final int orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final order = ref
        .watch(trustDemoStoreProvider)
        .orders
        .where((o) => o.id == orderId)
        .firstOrNull;
    final textTheme = Theme.of(context).textTheme;

    if (order == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Suivi d\'audit')),
        body: const Center(
          child: EmptyState(
            icon: Icons.search_off_rounded,
            title: 'Audit introuvable',
            message: 'Cette commande n\'existe plus dans la démonstration.',
          ),
        ),
      );
    }

    final next = order.nextStep;
    // Le nom des partenaires n'est montré qu'à l'administration.
    final isAdmin = ref.watch(authControllerProvider).user?.isAdmin ?? false;

    return Scaffold(
      appBar: AppBar(title: const Text('Suivi d\'audit')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(order.propertyTitle, style: textTheme.titleMedium),
                const SizedBox(height: 2),
                Text(order.propertyPlace, style: textTheme.bodySmall),
                const Divider(height: 22),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Forfait « ${order.package.name} »',
                        style: textTheme.bodyMedium,
                      ),
                    ),
                    Text(
                      Formatters.fcfa(order.package.price),
                      style: AppTheme.display(size: 15),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Commande n° ${order.id} · délai ${order.package.delay}',
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (order.isFinished) ...[
            _ResultCard(order: order),
            const SizedBox(height: 16),
          ],
          Container(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
            child: AuditTimeline(order: order, showPartnerNames: isAdmin),
          ),
          const SizedBox(height: 16),
          Text(
            'Le notaire et le géomètre sont désignés par EstoraCI. Leur '
            'identité ne vous est pas communiquée.',
            style: textTheme.bodySmall,
          ),
          if (AppEnvironment.useMockData && next != null) ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () =>
                  ref.read(trustDemoStoreProvider.notifier).advance(orderId),
              icon: const Icon(Icons.fast_forward_rounded),
              label: Text('Démonstration : ${_demoLabel(next)}'),
            ),
            if (order.awaitsNotary)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Ou connectez-vous comme notaire (onglet Profil) pour '
                  'déposer le rapport vous-même.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodySmall,
                ),
              ),
          ],
        ],
      ),
    );
  }

  static String _demoLabel(AuditStep next) => switch (next) {
    AuditStep.paiement => 'confirmer le paiement',
    AuditStep.geometre => 'transmettre au géomètre',
    AuditStep.rapportGeometre => 'déposer le rapport du géomètre',
    AuditStep.notaire => 'transmettre au notaire',
    AuditStep.rapportNotaire => 'déposer le rapport du notaire',
    _ => 'étape suivante',
  };
}

/// Résultat d'un audit terminé.
class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.order});

  final AuditOrder order;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final ok = order.isFavorable;
    final fg = ok ? AppColors.acdFg : AppColors.error;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ok ? AppColors.acdBg : const Color(0xFFFBE9E7),
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                ok ? Icons.verified_rounded : Icons.report_problem_outlined,
                color: fg,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Conclusion : ${order.conclusion?.label ?? ''}',
                  style: AppTheme.display(size: 16, color: fg),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            order.observations?.isNotEmpty ?? false
                ? order.observations!
                : order.conclusion?.detail ?? '',
            style: textTheme.bodyMedium?.copyWith(color: fg),
          ),
          const SizedBox(height: 8),
          Text(
            'Rapport signé par un notaire agréé désigné par EstoraCI, '
            'scellé dans le coffre-fort de preuves.',
            style: textTheme.bodySmall?.copyWith(color: fg, fontSize: 13),
          ),
          if (ok) ...[
            const SizedBox(height: 8),
            Text(
              'Le badge « Audité » est maintenant visible par tous les '
              'acheteurs sur la fiche du bien.',
              style: textTheme.bodySmall?.copyWith(
                color: fg,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Frise verticale des étapes d'un audit.
class AuditTimeline extends StatelessWidget {
  const AuditTimeline({
    super.key,
    required this.order,
    this.showPartnerNames = false,
  });

  /// Vrai pour l'administration seulement : ailleurs, les partenaires
  /// restent anonymes.
  final bool showPartnerNames;

  final AuditOrder order;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final steps = order.steps;
    final next = order.nextStep;

    return Column(
      children: [
        for (final (index, step) in steps.indexed)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 28,
                  child: Column(
                    children: [
                      _Dot(
                        done: order.done.containsKey(step),
                        current: step == next,
                      ),
                      if (index < steps.length - 1)
                        Expanded(
                          child: Container(
                            width: 2,
                            color: order.done.containsKey(steps[index + 1])
                                ? AppColors.primary
                                : AppColors.border,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          step.title,
                          style: textTheme.titleSmall?.copyWith(
                            color: order.done.containsKey(step) || step == next
                                ? AppColors.ink
                                : AppColors.textSecondary,
                            fontWeight: step == next
                                ? FontWeight.w800
                                : FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          order.done.containsKey(step)
                              ? '${Formatters.dateTime(order.done[step]!)}'
                                    '${_actor(step)}'
                              : step == next
                              ? 'En cours. ${step.detail}'
                              : step.detail,
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  String _actor(AuditStep step) {
    if (!showPartnerNames) return '';
    return switch (step) {
      AuditStep.geometre ||
      AuditStep.rapportGeometre => ' · ${TrustDemoStore.surveyor.name}',
      AuditStep.notaire ||
      AuditStep.rapportNotaire => ' · ${TrustDemoStore.notary.name}',
      _ => '',
    };
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.done, required this.current});

  final bool done;
  final bool current;

  @override
  Widget build(BuildContext context) {
    if (done) {
      return const Icon(
        Icons.check_circle_rounded,
        size: 24,
        color: AppColors.primary,
      );
    }
    if (current) {
      return const SizedBox(
        width: 24,
        height: 24,
        child: Padding(
          padding: EdgeInsets.all(3),
          child: CircularProgressIndicator(strokeWidth: 2.5),
        ),
      );
    }
    return const Icon(
      Icons.radio_button_unchecked_rounded,
      size: 24,
      color: AppColors.border,
    );
  }
}
