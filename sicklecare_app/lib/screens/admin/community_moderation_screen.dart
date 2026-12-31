import 'package:flutter/material.dart';

import '../../l10n/strings.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/section_card.dart';
import '../../widgets/status_banner.dart';

/// Session-only moderation flow using safe, invented report summaries.
class CommunityModerationScreen extends StatefulWidget {
  const CommunityModerationScreen({super.key});

  @override
  State<CommunityModerationScreen> createState() =>
      _CommunityModerationScreenState();
}

class _CommunityModerationScreenState extends State<CommunityModerationScreen> {
  _ModerationFilter _filter = _ModerationFilter.needsReview;
  final List<_ModerationCase> _cases = [
    const _ModerationCase(
      id: 'moderation-sample-unsafe',
      topic: 'Treatment-related advice',
      topicFr: 'Conseil lié au traitement',
      reportReason: 'Potential unsafe medical guidance',
      reportReasonFr: 'Conseil médical potentiellement dangereux',
      safeSummary:
          'A fictional post was flagged for suggesting treatment changes. Its wording is omitted from this sample.',
      safeSummaryFr:
          'Une publication fictive a été signalée car elle suggérait de modifier un traitement. Son texte n’est pas inclus dans cet exemple.',
    ),
    const _ModerationCase(
      id: 'moderation-sample-privacy',
      topic: 'Privacy concern',
      topicFr: 'Problème de confidentialité',
      reportReason: 'Possible identifying information',
      reportReasonFr: 'Informations potentiellement identifiantes',
      safeSummary:
          'A fictional post was flagged for possible private details. No identifying information is shown here.',
      safeSummaryFr:
          'Une publication fictive a été signalée pour d’éventuelles informations privées. Aucune donnée identifiante n’est affichée ici.',
    ),
    const _ModerationCase(
      id: 'moderation-sample-harassment',
      topic: 'Respectful conversation',
      topicFr: 'Échanges respectueux',
      reportReason: 'Harassment or disrespect',
      reportReasonFr: 'Harcèlement ou manque de respect',
      safeSummary:
          'A fictional reply was reported for disrespectful wording. Exact text is omitted from this sample.',
      safeSummaryFr:
          'Une réponse fictive a été signalée pour un ton irrespectueux. Le texte exact n’est pas inclus dans cet exemple.',
      status: _ModerationStatus.visible,
    ),
  ];

