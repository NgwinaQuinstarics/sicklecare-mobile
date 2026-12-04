import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/strings.dart';
import '../../models/health_tracking.dart';
import '../../providers/care_ui_provider.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/section_card.dart';
import '../../widgets/status_banner.dart';

/// Consolidated UI timeline for mock health, medication and hydration events.
class HealthTimelineScreen extends StatefulWidget {
  const HealthTimelineScreen({super.key, this.initialFilter});

  final HealthTimelineEventType? initialFilter;

  @override
  State<HealthTimelineScreen> createState() => _HealthTimelineScreenState();
}

class _HealthTimelineScreenState extends State<HealthTimelineScreen> {
  late HealthTimelineEventType? _filter;

  @override
  void initState() {
    super.initState();
    _filter = widget.initialFilter;
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final care = context.watch<CareUiProvider>();
    final events = care.timeline
        .where((event) => _filter == null || event.type == _filter)
        .toList(growable: false);
    return Scaffold(
      appBar: AppBar(
        title: Text(l.tr('Health timeline', 'Chronologie de santé')),
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              key: const Key('health-timeline-list'),
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 30),
              children: [
                StatusBanner(
                  tone: StatusBannerTone.info,
                  title:
                      l.tr('Your health timeline', 'Ta chronologie de santé'),
                  message: l.tr(
                    'This is a local visual history. The app will need an agreed health-data and consent model before connecting events to a clinical record.',
                    'Il s’agit d’un historique visuel local. Un modèle validé de données de santé et de consentement sera nécessaire avant de relier les événements à un dossier clinique.',
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  l.tr('Filter events', 'Filtrer les événements'),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(l.tr('All', 'Tous')),
                          selected: _filter == null,
                          onSelected: (_) => setState(() => _filter = null),
                        ),
                      ),
                      for (final type in HealthTimelineEventType.values)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(_timelineTypeLabel(context, type)),
                            selected: _filter == type,
                            onSelected: (selected) => setState(
                                () => _filter = selected ? type : null),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                if (events.isEmpty)
                  EmptyState(
                    icon: Icons.timeline_outlined,
                    title: _emptyTimelineTitle(context, _filter),
                    subtitle: l.tr(
                      'Log symptoms, hydration, medicines or a crisis to build the timeline.',
                      'Note des symptômes, de l’hydratation, des médicaments ou une crise pour construire la chronologie.',
                    ),
                  )
                else
                  _Timeline(events: events),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Timeline extends StatelessWidget {
  const _Timeline({required this.events});

  final List<HealthTimelineEvent> events;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var index = 0; index < events.length; index++)
          _TimelineItem(
            event: events[index],
            isLast: index == events.length - 1,
          ),
      ],
    );
  }
}

class _TimelineItem extends StatelessWidget {
  const _TimelineItem({required this.event, required this.isLast});

