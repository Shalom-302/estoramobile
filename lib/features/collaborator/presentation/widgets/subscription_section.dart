import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../domain/entities/subscription.dart';
import '../controllers/subscription_controller.dart';

/// Section « Abonnement » de l'espace pro.
///
/// Elle montre l'état de l'abonnement, la grille des formules (tarifs
/// INDICATIFS) et permet d'envoyer une demande. Aucun paiement n'a lieu
/// dans l'application : l'équipe EstoraCI active l'abonnement après
/// réception du règlement, sous 48 h.
class SubscriptionSection extends ConsumerWidget {
  const SubscriptionSection({super.key});

  Future<void> _openRequest(
    BuildContext context,
    SubscriptionData data,
    SubscriptionPlan plan,
  ) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _RequestSheet(plan: plan),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(subscriptionControllerProvider);
    final controller = ref.read(subscriptionControllerProvider.notifier);
    final textTheme = Theme.of(context).textTheme;

    return state.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => ErrorView(error: error, onRetry: controller.refresh),
      data: (data) {
        final current = data.current;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _CurrentCard(data: data, current: current),
            const SizedBox(height: 18),
            Text('Formules', style: textTheme.titleMedium),
            const SizedBox(height: 2),
            Text(
              'Tarifs indicatifs, par mois. Activation sous 48 h après '
              'réception du paiement.',
              style: textTheme.bodySmall,
            ),
            const SizedBox(height: 10),
            for (final plan in data.plans)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _PlanCard(
                  plan: plan,
                  isCurrent: current != null &&
                      current.plan == plan.code &&
                      (current.isActive || current.isPending),
                  onRequest: data.canRequest
                      ? () => _openRequest(context, data, plan)
                      : null,
                ),
              ),
            if (!data.canRequest)
              Text(
                'Une demande est déjà en cours : vous pourrez en faire une '
                'autre une fois celle-ci traitée.',
                style: textTheme.bodySmall,
              ),
          ],
        );
      },
    );
  }
}

/// Carte d'état : abonnement actif, demande en attente, ou aucun.
class _CurrentCard extends StatelessWidget {
  const _CurrentCard({required this.data, required this.current});

  final SubscriptionData data;
  final Subscription? current;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final sub = current;

    if (sub == null) {
      return _card(
        background: AppColors.surface,
        children: [
          Text('Aucun abonnement', style: textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            'Choisissez une formule ci-dessous pour publier vos annonces.',
            style: textTheme.bodyMedium
                ?.copyWith(color: AppColors.textSecondary),
          ),
        ],
      );
    }

    final (Color bg, Color fg) = switch (sub.status) {
      SubscriptionStatus.active => (AppColors.acdBg, AppColors.acdFg),
      SubscriptionStatus.enAttente => (AppColors.pendingBg, AppColors.pendingFg),
      SubscriptionStatus.expiree ||
      SubscriptionStatus.annulee =>
        (AppColors.border, AppColors.textSecondary),
    };

    final detail = switch (sub.status) {
      SubscriptionStatus.enAttente =>
        'Demande envoyée le ${Formatters.date(sub.requestedAt)}. '
            'Activation sous 48 h après réception du paiement.',
      SubscriptionStatus.active => sub.expiresAt != null
          ? 'Valable jusqu\'au ${Formatters.date(sub.expiresAt!)}.'
          : 'Votre abonnement est actif.',
      SubscriptionStatus.expiree => sub.expiresAt != null
          ? 'Expiré le ${Formatters.date(sub.expiresAt!)}. Renouvelez-le '
              'pour continuer à publier.'
          : 'Renouvelez-le pour continuer à publier.',
      SubscriptionStatus.annulee => 'Cette demande a été annulée.',
    };

