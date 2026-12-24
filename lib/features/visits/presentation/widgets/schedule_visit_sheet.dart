import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/config/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/phone.dart';
import '../../../properties/domain/entities/property.dart';
import '../../domain/entities/visit.dart';
import '../controllers/visits_controller.dart';

/// Ouvre la feuille de planification d'une visite pour [property].
///
/// [mode] décide du parcours : visite sur place, ou visite vidéo WhatsApp
/// (dans ce cas, la confirmation propose d'ouvrir WhatsApp avec un message
/// pré-rempli pour le collaborateur).
Future<void> showScheduleVisitSheet(
  BuildContext context, {
  required Property property,
  required VisitMode mode,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _ScheduleVisitSheet(property: property, mode: mode),
  );
}

class _ScheduleVisitSheet extends ConsumerStatefulWidget {
  const _ScheduleVisitSheet({required this.property, required this.mode});

  final Property property;
  final VisitMode mode;

  @override
  ConsumerState<_ScheduleVisitSheet> createState() =>
      _ScheduleVisitSheetState();
}

class _ScheduleVisitSheetState extends ConsumerState<_ScheduleVisitSheet> {
  /// Créneaux proposés (heure de début).
  static const _slots = [9, 11, 14, 16];

  late final List<DateTime> _days;
  late DateTime _day;
  int _hour = _slots.first;
  bool _submitting = false;
  String? _error;
  Visit? _confirmed;

  bool get _isVideo => widget.mode == VisitMode.videoWhatsapp;

  @override
  void initState() {
    super.initState();
    // Les 7 prochains jours, à partir de demain.
    final today = DateUtils.dateOnly(DateTime.now());
    _days = List.generate(7, (i) => today.add(Duration(days: i + 1)));
    _day = _days.first;
  }

  DateTime get _scheduledAt =>
      DateTime(_day.year, _day.month, _day.day, _hour);

  Future<void> _submit() async {
    setState(() {
      _submitting = true;
      _error = null;
    });

    final result = await ref.read(visitsControllerProvider(false).notifier).requestVisit(
          propertyId: widget.property.id,
          mode: widget.mode,
          scheduledAt: _scheduledAt,
        );

    if (!mounted) return;
    setState(() {
      _submitting = false;
      result.match(
        (failure) => _error = failure.message,
        (visit) => _confirmed = visit,
      );
    });
  }

  /// Ouvre WhatsApp sur la conversation du collaborateur, message pré-rempli.
  Future<void> _openWhatsApp() async {
    final phone = widget.property.collaborator.phone;
    if (phone == null) return;
    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    final message = 'Bonjour, je souhaite une visite vidéo du bien '
        '« ${widget.property.title} » (${widget.property.place}) le '
        '${Formatters.dateTime(_scheduledAt)}. Demande envoyée via EstoraCI.';
    final uri = Uri.parse(
      'https://wa.me/$digits?text=${Uri.encodeComponent(message)}',
    );
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'WhatsApp n\'a pas pu s\'ouvrir. Numéro : ${formatPhone(phone)}',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        // Laisse la place au clavier si jamais il s'ouvre.
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          20 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child: _confirmed == null ? _buildForm(context) : _buildConfirmation(context),
        ),
      ),
    );
  }

  Widget _buildForm(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      key: const ValueKey('form'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          _isVideo ? 'Visite vidéo WhatsApp' : 'Planifier une visite',
          style: textTheme.titleLarge,
        ),
        const SizedBox(height: 4),
        Text(
          _isVideo
              ? '${widget.property.collaborator.fullName} vous montre le bien '
                  'en direct, depuis le terrain.'
              : '${widget.property.collaborator.fullName} vous accueille sur '
                  'place à ${widget.property.place}.',
          style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 18),
        Text('Jour', style: textTheme.labelLarge),
        const SizedBox(height: 8),
        SizedBox(
          height: 48,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _days.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final day = _days[index];
              return ChoiceChip(
                label: Text(Formatters.shortDay(day)),
                selected: day == _day,
                onSelected: (_) => setState(() => _day = day),
              );
            },
          ),
        ),
        const SizedBox(height: 16),
        Text('Heure (heure d\'Abidjan)', style: textTheme.labelLarge),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final hour in _slots)
              ChoiceChip(
                label: Text('${hour.toString().padLeft(2, '0')}:00'),
                selected: hour == _hour,
                onSelected: (_) => setState(() => _hour = hour),
              ),
          ],
        ),
        if (_error != null) ...[
          const SizedBox(height: 14),
          Text(_error!, style: const TextStyle(color: AppColors.error)),
        ],
        const SizedBox(height: 20),
        FilledButton(
          onPressed: _submitting ? null : _submit,
          child: _submitting
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Text('Demander le ${Formatters.dateTime(_scheduledAt)}'),
        ),
      ],
    );
  }

  Widget _buildConfirmation(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final visit = _confirmed!;
    return Column(
      key: const ValueKey('done'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Align(
          child: CircleAvatar(
            radius: 30,
            backgroundColor: AppColors.acdBg,
            child: Icon(Icons.check_rounded, color: AppColors.acdFg, size: 32),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'Demande enregistrée',
          textAlign: TextAlign.center,
          style: textTheme.titleLarge,
        ),
        const SizedBox(height: 6),
        Text(
          '${visit.mode.label} le ${Formatters.dateTime(visit.scheduledAt)}. '
          '${widget.property.collaborator.fullName} doit encore confirmer le '
          'créneau : suivez la demande dans l\'onglet Visites.',
          textAlign: TextAlign.center,
          style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 20),
        if (_isVideo && widget.property.collaborator.phone != null) ...[
          FilledButton.icon(
            onPressed: _openWhatsApp,
            icon: const Icon(Icons.chat_rounded),
            label: const Text('Prévenir sur WhatsApp'),
          ),
          const SizedBox(height: 10),
        ],
        OutlinedButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Fermer'),
        ),
      ],
    );
  }
}
