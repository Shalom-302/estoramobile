import 'package:flutter/material.dart';

import '../../../trust/presentation/widgets/trust_badge.dart';
import '../../domain/entities/property.dart';

/// Badge d'un bien. Depuis la V2, il affiche le NIVEAU DE CONFIANCE
/// (voir [TrustBadge]) ; [labelOf] garde l'ancien libellé de la V1.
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
  Widget build(BuildContext context) => TrustBadge(property: property);
}