    return _card(
      background: AppColors.surface,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Formule ${data.planName(sub.plan)}',
                style: textTheme.titleMedium,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                sub.status.label,
                style: TextStyle(
                  color: fg,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          '${Formatters.fcfa(sub.amount)} par mois',
          style: AppTheme.display(size: 15),
        ),
        const SizedBox(height: 6),
        Text(
          detail,
          style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
        if (sub.paymentReference != null) ...[
          const SizedBox(height: 4),
          Text(
            'Référence de paiement : ${sub.paymentReference}',
            style: textTheme.bodySmall,
          ),
        ],
        if (sub.adminNote != null) ...[
          const SizedBox(height: 4),
          Text('Message d\'EstoraCI : ${sub.adminNote}',
              style: textTheme.bodySmall),
        ],
        // Délai promis dépassé : on le dit clairement, avec la marche à suivre.
        if (sub.isPending && sub.isOverdue) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.pendingBg,
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.schedule_rounded,
                    size: 18, color: AppColors.pendingFg),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Activation en retard, contactez le support.',
                    style: TextStyle(
                      color: AppColors.pendingFg,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _card({required Color background, required List<Widget> children}) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }
}

/// Une formule de la grille, avec son bouton de demande.
class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.plan,
    required this.isCurrent,
    required this.onRequest,
  });

  final SubscriptionPlan plan;
  final bool isCurrent;

  /// `null` = demande impossible pour l'instant (une autre est en cours).
  final VoidCallback? onRequest;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final limit = plan.maxActiveListings == null
        ? 'Annonces illimitées'
        : 'Jusqu\'à ${plan.maxActiveListings} annonces actives';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
          color: isCurrent ? AppColors.primary : AppColors.border,
          width: isCurrent ? 2 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(child: Text(plan.name, style: textTheme.titleMedium)),
              Text(
                '${Formatters.fcfa(plan.priceMonthly)} / mois',
                style: AppTheme.display(size: 15),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(limit, style: textTheme.bodyMedium),
          if (plan.description.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(plan.description, style: textTheme.bodySmall),
          ],
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton(
              onPressed: onRequest,
              child: Text(isCurrent ? 'Formule actuelle' : 'Demander'),
            ),
          ),
        ],
      ),
    );
  }
}

/// Feuille de demande : rappel de la formule + référence de paiement
/// facultative.
class _RequestSheet extends ConsumerStatefulWidget {
  const _RequestSheet({required this.plan});

  final SubscriptionPlan plan;

  @override
  ConsumerState<_RequestSheet> createState() => _RequestSheetState();
}

class _RequestSheetState extends ConsumerState<_RequestSheet> {
  final _reference = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _reference.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _submitting = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    final result = await ref
        .read(subscriptionControllerProvider.notifier)
        .request(plan: widget.plan.code, paymentReference: _reference.text);
    if (!mounted) return;
    result.match(
      (failure) => setState(() {
        _submitting = false;
        _error = failure.message;
      }),
      (_) {
        Navigator.of(context).pop();
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Demande envoyée. Activation sous 48 h.'),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final plan = widget.plan;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          20 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Formule ${plan.name}', style: textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              '${Formatters.fcfa(plan.priceMonthly)} par mois (tarif indicatif).',
              style: textTheme.bodyMedium
                  ?.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _reference,
              enabled: !_submitting,
              maxLength: 120,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(
                labelText: 'Référence de paiement (facultatif)',
                hintText: 'Ex. numéro de transaction Mobile Money',
                helperText: 'Si vous avez déjà payé, indiquez la référence : '
                    'l\'activation sera plus rapide.',
                helperMaxLines: 2,
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: const TextStyle(color: AppColors.error)),
            ],
            const SizedBox(height: 12),
            Text(
              'Votre abonnement est activé sous 48 h après réception du '
              'paiement.',
              style: textTheme.bodySmall,
            ),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: _submitting ? null : _submit,
              child: Text(_submitting ? 'Envoi…' : 'Envoyer la demande'),
            ),
          ],
        ),
      ),
    );
  }
}
