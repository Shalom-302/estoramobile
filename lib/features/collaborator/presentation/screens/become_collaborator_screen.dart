import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_theme.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../domain/usecases/collaborator_usecases.dart';
import '../providers/collaborator_providers.dart';

/// Écran montré aux acheteurs dans l'onglet « Espace pro » : il explique le
/// rôle de collaborateur et permet d'OUVRIR son espace pro tout de suite.
///
/// L'ouverture appelle `POST /collaborator/join`, puis on relit le profil :
/// le rôle `collaborateur` apparaît et l'onglet affiche le tableau de bord.
/// La certification (badge) reste, elle, accordée par l'équipe EstoraCI.
class BecomeCollaboratorScreen extends ConsumerStatefulWidget {
  const BecomeCollaboratorScreen({super.key});

  @override
  ConsumerState<BecomeCollaboratorScreen> createState() =>
      _BecomeCollaboratorScreenState();
}

class _BecomeCollaboratorScreenState
    extends ConsumerState<BecomeCollaboratorScreen> {
  final _agency = TextEditingController();
  final _zone = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _agency.dispose();
    _zone.dispose();
    super.dispose();
  }

  Future<void> _join() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _submitting = true;
      _error = null;
    });

    final result = await ref
        .read(joinCollaboratorUseCaseProvider)
        .call(JoinParams(agencyName: _agency.text, zone: _zone.text));
    if (!mounted) return;

    await result.match(
      (failure) async => setState(() {
        _submitting = false;
        _error = failure.message;
      }),
      // Les rôles renvoyés sont appliqués aussitôt, puis `/auth/me` est
      // relu : l'onglet bascule de lui-même sur le tableau de bord.
      (roles) => ref.read(authControllerProvider.notifier).applyRoles(roles),
    );
    if (mounted && _submitting) setState(() => _submitting = false);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    const steps = [
      (
        Icons.rocket_launch_outlined,
        'Ouvrez votre espace pro',
        'Immédiat et sans engagement, avec votre compte actuel.',
      ),
      (
        Icons.home_work_outlined,
        'Publiez vos biens',
        'Chaque annonce est vérifiée par EstoraCI avant sa mise en ligne.',
      ),
      (
        Icons.workspace_premium_outlined,
        'Obtenez le badge certifié',
        'Attribué par EstoraCI après vérification de votre identité.',
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Espace pro')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Text(
            'Devenez collaborateur immobilier',
            style: textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(
            'Apporteurs d\'affaires et agences publient des biens vérifiés, '
            'suivent leurs clients et leurs commissions.',
            style: textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 20),
          for (var i = 0; i < steps.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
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
                      child: Icon(steps[i].$1, color: AppColors.primary),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${i + 1}. ${steps[i].$2}',
                            style: textTheme.titleMedium,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            steps[i].$3,
                            style: textTheme.bodyMedium
                                ?.copyWith(color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 8),
          TextField(
            controller: _agency,
            enabled: !_submitting,
            maxLength: 160,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Agence ou société (facultatif)',
              counterText: '',
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _zone,
            enabled: !_submitting,
            maxLength: 160,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(
              labelText: 'Zone couverte (facultatif)',
              hintText: 'Ex. Cocody, Bingerville',
              counterText: '',
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Semantics(
              liveRegion: true,
              child: Text(
                _error!,
                style: const TextStyle(color: AppColors.error),
              ),
            ),
          ],
          const SizedBox(height: 18),
          FilledButton(
            onPressed: _submitting ? null : _join,
            child: _submitting
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Ouvrir mon espace pro'),
          ),
        ],
      ),
    );
  }
}
