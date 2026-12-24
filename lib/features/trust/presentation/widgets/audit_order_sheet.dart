import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../properties/domain/entities/property.dart';
import '../../data/trust_demo_store.dart';
import '../../domain/trust_entities.dart';

/// Ouvre le choix du forfait d'audit. Renvoie l'identifiant de la commande
/// créée, ou `null` si l'utilisateur referme la feuille.
Future<int?> showAuditOrderSheet(
  BuildContext context, {
  required Property property,
}) {
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _AuditOrderSheet(property: property),
  );
}

class _AuditOrderSheet extends ConsumerStatefulWidget {
  const _AuditOrderSheet({required this.property});

  final Property property;

  @override
  ConsumerState<_AuditOrderSheet> createState() => _AuditOrderSheetState();
}

class _AuditOrderSheetState extends ConsumerState<_AuditOrderSheet> {
  AuditPackage _selected = TrustDemoStore.packages[1];

  void _confirm() {
    final user = ref.read(authControllerProvider).user;
    if (user == null) return;
    final id = ref
        .read(trustDemoStoreProvider.notifier)
        .order(
          property: widget.property,
          package: _selected,
          requesterId: user.id,
          requesterName: user.displayName,
        );
    Navigator.of(context).pop(id);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.88,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                children: [
                  Text('Audit Estora Check', style: textTheme.titleLarge),
                  const SizedBox(height: 4),
                  Text(
                    'EstoraCI désigne un notaire agréé, qui contrôle votre '
                    'bien et signe son rapport. Vous ne connaîtrez pas son '
                    'identité : c\'est ce qui rend le résultat crédible pour '
                    'les acheteurs.',
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 14),
                  for (final package in TrustDemoStore.packages)
                    _PackageCard(
                      package: package,
                      selected: package == _selected,
                      onTap: () => setState(() => _selected = package),
                    ),
                  Text(
                    'Tarifs indicatifs. Démonstration : le paiement par '
                    'Mobile Money est simulé, rien n\'est débité.',
                    style: textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _confirm,
                  child: Text(
                    'Commander · ${Formatters.fcfa(_selected.price)}',
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PackageCard extends StatelessWidget {
  const _PackageCard({
    required this.package,
    required this.selected,
    required this.onTap,
  });

  final AuditPackage package;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Semantics(
        selected: selected,
        button: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.md),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: selected ? AppColors.acdBg : AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(
                color: selected ? AppColors.primary : AppColors.border,
                width: selected ? 2 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      selected
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_unchecked_rounded,
                      size: 20,
                      color: selected
                          ? AppColors.primary
                          : AppColors.textSecondary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(package.name, style: textTheme.titleMedium),
                    ),
                    Text(
                      Formatters.fcfa(package.price),
                      style: AppTheme.display(size: 15),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text('Délai : ${package.delay}', style: textTheme.bodySmall),
                const SizedBox(height: 6),
                for (final line in package.includes)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.check_rounded,
                          size: 16,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(line, style: textTheme.bodyMedium),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
