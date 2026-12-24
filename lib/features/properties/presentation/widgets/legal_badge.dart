import 'package:flutter/material.dart';

import '../../../../core/config/app_theme.dart';
import '../../domain/entities/property.dart';

/// Badge du statut juridique d'un bien.
///
/// Trois familles, chacune avec sa couleur ET son libellé (la couleur
/// n'est jamais le seul signal) :
/// - vert   : ACD vérifié ;
/// - or     : Titre Foncier vérifié ;
/// - orange : vérification en cours ou document non contrôlé.
class LegalBadge extends StatelessWidget {
  const LegalBadge({super.key, required this.property});

  final Property property;

  /// Libellé du badge : « ACD vérifié », « Titre Foncier », « ACD en cours »…
  static String labelOf(Property p) {
    switch (p.legalStatus) {
      case LegalStatus.verifie:
        return p.documentType == DocumentType.acd
            ? 'ACD vérifié'
            : p.documentType == DocumentType.titreFoncier
                ? 'Titre Foncier'
                : '${p.documentType.shortLabel} vérifié';
      case LegalStatus.enCours:
        return '${p.documentType.shortLabel} en cours';
      case LegalStatus.nonVerifie:
        return 'Non vérifié';
    }
  }

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg, IconData icon) = switch (property.legalStatus) {
      LegalStatus.verifie
          when property.documentType == DocumentType.titreFoncier =>
        (AppColors.titreFoncierBg, AppColors.titreFoncierFg, Icons.verified_user),
      LegalStatus.verifie =>
        (AppColors.acdBg, AppColors.acdFg, Icons.verified_user),
      _ => (AppColors.pendingBg, AppColors.pendingFg, Icons.hourglass_top_rounded),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 5),
          Text(
            labelOf(property),
            style: TextStyle(
              color: fg,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
