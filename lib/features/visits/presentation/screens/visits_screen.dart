import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/app_theme.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/phone.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/entities/visit.dart';
import '../controllers/visits_controller.dart';

/// Onglet « Visites ».
///
/// - Acheteur : ses demandes de visite (il peut annuler une demande).
/// - Collaborateur : un second volet « Reçues » liste les demandes sur ses
///   biens, qu'il confirme, clôture ou annule.
class VisitsScreen extends ConsumerStatefulWidget {
  const VisitsScreen({super.key});

  @override
  ConsumerState<VisitsScreen> createState() => _VisitsScreenState();
}

class _VisitsScreenState extends ConsumerState<VisitsScreen> {
  /// `true` = volet « Reçues » (collaborateur).
  bool _received = false;

  Future<void> _changeStatus(Visit visit, VisitStatus status) async {
    final result = await ref
        .read(visitsControllerProvider(_received).notifier)
        .updateStatus(visit.id, status);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result.match(
            (failure) => failure.message,
            (updated) => 'Visite : ${updated.status.label.toLowerCase()}.',
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isCollaborator =
        ref.watch(authControllerProvider).user?.isCollaborator ?? false;
    // Un compte redevenu simple acheteur ne voit plus le volet « Reçues ».
    final received = isCollaborator && _received;

    final state = ref.watch(visitsControllerProvider(received));
    final controller = ref.read(visitsControllerProvider(received).notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Visites')),
      body: Column(
        children: [
          if (isCollaborator)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: SizedBox(
                width: double.infinity,
                child: SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, label: Text('Mes demandes')),
                    ButtonSegment(value: true, label: Text('Reçues')),
                  ],
                  selected: {received},
                  onSelectionChanged: (selection) =>
                      setState(() => _received = selection.first),
                ),
              ),
            ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: controller.refresh,
              child: state.when(
                loading: () => const LoadingSpinner(),
                error: (error, _) =>
                    ErrorView(error: error, onRetry: controller.refresh),
                data: (visits) {
                  if (visits.isEmpty) {
                    return ListView(
                      children: [
                        const SizedBox(height: 60),
                        EmptyState(
                          icon: Icons.event_available_outlined,
                          title: received
                              ? 'Aucune demande reçue'
                              : 'Aucune visite demandée',
                          message: received
                              ? 'Les demandes de visite sur vos biens '
                                  'apparaîtront ici.'
                              : 'Ouvrez un bien dans Explorer, puis '
                                  'choisissez « Planifier une visite » ou '
                                  '« Visite vidéo WhatsApp ».',
                        ),
                      ],
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: visits.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) => _VisitTile(
                      visit: visits[index],
                      received: received,
                      onChangeStatus: _changeStatus,
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _VisitTile extends StatelessWidget {
  const _VisitTile({
    required this.visit,
    required this.received,
    required this.onChangeStatus,
  });

  final Visit visit;

  /// `true` = l'utilisateur est le collaborateur qui reçoit la demande.
  final bool received;
  final void Function(Visit visit, VisitStatus status) onChangeStatus;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isVideo = visit.mode == VisitMode.videoWhatsapp;

    final (Color bg, Color fg) = switch (visit.status) {
      VisitStatus.confirmee || VisitStatus.effectuee => (
          AppColors.acdBg,
          AppColors.acdFg
        ),
      VisitStatus.demandee => (AppColors.pendingBg, AppColors.pendingFg),
      VisitStatus.annulee => (AppColors.border, AppColors.textSecondary),
    };

    // Actions permises, miroir des règles du serveur : l'acheteur peut
    // seulement annuler ; le collaborateur confirme puis clôture.
    final actions = <(String, VisitStatus)>[
      if (!visit.status.isClosed) ...[
        if (received && visit.status == VisitStatus.demandee)
          ('Confirmer', VisitStatus.confirmee),
        if (received && visit.status == VisitStatus.confirmee)
          ('Marquer effectuée', VisitStatus.effectuee),
        ('Annuler', VisitStatus.annulee),
      ],
    ];

    final buyer = [
      if ((visit.buyerName ?? '').isNotEmpty) visit.buyerName!,
      if ((visit.buyerPhone ?? '').isNotEmpty) formatPhone(visit.buyerPhone),
    ].join(' · ');

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () =>
            context.push(AppRoutes.propertyDetailOf(visit.propertyId)),
        child: Padding(
          padding: const EdgeInsets.all(14),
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
                child: Icon(
                  isVideo ? Icons.videocam_outlined : Icons.place_outlined,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      visit.propertyTitle,
                      style: textTheme.bodyLarge
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    if (visit.propertyPlace.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(visit.propertyPlace, style: textTheme.bodySmall),
                    ],
                    const SizedBox(height: 4),
                    Text(
                      '${visit.mode.label} · '
                      '${Formatters.dateTime(visit.scheduledAt)}',
                      style: textTheme.bodySmall?.copyWith(fontSize: 13),
                    ),
                    if (received && buyer.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Demandeur : $buyer',
                        style: textTheme.bodySmall?.copyWith(fontSize: 13),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: bg,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        visit.status.label,
                        style: TextStyle(
                          color: fg,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (actions.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final (label, status) in actions)
                            status == VisitStatus.annulee
                                ? TextButton(
                                    onPressed: () =>
                                        onChangeStatus(visit, status),
                                    child: Text(label),
                                  )
                                : FilledButton.tonal(
                                    onPressed: () =>
                                        onChangeStatus(visit, status),
                                    child: Text(label),
                                  ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
