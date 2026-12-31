import 'package:flutter/material.dart';

import '../../l10n/strings.dart';
import '../../widgets/section_card.dart';
import '../../widgets/status_banner.dart';
import '../care/education_library_screen.dart';

/// Editorial and clinical review checklist without fabricated source records.
class EducationGovernanceScreen extends StatelessWidget {
  const EducationGovernanceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final topics = [
      _PlannedTopic(
        icon: Icons.event_note_outlined,
        title: l.tr('Visit preparation', 'Préparation des visites'),
        summary: l.tr('Question planning and care conversations.',
            'Préparation des questions et échanges de soins.'),
      ),
      _PlannedTopic(
        icon: Icons.checklist_outlined,
        title: l.tr('Everyday check-ins', 'Suivi au quotidien'),
        summary: l.tr('Personal observations for future discussions.',
            'Observations personnelles pour les prochains échanges.'),
      ),
      _PlannedTopic(
        icon: Icons.medication_outlined,
        title: l.tr('Medicine questions', 'Questions sur les médicaments'),
        summary: l.tr('Preparing questions for a prescriber or pharmacist.',
            'Préparation des questions au prescripteur ou au pharmacien.'),
      ),
      _PlannedTopic(
        icon: Icons.people_outline,
        title: l.tr('Support and privacy', 'Soutien et confidentialité'),
        summary: l.tr('Planning a trusted support circle.',
            'Préparation d’un cercle de soutien de confiance.'),
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(
            l.tr('Education content review', 'Revue des contenus éducatifs')),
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
                  title: l.tr('Clinical review still required',
                      'Validation clinique toujours requise'),
                  message: l.tr(
                    'No clinical sources or reviewer records are connected. These topics remain planning previews and must not be marked approved from this screen.',
                    'Aucune source clinique ni fiche de relecteur n’est connectée. Ces thèmes restent des aperçus de préparation et ne peuvent pas être déclarés approuvés depuis cet écran.',
                  ),
                ),
                const SizedBox(height: 16),
                SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                          l.tr('Publication checklist',
                              'Liste de contrôle avant publication'),
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 10),
                      _ChecklistRow(
                          text: l.tr(
                              'Attach an authoritative clinical source and its review date.',
                              'Joindre une source clinique de référence et sa date de revue.')),
                      _ChecklistRow(
                          text: l.tr(
                              'Record a qualified clinical reviewer and editorial owner.',
                              'Enregistrer un relecteur clinique qualifié et un responsable éditorial.')),
                      _ChecklistRow(
                          text: l.tr(
                              'Review reading level, language quality and accessibility.',
                              'Vérifier le niveau de lecture, la qualité linguistique et l’accessibilité.')),
                      _ChecklistRow(
                          text: l.tr(
                              'Set a next review date before content is published.',
                              'Fixer la prochaine date de revue avant publication.'),
                          showDivider: false),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Text(l.tr('Planned topics', 'Thèmes prévus'),
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        )),
                const SizedBox(height: 8),
                ...topics.map((topic) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _PlannedTopicCard(topic: topic),
                    )),
                const SizedBox(height: 6),
                OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const EducationLibraryScreen(),
                    ),
                  ),
                  icon: const Icon(Icons.menu_book_outlined),
                  label: Text(l.tr('Open learner-facing preview',
                      'Ouvrir l’aperçu apprenant')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PlannedTopic {
  const _PlannedTopic({
    required this.icon,
    required this.title,
    required this.summary,
  });

  final IconData icon;
  final String title;
  final String summary;
}

class _PlannedTopicCard extends StatelessWidget {
  const _PlannedTopicCard({required this.topic});

  final _PlannedTopic topic;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return SectionCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(topic.icon, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(topic.title,
                    style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 3),
                Text(topic.summary),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _ReviewChip(label: l.tr('Source needed', 'Source requise')),
                    _ReviewChip(
                        label: l.tr('Reviewer needed', 'Relecteur requis')),
                    _ReviewChip(label: l.tr('Not published', 'Non publié')),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewChip extends StatelessWidget {
  const _ReviewChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Chip(
        visualDensity: VisualDensity.compact,
        avatar: const Icon(Icons.pending_outlined, size: 16),
        label: Text(label),
      );
}

class _ChecklistRow extends StatelessWidget {
  const _ChecklistRow({required this.text, this.showDivider = true});

  final String text;
  final bool showDivider;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.checklist_rounded,
                    size: 19, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 9),
                Expanded(child: Text(text)),
              ],
            ),
          ),
          if (showDivider) const Divider(height: 1),
        ],
      );
}
