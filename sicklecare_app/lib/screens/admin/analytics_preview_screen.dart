import 'package:flutter/material.dart';

import '../../l10n/strings.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/section_card.dart';
import '../../widgets/status_banner.dart';

/// Privacy-first aggregate reporting layout without fabricated metrics.
class AnalyticsPreviewScreen extends StatefulWidget {
  const AnalyticsPreviewScreen({super.key});

  @override
  State<AnalyticsPreviewScreen> createState() => _AnalyticsPreviewScreenState();
}

class _AnalyticsPreviewScreenState extends State<AnalyticsPreviewScreen> {
  int _rangeDays = 30;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.tr('Analytics preview', 'Aperçu analytique')),
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
              children: [
                StatusBanner(
                  tone: StatusBannerTone.info,
                  title: l.tr('No live reporting data',
                      'Aucune donnée de rapport en direct'),
                  message: l.tr(
                    'This screen is a layout preview. No account, patient, care-plan or engagement totals are connected or fabricated.',
                    'Cet écran est un aperçu de mise en page. Aucun total de compte, patient, plan de soins ou engagement n’est connecté ni inventé.',
                  ),
                ),
                const SizedBox(height: 16),
                SectionCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.date_range_outlined,
                              color: Theme.of(context).colorScheme.primary),
                          const SizedBox(width: 10),
                          Text(
                            l.tr('Reporting period', 'Période du rapport'),
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      SegmentedButton<int>(
                        showSelectedIcon: false,
                        segments: [
                          ButtonSegment(
                              value: 7, label: Text(l.tr('7d', '7 j'))),
                          ButtonSegment(
                              value: 30, label: Text(l.tr('30d', '30 j'))),
                          ButtonSegment(
                              value: 90, label: Text(l.tr('90d', '90 j'))),
                        ],
                        selected: {_rangeDays},
                        onSelectionChanged: (values) =>
                            setState(() => _rangeDays = values.first),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final columns = constraints.maxWidth > 560 ? 4 : 2;
                    return GridView.count(
                      crossAxisCount: columns,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      mainAxisExtent: 132,
                      children: [
                        _MetricPlaceholder(
                          icon: Icons.people_outline,
                          label: l.tr('Accounts', 'Comptes'),
                        ),
                        _MetricPlaceholder(
                          icon: Icons.verified_user_outlined,
                          label: l.tr('Clinician reviews', 'Revues médicales'),
                        ),
                        _MetricPlaceholder(
                          icon: Icons.local_hospital_outlined,
                          label: l.tr(
                              'Facility listings', 'Fiches d’établissements'),
                        ),
                        _MetricPlaceholder(
                          icon: Icons.menu_book_outlined,
                          label:
                              l.tr('Learning activity', 'Activité éducative'),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 18),
                Text(
                  l.tr('Reporting views', 'Vues de rapport'),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 9),
                const _ReportingViewCard(
                  icon: Icons.trending_up_rounded,
                  titleEn: 'Care pathway activity',
                  titleFr: 'Activité des parcours de soins',
                  descriptionEn:
                      'Aggregated use of check-ins, reminders and care-planning tools.',
                  descriptionFr:
                      'Utilisation agrégée des check-ins, rappels et outils de préparation des soins.',
                ),
                const SizedBox(height: 9),
                const _ReportingViewCard(
                  icon: Icons.fact_check_outlined,
                  titleEn: 'Directory review progress',
                  titleFr: 'Avancement des revues d’annuaire',
                  descriptionEn:
                      'Counts of clinician and facility listings by review state.',
                  descriptionFr:
                      'Nombre de profils médicaux et d’établissements par statut de revue.',
                ),
                const SizedBox(height: 9),
                const _ReportingViewCard(
                  icon: Icons.menu_book_outlined,
                  titleEn: 'Education engagement',
                  titleFr: 'Utilisation des ressources éducatives',
                  descriptionEn:
                      'Aggregate completion and feedback for reviewed learning content.',
                  descriptionFr:
                      'Progression agrégée et retours sur les contenus éducatifs relus.',
                ),
                const SizedBox(height: 14),
                SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                          l.tr(
                            'Trend for the last $_rangeDays days',
                            'Tendance sur les $_rangeDays derniers jours',
                          ),
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 8),
                      EmptyState(
                        icon: Icons.show_chart_rounded,
                        title: l.tr('No aggregate series connected',
                            'Aucune série agrégée connectée'),
                        subtitle: l.tr(
                            'Agree on metric definitions and privacy thresholds before showing trends.',
                            'Définis les indicateurs et les seuils de confidentialité avant d’afficher des tendances.'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                StatusBanner(
                  tone: StatusBannerTone.warning,
                  title: l.tr('Privacy guardrails first',
                      'Priorité aux protections de confidentialité'),
                  message: l.tr(
                    'A connected dashboard should show only approved aggregate measures, suppress small groups and avoid exposing individual health records.',
                    'Un tableau connecté doit afficher uniquement des indicateurs agrégés approuvés, masquer les petits groupes et ne jamais exposer de dossiers de santé individuels.',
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

class _MetricPlaceholder extends StatelessWidget {
  const _MetricPlaceholder({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => SectionCard(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: Theme.of(context).colorScheme.primary),
            const Spacer(),
            Text('—', style: Theme.of(context).textTheme.titleLarge),
            Text(label, maxLines: 2, overflow: TextOverflow.ellipsis),
          ],
        ),
      );
}

class _ReportingViewCard extends StatelessWidget {
  const _ReportingViewCard({
    required this.icon,
    required this.titleEn,
    required this.titleFr,
    required this.descriptionEn,
    required this.descriptionFr,
  });

  final IconData icon;
  final String titleEn;
  final String titleFr;
  final String descriptionEn;
  final String descriptionFr;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return SectionCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.fr ? titleFr : titleEn,
                    style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 3),
                Text(l.fr ? descriptionFr : descriptionEn),
                const SizedBox(height: 6),
                Text(
                  l.tr('Awaiting approved metric definitions',
                      'En attente de définitions approuvées'),
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
