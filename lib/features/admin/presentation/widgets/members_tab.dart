import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fpdart/fpdart.dart';

import '../../../../core/config/app_theme.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/phone.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../../collaborator/presentation/widgets/dashboard_widgets.dart';
import '../../domain/entities/admin_entities.dart';
import '../controllers/admin_controllers.dart';
import 'admin_common.dart';

/// Onglet « Membres » : recherche, rôle et certification.
class MembersTab extends ConsumerStatefulWidget {
  const MembersTab({super.key});

  @override
  ConsumerState<MembersTab> createState() => _MembersTabState();
}

class _MembersTabState extends ConsumerState<MembersTab> {
  final _searchController = TextEditingController();
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  /// Attend la fin de la frappe avant d'interroger le serveur.
  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (!mounted) return;
      ref.read(adminMemberQueryProvider.notifier).state = value.trim();
    });
    setState(() {}); // affiche ou masque le bouton « effacer »
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(adminMembersControllerProvider);
    final controller = ref.read(adminMembersControllerProvider.notifier);
    final query = ref.watch(adminMemberQueryProvider);

    final search = TextField(
      controller: _searchController,
      onChanged: _onSearchChanged,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: 'Nom ou numéro',
        prefixIcon: const Icon(Icons.search_rounded),
        suffixIcon: _searchController.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Effacer la recherche',
                icon: const Icon(Icons.close_rounded),
                onPressed: () {
                  _searchController.clear();
                  _onSearchChanged('');
                },
              ),
      ),
    );

    return RefreshIndicator(
      onRefresh: controller.refresh,
      child: state.when(
        loading: () => AdminScrollable(
          children: [search, const SizedBox(height: 60), const LoadingSpinner()],
        ),
        error: (error, _) => AdminScrollable(
          children: [
            search,
            ErrorView(error: error, onRetry: controller.refresh),
          ],
        ),
        data: (members) => AdminScrollable(
          children: [
            search,
            const SizedBox(height: 12),
            if (members.isEmpty)
              EmptyState(
                icon: Icons.group_outlined,
                title: 'Aucun membre trouvé',
                message: query.isEmpty
                    ? 'Les comptes créés dans l\'application apparaissent ici.'
                    : 'Aucun résultat pour « $query ». Essayez un autre nom '
                        'ou un numéro.',
              )
            else
              for (final member in members) ...[
                _MemberCard(member: member),
                const SizedBox(height: 10),
              ],
          ],
        ),
      ),
    );
  }
}

class _MemberCard extends ConsumerWidget {
  const _MemberCard({required this.member});

  final Member member;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final isMe = ref.watch(authControllerProvider).user?.id == member.id;
    final secondary =
        textTheme.bodySmall?.copyWith(color: AppColors.textSecondary);

