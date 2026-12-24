import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/app_theme.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../collaborator/presentation/widgets/dashboard_widgets.dart';
import '../../domain/entities/admin_entities.dart';
import '../../domain/usecases/admin_usecases.dart';
import '../controllers/admin_controllers.dart';
import 'admin_common.dart';

/// Onglet « Signalements » : annonces signalées par les acheteurs.
class ReportsTab extends ConsumerWidget {
  const ReportsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(adminReportFilterProvider);
    final state = ref.watch(adminReportsControllerProvider);
    final controller = ref.read(adminReportsControllerProvider.notifier);

    final filterBar = AdminFilterBar<ReportStatus>(
      options: const {
        ReportStatus.ouvert: 'Ouverts',
        ReportStatus.traite: 'Traités',
        ReportStatus.rejete: 'Sans suite',
      },
      selected: filter,
      onSelected: (value) =>
          ref.read(adminReportFilterProvider.notifier).state = value,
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
        data: (reports) => AdminScrollable(
          children: [
            filterBar,
            const SizedBox(height: 12),
            if (reports.isEmpty)
              EmptyState(
                icon: Icons.flag_outlined,
                title: filter == ReportStatus.ouvert
                    ? 'Aucun signalement ouvert'
                    : 'Aucun signalement dans cet état',
                message: 'Les signalements envoyés depuis la fiche d\'un bien '
                    'apparaissent ici.',
              )
            else
              for (final report in reports) ...[
                _ReportCard(report: report),
                const SizedBox(height: 10),
              ],
          ],
        ),
      ),
    );
  }
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({required this.report});

  final PropertyReport report;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final secondary =
        textTheme.bodySmall?.copyWith(color: AppColors.textSecondary);

    return AdminCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(report.reasonLabel, style: textTheme.titleSmall),
              ),
              const SizedBox(width: 8),
              StatusPill(
                label: report.status.label,
                background:
                    report.isOpen ? AppColors.pendingBg : AppColors.border,
                foreground: report.isOpen ? AppColors.pendingFg : AppColors.ink,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Annonce : ${report.propertyTitle}',
            style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          Text(
            'Par ${report.reporterName ?? 'un membre'} · '
            'le ${Formatters.date(report.createdAt)}',
            style: secondary,
          ),
          if ((report.details ?? '').isNotEmpty) ...[
            const SizedBox(height: 6),
            Text('« ${report.details} »', style: textTheme.bodyMedium),
          ],
          if ((report.resolutionNote ?? '').isNotEmpty) ...[
            const SizedBox(height: 6),
            Text('Décision : ${report.resolutionNote}', style: secondary),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => context
                      .push(AppRoutes.propertyDetailOf(report.propertyId)),
                  child: const Text('Voir l\'annonce'),
                ),
              ),
              if (report.isOpen) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () => showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      showDragHandle: true,
                      builder: (_) => _ResolveReportSheet(report: report),
                    ),
                    child: const Text('Traiter'),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// Feuille de traitement d'un signalement.
class _ResolveReportSheet extends ConsumerStatefulWidget {
  const _ResolveReportSheet({required this.report});

  final PropertyReport report;

  @override
  ConsumerState<_ResolveReportSheet> createState() =>
      _ResolveReportSheetState();
}

class _ResolveReportSheetState extends ConsumerState<_ResolveReportSheet> {
  final _noteController = TextEditingController();

  /// `true` = signalement fondé, `false` = classé sans suite.
  bool _founded = true;
  bool _unpublish = false;
  bool _sending = false;
  String? _noteError;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final unpublish = _founded && _unpublish;
    if (unpublish && _noteController.text.trim().isEmpty) {
      setState(
        () => _noteError = 'Indiquez le motif du retrait : il sera montré '
            'à l\'annonceur.',
      );
      return;
    }

    final confirmed = await confirmAdminAction(
      context,
      title: unpublish ? 'Retirer l\'annonce ?' : 'Clore ce signalement ?',
      message: unpublish
          ? '« ${widget.report.propertyTitle} » sera retirée du catalogue. '
              'L\'annonceur verra votre motif.'
          : _founded
              ? 'Le signalement sera marqué comme traité. L\'annonce reste '
                  'en ligne.'
              : 'Le signalement sera classé sans suite. L\'annonce reste '
                  'en ligne.',
      confirmLabel: unpublish ? 'Retirer l\'annonce' : 'Confirmer',
      destructive: unpublish,
    );
    if (!confirmed || !mounted) return;

    setState(() => _sending = true);
    final result =
        await ref.read(adminReportsControllerProvider.notifier).resolve(
              ResolveReportParams(
                id: widget.report.id,
                status: _founded ? ReportStatus.traite : ReportStatus.rejete,
                unpublish: unpublish,
                resolutionNote: _noteController.text,
              ),
            );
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
              unpublish
                  ? 'Signalement traité, annonce retirée.'
                  : 'Signalement clos.',
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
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
            Text('Traiter le signalement', style: textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              widget.report.propertyTitle,
              style:
                  textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 8),
            RadioListTile<bool>(
              value: true,
              groupValue: _founded,
              onChanged: (v) => setState(() => _founded = v!),
              title: const Text('Signalement fondé'),
              contentPadding: EdgeInsets.zero,
              dense: true,
              activeColor: AppColors.primary,
            ),
            RadioListTile<bool>(
              value: false,
              groupValue: _founded,
              onChanged: (v) => setState(() {
                _founded = v!;
                _noteError = null;
              }),
              title: const Text('Sans suite'),
              subtitle: const Text('L\'annonce est conforme.'),
              contentPadding: EdgeInsets.zero,
              dense: true,
              activeColor: AppColors.primary,
            ),
            if (_founded)
              SwitchListTile(
                value: _unpublish,
                onChanged: (v) => setState(() {
                  _unpublish = v;
                  _noteError = null;
                }),
                title: const Text('Retirer l\'annonce du catalogue'),
                contentPadding: EdgeInsets.zero,
                dense: true,
                activeColor: AppColors.primary,
              ),
            const SizedBox(height: 8),
            TextField(
              controller: _noteController,
              maxLines: 3,
              maxLength: 1000,
              onChanged: (_) {
                if (_noteError != null) setState(() => _noteError = null);
              },
              decoration: InputDecoration(
                labelText: 'Décision et motif',
                helperText: 'Obligatoire si l\'annonce est retirée.',
                errorText: _noteError,
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _sending ? null : _submit,
                child: Text(_sending ? 'Envoi...' : 'Enregistrer la décision'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