  final HealthTimelineEvent event;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final visual = _visualFor(event.type, cs);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 46,
            child: Column(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: visual.$2.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(visual.$1, size: 18, color: visual.$2),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: cs.outlineVariant,
                      margin: const EdgeInsets.symmetric(vertical: 5),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: SectionCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            _timelineEventTitle(context, event),
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ),
                        if (event.severity != null)
                          _SeverityChip(severity: event.severity!),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _formatTimestamp(context, event.occurredAt),
                      style: TextStyle(
                        color: cs.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                    if (event.description.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(_timelineEventDescription(context, event),
                          style: const TextStyle(height: 1.35)),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  (IconData, Color) _visualFor(HealthTimelineEventType type, ColorScheme cs) {
    return switch (type) {
      HealthTimelineEventType.symptom => (
          Icons.healing_outlined,
          Colors.orange.shade800
        ),
      HealthTimelineEventType.crisis => (
          Icons.monitor_heart_outlined,
          cs.error
        ),
      HealthTimelineEventType.medication => (
          Icons.medication_outlined,
          cs.primary
        ),
      HealthTimelineEventType.hydration => (
          Icons.water_drop_outlined,
          Colors.blue.shade700
        ),
      HealthTimelineEventType.appointment => (
          Icons.calendar_month_outlined,
          Colors.green.shade700
        ),
      HealthTimelineEventType.note => (
          Icons.note_alt_outlined,
          cs.onSurfaceVariant
        ),
    };
  }
}

class _SeverityChip extends StatelessWidget {
  const _SeverityChip({required this.severity});

  final int severity;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final color = severity >= 8
        ? cs.error
        : severity >= 5
            ? Colors.orange.shade800
            : cs.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        '$severity / 10',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}

String _timelineTypeLabel(BuildContext context, HealthTimelineEventType type) {
  final l = context.l10n;
  return switch (type) {
    HealthTimelineEventType.symptom => l.tr('Symptom', 'Symptôme'),
    HealthTimelineEventType.crisis => l.tr('Pain crisis', 'Crise douloureuse'),
    HealthTimelineEventType.medication => l.tr('Medication', 'Médicament'),
    HealthTimelineEventType.hydration => l.tr('Hydration', 'Hydratation'),
    HealthTimelineEventType.appointment => l.tr('Appointment', 'Rendez-vous'),
    HealthTimelineEventType.note => l.tr('Health note', 'Note de santé'),
  };
}

String _emptyTimelineTitle(
  BuildContext context,
  HealthTimelineEventType? filter,
) {
  final l = context.l10n;
  if (filter == null) {
    return l.tr('No events yet', 'Aucun événement pour le moment');
  }
  if (!l.fr) {
    return 'No ${filter.label.toLowerCase()} events yet';
  }
  return switch (filter) {
    HealthTimelineEventType.symptom => 'Aucun symptôme pour le moment',
    HealthTimelineEventType.crisis => 'Aucune crise douloureuse pour le moment',
    HealthTimelineEventType.medication =>
      'Aucun événement de médicament pour le moment',
    HealthTimelineEventType.hydration =>
      'Aucun événement d’hydratation pour le moment',
    HealthTimelineEventType.appointment => 'Aucun rendez-vous pour le moment',
    HealthTimelineEventType.note => 'Aucune note de santé pour le moment',
  };
}

String _timelineEventTitle(BuildContext context, HealthTimelineEvent event) {
  final l = context.l10n;
  if (!l.fr) return event.title;
  return switch (event.title) {
    'Hydration logged' => 'Hydratation enregistrée',
    'Medication reminder completed' => 'Rappel de médicament effectué',
    'Pain crisis resolved' => 'Crise douloureuse résolue',
    'Pain crisis logged' => 'Crise douloureuse enregistrée',
    'Pain crisis recorded' => 'Crise douloureuse notée',
    'Pain crisis marked as ended' => 'Crise douloureuse marquée comme terminée',
    'Appointment request saved for this session' =>
      'Demande de rendez-vous enregistrée pour cette session',
    'Symptom check-in' => 'Suivi des symptômes',
    _ => _localizedMedicationEventTitle(event.title),
  };
}

String _localizedMedicationEventTitle(String title) {
  const marker = ' marked as ';
  final markerIndex = title.lastIndexOf(marker);
  if (markerIndex <= 0) return title;
  final medicationName = title.substring(0, markerIndex);
  final status = title.substring(markerIndex + marker.length);
  final frenchStatus = switch (status) {
    'taken' => 'prise',
    'skipped' => 'ignorée',
    'missed' => 'manquée',
    _ => status,
  };
  return '$medicationName : dose $frenchStatus';
}

String _timelineEventDescription(
  BuildContext context,
  HealthTimelineEvent event,
) {
  final l = context.l10n;
  final description = event.description;
  if (!l.fr || description.isEmpty) return description;
  final hydrationMatch =
      RegExp(r"^(\d+) ml added to today's goal\.$").firstMatch(description);
  if (hydrationMatch != null) {
    return '${hydrationMatch.group(1)} ml ajoutés à l’objectif du jour.';
  }
  return switch (description) {
    'Example timeline item.' => 'Élément de chronologie de démonstration.',
    'Example entry for the health-history interface.' =>
      'Entrée de démonstration pour l’interface d’historique de santé.',
    'Marked as ended for this session.' =>
      'Marquée comme terminée pour cette session.',
    _
        when description
            .endsWith(' · Saved for this session. Not sent to a care team.') =>
      '${description.substring(0, description.length - ' · Saved for this session. Not sent to a care team.'.length)} · Enregistrée pour cette session. Non envoyée à une équipe de soins.',
    _ => description,
  };
}

String _formatTimestamp(BuildContext context, DateTime value) {
  const englishMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  const frenchMonths = [
    'janv.',
    'févr.',
    'mars',
    'avr.',
    'mai',
    'juin',
    'juil.',
    'août',
    'sept.',
    'oct.',
    'nov.',
    'déc.',
  ];
  final isFrench = context.l10n.fr;
  final months = isFrench ? frenchMonths : englishMonths;
  final hour = value.hour.toString().padLeft(2, '0');
  final minute = value.minute.toString().padLeft(2, '0');
  return isFrench
      ? '${value.day} ${months[value.month - 1]} · $hour:$minute'
      : '${months[value.month - 1]} ${value.day} · $hour:$minute';
}
