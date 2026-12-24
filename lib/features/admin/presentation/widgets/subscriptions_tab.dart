import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/phone.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../collaborator/domain/entities/subscription.dart';
import '../../../collaborator/presentation/widgets/dashboard_widgets.dart';
import '../../domain/entities/admin_entities.dart';
import '../controllers/admin_controllers.dart';
import 'admin_common.dart';

/// Nom lisible d'une formule à partir de son code technique.
String planLabel(String code) => switch (code) {
      'essentiel' => 'Essentiel',
      'pro' => 'Pro',
      'premium' => 'Premium',
      _ => code,
    };

/// Onglet « Abonnements » : demandes à activer après réception du paiement.
class SubscriptionsTab extends ConsumerWidget {
  const SubscriptionsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(adminSubscriptionFilterProvider);
    final state = ref.watch(adminSubscriptionsControllerProvider);
    final controller = ref.read(adminSubscriptionsControllerProvider.notifier);

    final filterBar = AdminFilterBar<SubscriptionStatus>(
      options: const {
        SubscriptionStatus.enAttente: 'En attente',
        SubscriptionStatus.active: 'Actifs',
        SubscriptionStatus.annulee: 'Annulés',
      },
      selected: filter,
      onSelected: (value) =>
          ref.read(adminSubscriptionFilterProvider.notifier).state = value,
    );

    return RefreshIndicator(
      onRefresh: controller.refresh,
      child: state.when(
        loading: () => AdminScrollable(
          children: [
            filterBar,
            const SizedBox(height: 60),
            const LoadingSpinner(),
          ],
        ),
        error: (error, _) => AdminScrollable(
          children: [
            filterBar,
            ErrorView(error: error, onRetry: controller.refresh),
          ],
        ),
        data: (subscriptions) => AdminScrollable(
          children: [
            filterBar,
            const SizedBox(height: 12),
            if (subscriptions.isEmpty)
              EmptyState(
                icon: Icons.workspace_premium_outlined,
                title: switch (filter) {
                  SubscriptionStatus.enAttente => 'Aucune demande en attente',
                  SubscriptionStatus.active => 'Aucun abonnement actif',
                  _ => 'Aucun abonnement dans cet état',
                },
                message: 'Les demandes des entreprises apparaissent ici dès '
                    'qu\'elles sont envoyées depuis l\'espace pro.',
              )
            else
              for (final item in subscriptions) ...[
                _SubscriptionCard(item: item),
                const SizedBox(height: 10),
              ],
          ],
        ),
      ),
    );
  }
}

class _SubscriptionCard extends ConsumerWidget {
  const _SubscriptionCard({required this.item});

  final AdminSubscription item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final sub = item.subscription;
    final secondary =
        textTheme.bodySmall?.copyWith(color: AppColors.textSecondary);

    return AdminCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.subscriberName ?? 'Entreprise',
                  style: textTheme.titleSmall,
                ),
              ),
              const SizedBox(width: 8),
              if (sub.isOverdue)
                const StatusPill(
                  label: 'En retard',
                  background: Color(0xFFFBE4E2),
                  foreground: AppColors.error,
                )
              else
                StatusPill(
                  // Libellé court : la carte est étroite sur petit écran.
                  label: sub.isPending ? 'En attente' : sub.status.label,
                  background:
                      sub.isActive ? AppColors.acdBg : AppColors.pendingBg,
                  foreground:
                      sub.isActive ? AppColors.acdFg : AppColors.pendingFg,
                ),
            ],
          ),
          if ((item.subscriberPhone ?? '').isNotEmpty)
            Text(formatPhone(item.subscriberPhone), style: secondary),
          const SizedBox(height: 8),
          Text(
            'Formule ${planLabel(sub.plan)} · ${Formatters.fcfa(sub.amount)} '
            'par mois',
            style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 2),
          Text(
            'Demandé le ${Formatters.date(sub.requestedAt)}'
            '${sub.isOverdue ? ' · en attente depuis plus de 48 h' : ''}',
            style: secondary,
          ),
          Text(
            sub.paymentReference == null
                ? 'Aucune référence de paiement communiquée'
                : 'Référence de paiement : ${sub.paymentReference}',
            style: secondary,
          ),
          if (sub.expiresAt != null)
            Text(
              'Valable jusqu\'au ${Formatters.date(sub.expiresAt!)}',
              style: secondary,
            ),
          if ((sub.adminNote ?? '').isNotEmpty)
            Text('Note : ${sub.adminNote}', style: secondary),
          if (sub.isPending || sub.isActive) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.error,
                      side: const BorderSide(color: AppColors.error),
                    ),
                    onPressed: () => _openSheet(context, activate: false),
                    child: Text(sub.isActive ? 'Résilier' : 'Annuler'),
                  ),
                ),
                if (sub.isPending) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => _openSheet(context, activate: true),
                      child: const Text('Activer'),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }

  void _openSheet(BuildContext context, {required bool activate}) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _SubscriptionDecisionSheet(item: item, activate: activate),
    );
  }
}

