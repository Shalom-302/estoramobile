import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_theme.dart';
import '../../../properties/domain/entities/property.dart';
import '../../data/trust_demo_store.dart';
import '../../domain/trust_entities.dart';

/// Couleurs et icône d'un niveau de confiance. La couleur n'est jamais le
/// seul signal : chaque niveau a aussi son icône et son libellé.
({Color bg, Color fg, IconData icon}) trustStyle(TrustLevel level) {
  return switch (level) {
    TrustLevel.audite => (
      bg: AppColors.primary,
      fg: Colors.white,
      icon: Icons.verified_rounded,
    ),
    TrustLevel.dossierComplet => (
      bg: AppColors.acdBg,
      fg: AppColors.acdFg,
      icon: Icons.fact_check_outlined,
    ),
    TrustLevel.declare => (
      bg: AppColors.pendingBg,
      fg: AppColors.pendingFg,
      icon: Icons.info_outline_rounded,
    ),
  };
}

/// Badge du niveau de confiance d'un bien : « Pièces déclarées »,
/// « Dossier complet » ou « Audité ».
class TrustBadge extends ConsumerWidget {
  const TrustBadge({super.key, required this.property});

  final Property property;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(trustDemoStoreProvider);
    final level = ref.read(trustDemoStoreProvider.notifier).levelOf(property);
    final style = trustStyle(level);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: style.bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(style.icon, size: 14, color: style.fg),
          const SizedBox(width: 5),
          Text(
            level.shortLabel,
            style: TextStyle(
              color: style.fg,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Rappel affiché partout où il est question de payer un bien.
class PaymentWarningBanner extends StatelessWidget {
  const PaymentWarningBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.pendingBg,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.shield_outlined,
            size: 18,
            color: AppColors.pendingFg,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Le prix du bien se paie uniquement sur le compte séquestre '
              'du notaire. EstoraCI ne reçoit jamais cet argent, et ne vous '
              'demandera jamais d\'espèces.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.pendingFg,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
