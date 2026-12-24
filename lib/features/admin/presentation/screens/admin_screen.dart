import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_theme.dart';
import '../../../collaborator/domain/entities/subscription.dart';
import '../../domain/entities/admin_entities.dart';
import '../controllers/admin_controllers.dart';
import '../widgets/members_tab.dart';
import '../widgets/pending_properties_tab.dart';
import '../widgets/reports_tab.dart';
import '../widgets/subscriptions_tab.dart';

/// Espace « Administration » : quatre files de travail.
///
/// Réservé au rôle `admin` (l'onglet n'est proposé qu'à lui, et le serveur
/// refuse de toute façon les autres comptes).
class AdminScreen extends ConsumerWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;

    // Compteurs des onglets : ce qui attend une décision. Ils ne sont
    // affichés que lorsque le filtre montre justement la file d'attente.
    final pending =
        ref.watch(pendingPropertiesControllerProvider).valueOrNull?.length;
    final subscriptions =
        ref.watch(adminSubscriptionFilterProvider) == SubscriptionStatus.enAttente
            ? ref.watch(adminSubscriptionsControllerProvider).valueOrNull?.length
            : null;
    final reports = ref.watch(adminReportFilterProvider) == ReportStatus.ouvert
        ? ref.watch(adminReportsControllerProvider).valueOrNull?.length
        : null;

    return DefaultTabController(
      length: 4,
      child: Scaffold(
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                child: Text('Administration', style: textTheme.headlineSmall),
              ),
              TabBar(
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                labelColor: AppColors.primary,
                unselectedLabelColor: AppColors.textSecondary,
                indicatorColor: AppColors.primary,
                tabs: [
                  _CountTab(label: 'Annonces', count: pending),
                  _CountTab(label: 'Abonnements', count: subscriptions),
                  _CountTab(label: 'Signalements', count: reports),
                  const Tab(text: 'Membres'),
                ],
              ),
              const Expanded(
                child: TabBarView(
                  children: [
                    PendingPropertiesTab(),
                    SubscriptionsTab(),
                    ReportsTab(),
                    MembersTab(),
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

/// Onglet avec un compteur de ce qui attend (masqué à zéro ou inconnu).
class _CountTab extends StatelessWidget {
  const _CountTab({required this.label, required this.count});

  final String label;
  final int? count;

  @override
  Widget build(BuildContext context) {
    final value = count ?? 0;
    return Tab(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label),
          if (value > 0) ...[
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.pendingBg,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '$value',
                style: const TextStyle(
                  color: AppColors.pendingFg,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
                semanticsLabel: '$value en attente',
              ),
            ),
          ],
        ],
      ),
    );
  }
}
