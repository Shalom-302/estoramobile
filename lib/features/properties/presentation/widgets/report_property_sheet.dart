import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_theme.dart';
import '../../domain/usecases/property_usecases.dart';
import '../providers/property_providers.dart';

/// Feuille « Signaler cette annonce ».
///
/// Née des avis laissés sur les plateformes d'annonces existantes (biens
/// indisponibles, inexistants, annonces mensongères) : l'acheteur signale,
/// l'équipe EstoraCI tranche et peut retirer l'annonce du catalogue.
class ReportPropertySheet extends ConsumerStatefulWidget {
  const ReportPropertySheet({super.key, required this.propertyId});

  final int propertyId;

  static Future<void> show(BuildContext context, int propertyId) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (_) => ReportPropertySheet(propertyId: propertyId),
    );
  }

  @override
  ConsumerState<ReportPropertySheet> createState() =>
      _ReportPropertySheetState();
}

class _ReportPropertySheetState extends ConsumerState<ReportPropertySheet> {
  /// Libellé affiché → valeur attendue par l'API.
  static const _reasons = <String, String>{
    'indisponible': 'Le bien n\'est plus disponible',
    'informations_fausses': 'Prix, surface ou localisation inexacts',
    'bien_inexistant': 'Le bien n\'existe pas',
    'arnaque': 'Demande d\'argent suspecte',
    'autre': 'Autre raison',
  };

  final _detailsController = TextEditingController();
  String? _reason;
  bool _sending = false;

  @override
  void dispose() {
    _detailsController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final reason = _reason;
    if (reason == null || _sending) return;
    setState(() => _sending = true);
    final result = await ref.read(reportPropertyUseCaseProvider).call(
          ReportPropertyParams(
            propertyId: widget.propertyId,
            reason: reason,
            details: _detailsController.text,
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
          const SnackBar(
            content: Text('Signalement envoyé. Notre équipe vérifie l\'annonce.'),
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
            Text('Signaler cette annonce', style: textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              'Votre signalement reste confidentiel. Une annonce confirmée '
              'comme fausse est retirée du catalogue.',
              style: textTheme.bodyMedium
                  ?.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 8),
            for (final entry in _reasons.entries)
              RadioListTile<String>(
                value: entry.key,
                groupValue: _reason,
                onChanged: (value) => setState(() => _reason = value),
                title: Text(entry.value),
                contentPadding: EdgeInsets.zero,
                dense: true,
                activeColor: AppColors.primary,
              ),
            const SizedBox(height: 8),
            TextField(
              controller: _detailsController,
              maxLines: 3,
              maxLength: 500,
              decoration: const InputDecoration(
                labelText: 'Précisions (facultatif)',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _reason == null || _sending ? null : _submit,
                child: Text(_sending ? 'Envoi...' : 'Envoyer le signalement'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