/// Feuille de décision : durée (activation) et note pour l'entreprise.
class _SubscriptionDecisionSheet extends ConsumerStatefulWidget {
  const _SubscriptionDecisionSheet({required this.item, required this.activate});

  final AdminSubscription item;
  final bool activate;

  @override
  ConsumerState<_SubscriptionDecisionSheet> createState() =>
      _SubscriptionDecisionSheetState();
}

class _SubscriptionDecisionSheetState
    extends ConsumerState<_SubscriptionDecisionSheet> {
  final _noteController = TextEditingController();
  final _monthsController = TextEditingController(text: '1');
  bool _sending = false;
  String? _monthsError;

  @override
  void dispose() {
    _noteController.dispose();
    _monthsController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final activate = widget.activate;
    final sub = widget.item.subscription;
    final name = widget.item.subscriberName ?? 'cette entreprise';
    final months = int.tryParse(_monthsController.text.trim()) ?? 0;

    if (activate && (months < 1 || months > 24)) {
      setState(() => _monthsError = 'Entre 1 et 24 mois.');
      return;
    }

    final confirmed = await confirmAdminAction(
      context,
      title: activate ? 'Activer l\'abonnement ?' : 'Confirmer l\'annulation ?',
      message: activate
          ? 'Formule ${planLabel(sub.plan)} pour $name, pendant $months mois. '
              'À confirmer uniquement si le paiement de '
              '${Formatters.fcfa(sub.amount * months)} est bien reçu.'
          : 'L\'abonnement ${planLabel(sub.plan)} de $name sera annulé.',
      confirmLabel: activate ? 'Activer' : 'Annuler l\'abonnement',
      destructive: !activate,
    );
    if (!confirmed || !mounted) return;

    setState(() => _sending = true);
    final controller = ref.read(adminSubscriptionsControllerProvider.notifier);
    final result = activate
        ? await controller.activate(
            id: sub.id,
            months: months,
            adminNote: _noteController.text,
          )
        : await controller.cancel(id: sub.id, adminNote: _noteController.text);
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    result.fold(
      (failure) {
        setState(() => _sending = false);
        messenger.showSnackBar(SnackBar(content: Text(failure.message)));
      },
      (_) {
        Navigator.of(context).pop();
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              activate ? 'Abonnement activé.' : 'Abonnement annulé.',
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final activate = widget.activate;
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          16,
          0,
          16,
          16 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              activate ? 'Activer l\'abonnement' : 'Annuler l\'abonnement',
              style: textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              activate
                  ? 'Le paiement n\'est pas vérifié par l\'application : '
                      'contrôlez la référence avant d\'activer.'
                  : 'L\'entreprise verra votre note dans son espace pro.',
              style:
                  textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 14),
            if (activate) ...[
              TextField(
                controller: _monthsController,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(2),
                ],
                onChanged: (_) {
                  if (_monthsError != null) setState(() => _monthsError = null);
                },
                decoration: InputDecoration(
                  labelText: 'Durée en mois',
                  helperText: 'De 1 à 24 mois',
                  errorText: _monthsError,
                ),
              ),
              const SizedBox(height: 12),
            ],
            TextField(
              controller: _noteController,
              maxLines: 2,
              maxLength: 500,
              decoration: const InputDecoration(
                labelText: 'Note (facultatif)',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: activate
                    ? null
                    : FilledButton.styleFrom(backgroundColor: AppColors.error),
                onPressed: _sending ? null : _submit,
                child: Text(
                  _sending
                      ? 'Envoi...'
                      : activate
                          ? 'Activer'
                          : 'Annuler l\'abonnement',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