    return AdminCard(
      onTap: () => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (_) => _MemberSheet(memberId: member.id, isMe: isMe),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isMe ? '${member.name} (vous)' : member.name,
                  style: textTheme.titleSmall,
                ),
                if ((member.phone ?? '').isNotEmpty)
                  Text(formatPhone(member.phone), style: secondary),
                if (member.joinedAt != null)
                  Text(
                    'Inscrit le ${Formatters.date(member.joinedAt!)}',
                    style: secondary,
                  ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    StatusPill(
                      label: member.role.label,
                      background: member.isAdmin
                          ? AppColors.titreFoncierBg
                          : AppColors.border,
                      foreground: member.isAdmin
                          ? AppColors.titreFoncierFg
                          : AppColors.ink,
                    ),
                    if (member.isCertified)
                      const StatusPill(
                        label: 'Certifié',
                        background: AppColors.acdBg,
                        foreground: AppColors.acdFg,
                      ),
                    if (!member.isActive)
                      const StatusPill(
                        label: 'Compte désactivé',
                        background: Color(0xFFFBE4E2),
                        foreground: AppColors.error,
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

/// Feuille d'un membre : rôle et certification.
///
/// Elle relit le membre dans la liste à chaque changement : ce qui est
/// affiché est toujours ce que le serveur a confirmé.
class _MemberSheet extends ConsumerStatefulWidget {
  const _MemberSheet({required this.memberId, required this.isMe});

  final int memberId;
  final bool isMe;

  @override
  ConsumerState<_MemberSheet> createState() => _MemberSheetState();
}

class _MemberSheetState extends ConsumerState<_MemberSheet> {
  bool _sending = false;

  Future<void> _setRole(Member member, MemberRole role) async {
    if (role == member.role) return;
    final confirmed = await confirmAdminAction(
      context,
      title: 'Changer le rôle ?',
      message: role == MemberRole.admin
          ? '${member.name} aura tous les droits de l\'administration : '
              'vérifier les annonces, activer les abonnements, gérer les '
              'membres.'
          : '${member.name} passera de « ${member.role.label} » à '
              '« ${role.label} ».',
      confirmLabel: 'Confirmer',
      destructive: role == MemberRole.admin,
    );
    if (!confirmed || !mounted) return;
    await _run(
      () => ref
          .read(adminMembersControllerProvider.notifier)
          .setRole(id: member.id, role: role),
      success: 'Rôle mis à jour : ${role.label}.',
    );
  }

  Future<void> _setCertification(Member member, bool isCertified) async {
    final confirmed = await confirmAdminAction(
      context,
      title: isCertified
          ? 'Certifier ce collaborateur ?'
          : 'Retirer la certification ?',
      message: isCertified
          ? 'Le badge « certifié » sera affiché sur toutes les annonces de '
              '${member.name}. À accorder après contrôle de son identité.'
          : 'Le badge « certifié » disparaîtra des annonces de ${member.name}.',
      confirmLabel: isCertified ? 'Certifier' : 'Retirer',
      destructive: !isCertified,
    );
    if (!confirmed || !mounted) return;
    await _run(
      () => ref
          .read(adminMembersControllerProvider.notifier)
          .setCertification(id: member.id, isCertified: isCertified),
      success: isCertified ? 'Collaborateur certifié.' : 'Certification retirée.',
    );
  }

  Future<void> _run(
    Future<Either<Failure, Member>> Function() action, {
    required String success,
  }) async {
    setState(() => _sending = true);
    final result = await action();
    if (!mounted) return;
    setState(() => _sending = false);
    final messenger = ScaffoldMessenger.of(context);
    result.fold(
      // Refus du serveur (ex. retirer son propre accès) : son message est
      // affiché tel quel.
      (failure) => messenger.showSnackBar(
        SnackBar(content: Text(failure.message)),
      ),
      (_) => messenger.showSnackBar(SnackBar(content: Text(success))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final member = ref
        .watch(adminMembersControllerProvider)
        .valueOrNull
        ?.where((m) => m.id == widget.memberId)
        .firstOrNull;

    if (member == null) {
      return const SafeArea(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('Ce membre n\'est plus dans la liste.'),
        ),
      );
    }

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(member.name, style: textTheme.titleLarge),
            if ((member.phone ?? '').isNotEmpty)
              Text(
                formatPhone(member.phone),
                style: textTheme.bodyMedium
                    ?.copyWith(color: AppColors.textSecondary),
              ),
            const SizedBox(height: 12),
            Text('Rôle', style: textTheme.labelLarge),
            if (widget.isMe)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'C\'est votre compte : vous ne pouvez pas retirer votre '
                  'propre accès administrateur.',
                  style: textTheme.bodySmall
                      ?.copyWith(color: AppColors.textSecondary),
                ),
              ),
            for (final role in MemberRole.values)
              RadioListTile<MemberRole>(
                value: role,
                groupValue: member.role,
                onChanged: _sending ? null : (value) => _setRole(member, value!),
                title: Text(role.label),
                contentPadding: EdgeInsets.zero,
                dense: true,
                activeColor: AppColors.primary,
              ),
            const Divider(),
            SwitchListTile(
              value: member.isCertified,
              onChanged: _sending || !member.canBeCertified
                  ? null
                  : (value) => _setCertification(member, value),
              title: const Text('Collaborateur certifié'),
              subtitle: Text(
                member.canBeCertified
                    ? 'Identité et activité contrôlées par EstoraCI.'
                    : 'Réservé aux collaborateurs et agents terrain.',
              ),
              contentPadding: EdgeInsets.zero,
              activeColor: AppColors.primary,
            ),
            if (_sending)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: LinearProgressIndicator(),
              ),
          ],
        ),
      ),
    );
  }
}
