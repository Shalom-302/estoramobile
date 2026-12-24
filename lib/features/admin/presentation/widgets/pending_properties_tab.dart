import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../properties/domain/entities/property.dart';
import '../../../properties/presentation/widgets/property_illustration.dart';
import '../controllers/admin_controllers.dart';
import '../screens/property_review_screen.dart';
import 'admin_common.dart';

/// Onglet « Annonces » : file des annonces à vérifier.
class PendingPropertiesTab extends ConsumerWidget {
  const PendingPropertiesTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(pendingPropertiesControllerProvider);
    final controller = ref.read(pendingPropertiesControllerProvider.notifier);

    return RefreshIndicator(
      onRefresh: controller.refresh,
      child: state.when(
        loading: () => const LoadingSpinner(),
        error: (error, _) => AdminScrollable(
          children: [ErrorView(error: error, onRetry: controller.refresh)],
        ),
        data: (properties) => properties.isEmpty
            ? const AdminScrollable(
                children: [
                  EmptyState(
                    icon: Icons.task_alt_rounded,
                    title: 'Aucune annonce en attente',
                    message:
                        'Toutes les annonces soumises ont été traitées. '
                        'Tirez vers le bas pour actualiser.',
                  ),
                ],
              )
            : AdminScrollable(
                children: [
                  Text(
                    'Les plus anciennes en premier. Aucune annonce n\'est '
                    'publiée sans votre décision.',
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 12),
                  for (final property in properties) ...[
                    _PendingCard(property: property),
                    const SizedBox(height: 10),
                  ],
                ],
              ),
      ),
    );
  }
}

class _PendingCard extends StatelessWidget {
  const _PendingCard({required this.property});

  final Property property;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final hasDocuments = property.documentsCount > 0;

    return AdminCard(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => PropertyReviewScreen(property: property),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            child: SizedBox(
              width: 76,
              height: 76,
              child: PropertyIllustration(
                kind: property.kind,
                seed: property.id.hashCode,
                photoUrl:
                    property.photos.isEmpty ? null : property.photos.first,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  property.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleSmall,
                ),
                const SizedBox(height: 2),
                Text(
                  '${property.place} · ${Formatters.fcfa(property.price)}',
                  style: textTheme.bodySmall
                      ?.copyWith(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 2),
                Text(
                  'Par ${property.collaborator.fullName} · '
                  'soumise le ${Formatters.date(property.createdAt)}',
                  style: textTheme.bodySmall
                      ?.copyWith(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(
                      hasDocuments
                          ? Icons.description_outlined
                          : Icons.warning_amber_rounded,
                      size: 15,
                      color: hasDocuments
                          ? AppColors.acdFg
                          : AppColors.pendingFg,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        hasDocuments
                            ? '${property.documentType.shortLabel} · '
                                '${property.documentsCount} justificatif'
                                '${property.documentsCount > 1 ? 's' : ''}'
                            : 'Aucun justificatif joint',
                        style: textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: hasDocuments
                              ? AppColors.acdFg
                              : AppColors.pendingFg,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
        ],
      ),
    );
  }
}
