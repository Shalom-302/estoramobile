import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/app_theme.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../properties/domain/entities/property.dart';
import '../../domain/entities/dossier.dart';
import '../controllers/dashboard_controller.dart';
import '../../domain/usecases/collaborator_usecases.dart';
import '../widgets/dashboard_widgets.dart';
import '../widgets/subscription_section.dart';

/// Tableau de bord du collaborateur : commissions, chiffres clés, biens,
/// dossiers clients et abonnement.
class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  /// Segment affiché : 0 = « Biens », 1 = « Dossiers », 2 = « Abonnement ».
  int _segment = 0;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(dashboardControllerProvider);
    final controller = ref.read(dashboardControllerProvider.notifier);
    final user = ref.watch(authControllerProvider).user;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(AppRoutes.addProperty),
        backgroundColor: AppColors.accent,
        foregroundColor: const Color(0xFF1E1A0F),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Ajouter un bien'),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: controller.refresh,
          child: state.when(
            loading: () => const LoadingSpinner(),
            error: (error, _) =>
                ErrorView(error: error, onRetry: controller.refresh),
            data: (data) => ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              children: [
                Text(
                  'Bonjour ${user?.firstName ?? ''}'.trim(),
                  style: textTheme.headlineSmall,
                ),
                const SizedBox(height: 4),
                // Le badge « certifié » n'apparaît QUE si EstoraCI a certifié
                // ce collaborateur (`is_certified` du tableau de bord).
                Row(
                  children: [
                    if (data.stats.isCertified) ...[
                      const Icon(Icons.workspace_premium_rounded,
                          size: 17, color: AppColors.accentText),
                      const SizedBox(width: 4),
                    ],
                    Text(
                      data.stats.isCertified
                          ? 'Collaborateur certifié'
                          : 'Espace collaborateur',
                      style: const TextStyle(
                        color: AppColors.accentText,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                CommissionCard(
                  validated: data.stats.commissionValidated,
                  estimated: data.stats.commissionEstimated,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: StatTile(
                        value: data.stats.publishedCount,
                        label: 'Biens publiés',
                        icon: Icons.home_work_outlined,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: StatTile(
                        value: data.stats.openVisits,
                        label: 'Visites à venir',
                        icon: Icons.event_available_outlined,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: StatTile(
                        value: data.dossiers.where((d) => !d.stage.isClosed).length,
                        label: 'Dossiers',
                        icon: Icons.folder_open_outlined,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                SegmentedButton<int>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(
                      value: 0,
                      label: Text('Biens (${data.properties.length})'),
                    ),
                    ButtonSegment(
                      value: 1,
                      label: Text('Dossiers (${data.dossiers.length})'),
                    ),
                    const ButtonSegment(value: 2, label: Text('Abonnement')),
                  ],
                  selected: {_segment},
                  onSelectionChanged: (selection) =>
                      setState(() => _segment = selection.first),
                ),
                const SizedBox(height: 12),
                if (_segment == 0)
                  ..._propertyTiles(context, data.properties)
                else if (_segment == 1) ...[
                  if (data.properties.isNotEmpty)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () => _openNewDossier(data.properties),
                        icon: const Icon(Icons.person_add_alt_1_outlined),
                        label: const Text('Nouveau dossier client'),
                      ),
                    ),
                  ..._dossierTiles(data.dossiers),
                ] else
                  const SubscriptionSection(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Fait avancer un dossier et affiche le résultat.
  Future<void> _changeStage(Dossier dossier, DossierStage stage) async {
    final result = await ref
        .read(dashboardControllerProvider.notifier)
        .updateDossierStage(dossier.id, stage);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result.match(
            (failure) => failure.message,
            (updated) => 'Dossier mis à jour : ${updated.stage.label}.',
          ),
        ),
      ),
    );
  }

  Future<void> _openNewDossier(List<Property> properties) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _NewDossierSheet(properties: properties),
    );
  }

  List<Widget> _propertyTiles(BuildContext context, List<Property> properties) {
    if (properties.isEmpty) {
      return const [
        EmptyState(
          icon: Icons.home_work_outlined,
          title: 'Aucun bien pour le moment',
          message: 'Touchez « Ajouter un bien » pour soumettre votre premier '
              'terrain ou votre première maison.',
        ),
      ];
    }
    return [
      for (final property in properties)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _PropertyTile(property: property),
        ),
    ];
  }

  List<Widget> _dossierTiles(List<Dossier> dossiers) {
    if (dossiers.isEmpty) {
      return const [
        EmptyState(
          icon: Icons.folder_open_outlined,
          title: 'Aucun dossier client',
          message: 'Ouvrez un dossier pour suivre un client intéressé, du '
              'premier contact jusqu\'à la vente.',
        ),
      ];
    }
    return [
      for (final dossier in dossiers)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _DossierTile(
            dossier: dossier,
            onChangeStage: (stage) => _changeStage(dossier, stage),
          ),
        ),
    ];
  }
}