  void _setStatus(_ModerationCase item, _ModerationStatus status) {
    setState(() {
      final index = _cases.indexWhere((candidate) => candidate.id == item.id);
      if (index >= 0) _cases[index] = item.copyWith(status: status);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cases = _cases.where((item) {
      return _filter == _ModerationFilter.all ||
          item.status == _ModerationStatus.pending;
    }).toList();
    final pendingCount =
        _cases.where((item) => item.status == _ModerationStatus.pending).length;

    return Scaffold(
      appBar: AppBar(
        title: Text(l.tr('Community moderation', 'Modération communautaire')),
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
              children: [
                StatusBanner(
                  tone: StatusBannerTone.warning,
                  title: l.tr(
                      'Moderation workflow preview', 'Aperçu de la modération'),
                  message: l.tr(
                    'These cases and report summaries are fictional. Actions only change this screen for this session; no post is published, removed or sent to a moderation service.',
                    'Ces cas et résumés sont fictifs. Les actions ne changent que cet écran pendant la session ; aucune publication n’est diffusée, supprimée ou envoyée à un service de modération.',
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _ModerationCountCard(
                        label: l.tr('Needs review', 'À examiner'),
                        count: pendingCount,
                        icon: Icons.pending_actions_outlined,
                        color: Colors.orange.shade800,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _ModerationCountCard(
                        label: l.tr('Reviewed examples', 'Exemples examinés'),
                        count: _cases.length - pendingCount,
                        icon: Icons.task_alt_outlined,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SegmentedButton<_ModerationFilter>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(
                      value: _ModerationFilter.needsReview,
                      label: Text(l.tr('Needs review', 'À examiner')),
                    ),
                    ButtonSegment(
                      value: _ModerationFilter.all,
                      label:
                          Text(l.tr('All sample cases', 'Tous les exemples')),
                    ),
                  ],
                  selected: {_filter},
                  onSelectionChanged: (values) =>
                      setState(() => _filter = values.first),
                ),
                const SizedBox(height: 14),
                if (cases.isEmpty)
                  EmptyState(
                    icon: Icons.task_alt_outlined,
                    title: l.tr(
                        'Review queue is clear', 'La file de revue est vide'),
                    subtitle: l.tr(
                        'There are no sample reports waiting for review.',
                        'Aucun signalement fictif n’attend une revue.'),
                  )
                else
                  ...cases.map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _ModerationCaseCard(
                        item: item,
                        onApprove: () =>
                            _setStatus(item, _ModerationStatus.visible),
                        onHide: () =>
                            _setStatus(item, _ModerationStatus.hidden),
                        onReturnToQueue: () =>
                            _setStatus(item, _ModerationStatus.pending),
                      ),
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

class _ModerationCaseCard extends StatelessWidget {
  const _ModerationCaseCard({
    required this.item,
    required this.onApprove,
    required this.onHide,
    required this.onReturnToQueue,
  });

  final _ModerationCase item;
  final VoidCallback onApprove;
  final VoidCallback onHide;
  final VoidCallback onReturnToQueue;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final statusLabel = switch (item.status) {
      _ModerationStatus.pending => l.tr('Needs review', 'À examiner'),
      _ModerationStatus.visible =>
        l.tr('Visible · sample', 'Visible · exemple'),
      _ModerationStatus.hidden => l.tr('Hidden · sample', 'Masquée · exemple'),
    };
    final statusColor = switch (item.status) {
      _ModerationStatus.pending => Colors.orange.shade800,
      _ModerationStatus.visible => Colors.green.shade800,
      _ModerationStatus.hidden => cs.onSurfaceVariant,
    };

    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                backgroundColor: statusColor.withValues(alpha: .1),
                child: Icon(Icons.forum_outlined, color: statusColor),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.fr ? item.topicFr : item.topic,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 3),
                    Text(l.fr ? item.reportReasonFr : item.reportReason),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: cs.surfaceContainerLow,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(l.fr ? item.safeSummaryFr : item.safeSummary),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: .1),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  statusLabel,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: statusColor,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
              Text(l.tr('Fictional reporter · sample',
                  'Signalement fictif · exemple')),
            ],
          ),
          const SizedBox(height: 12),
          if (item.status == _ModerationStatus.pending)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: onApprove,
                  icon: const Icon(Icons.visibility_outlined),
                  label: Text(l.tr('Keep visible', 'Garder visible')),
                ),
                FilledButton.tonalIcon(
                  onPressed: onHide,
                  icon: const Icon(Icons.visibility_off_outlined),
                  label: Text(l.tr('Hide sample', 'Masquer l’exemple')),
                ),
              ],
            )
          else
            SizedBox(
              width: double.infinity,
              child: TextButton.icon(
                onPressed: onReturnToQueue,
                icon: const Icon(Icons.undo_rounded),
                label: Text(l.tr('Return to review queue',
                    'Remettre dans la file de revue')),
              ),
            ),
        ],
      ),
    );
  }
}

class _ModerationCountCard extends StatelessWidget {
  const _ModerationCountCard({
    required this.label,
    required this.count,
    required this.icon,
    required this.color,
  });

  final String label;
  final int count;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => SectionCard(
        padding: const EdgeInsets.all(13),
        child: Row(
          children: [
            Icon(icon, color: color),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('$count', style: Theme.of(context).textTheme.titleLarge),
                  Text(label, maxLines: 2, overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          ],
        ),
      );
}

enum _ModerationFilter { needsReview, all }

enum _ModerationStatus { pending, visible, hidden }

class _ModerationCase {
  const _ModerationCase({
    required this.id,
    required this.topic,
    required this.topicFr,
    required this.reportReason,
    required this.reportReasonFr,
    required this.safeSummary,
    required this.safeSummaryFr,
    this.status = _ModerationStatus.pending,
  });

  final String id;
  final String topic;
  final String topicFr;
  final String reportReason;
  final String reportReasonFr;
  final String safeSummary;
  final String safeSummaryFr;
  final _ModerationStatus status;

  _ModerationCase copyWith({_ModerationStatus? status}) => _ModerationCase(
        id: id,
        topic: topic,
        topicFr: topicFr,
        reportReason: reportReason,
        reportReasonFr: reportReasonFr,
        safeSummary: safeSummary,
        safeSummaryFr: safeSummaryFr,
        status: status ?? this.status,
      );
}