class _PropertyTile extends StatelessWidget {
  const _PropertyTile({required this.property});

  final Property property;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.md),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push(AppRoutes.propertyDetailOf(property.id)),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      property.title,
                      style: textTheme.bodyLarge
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(width: 10),
                  StatusPill.forProperty(property.status),
                ],
              ),
              const SizedBox(height: 4),
              Text(property.place,
                  style: textTheme.bodySmall?.copyWith(fontSize: 13)),
              const SizedBox(height: 6),
              Text(
                Formatters.fcfa(property.price),
                style: AppTheme.display(size: 15),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DossierTile extends StatelessWidget {
  const _DossierTile({required this.dossier, required this.onChangeStage});

  final Dossier dossier;
  final ValueChanged<DossierStage> onChangeStage;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final validated = dossier.commissionStatus != CommissionStatus.estimee;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  dossier.clientName,
                  style: textTheme.bodyLarge
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              // Un dossier vendu ou abandonné ne change plus d'étape.
              if (!dossier.stage.isClosed)
                PopupMenuButton<DossierStage>(
                  tooltip: 'Changer l\'étape',
                  icon: const Icon(Icons.more_vert_rounded),
                  onSelected: onChangeStage,
                  itemBuilder: (_) => [
                    for (final stage in DossierStage.values)
                      if (stage != dossier.stage)
                        PopupMenuItem(value: stage, child: Text(stage.label)),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 2),
          Text(dossier.propertyTitle,
              style: textTheme.bodySmall?.copyWith(fontSize: 13)),
          const SizedBox(height: 12),
          StageProgress(stage: dossier.stage),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  dossier.stage.label,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ),
              if (dossier.commissionAmount > 0)
                Text(
                  '${dossier.commissionStatus.label} : '
                  '${Formatters.fcfa(dossier.commissionAmount)}',
                  style: TextStyle(
                    color: validated ? AppColors.acdFg : AppColors.accentText,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Feuille « Nouveau dossier client » : bien concerné, nom et numéro.
class _NewDossierSheet extends ConsumerStatefulWidget {
  const _NewDossierSheet({required this.properties});

  final List<Property> properties;

  @override
  ConsumerState<_NewDossierSheet> createState() => _NewDossierSheetState();
}

class _NewDossierSheetState extends ConsumerState<_NewDossierSheet> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  late int _propertyId = widget.properties.first.id;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _submitting = true;
      _error = null;
    });
    final result =
        await ref.read(dashboardControllerProvider.notifier).createDossier(
              CreateDossierParams(
                propertyId: _propertyId,
                clientName: _name.text,
                clientPhone: _phone.text,
              ),
            );
    if (!mounted) return;
    result.match(
      (failure) => setState(() {
        _submitting = false;
        _error = failure.message;
      }),
      (_) => Navigator.of(context).pop(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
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
            Text('Nouveau dossier client', style: textTheme.titleLarge),
            const SizedBox(height: 14),
            DropdownButtonFormField<int>(
              value: _propertyId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Bien concerné'),
              items: [
                for (final property in widget.properties)
                  DropdownMenuItem(
                    value: property.id,
                    child: Text(
                      property.title,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: _submitting
                  ? null
                  : (value) => setState(() => _propertyId = value ?? _propertyId),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _name,
              enabled: !_submitting,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(labelText: 'Nom du client'),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _phone,
              enabled: !_submitting,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Téléphone (facultatif)',
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: const TextStyle(color: AppColors.error)),
            ],
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _submitting ? null : _submit,
              child: Text(_submitting ? 'Enregistrement…' : 'Ouvrir le dossier'),
            ),
          ],
        ),
      ),
    );
  }
}
