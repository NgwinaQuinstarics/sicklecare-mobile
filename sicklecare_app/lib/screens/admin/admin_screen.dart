import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../l10n/strings.dart';
import '../../widgets/section_card.dart';
import '../../services/firestore_service.dart';
import '../../providers/care_ui_provider.dart';
import 'directory_review_screen.dart';
import 'community_moderation_screen.dart';
import 'analytics_preview_screen.dart';
import 'education_governance_screen.dart';
import 'package:provider/provider.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});
  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  final _heroTitle = TextEditingController();
  final _heroBody = TextEditingController();
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('content')
          .doc('home')
          .get();
      final d = doc.data() ?? {};
      _heroTitle.text = d['heroTitle'] ?? '';
      _heroBody.text = d['heroBody'] ?? '';
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _save() async {
    final l = context.l10n;
    setState(() => _saving = true);
    await FirestoreService.updateContent('home', {
      'heroTitle': _heroTitle.text.trim(),
      'heroBody': _heroBody.text.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l.contentUpdated)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l.adminTitle)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(18),
              children: [
                _DirectoryReviewLink(),
                const SizedBox(height: 14),
                _CommunityModerationLink(),
                const SizedBox(height: 14),
                _AnalyticsPreviewLink(),
                const SizedBox(height: 14),
                _EducationGovernanceLink(),
                const SizedBox(height: 14),
                SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l.editHomeContent,
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _heroTitle,
                        decoration: InputDecoration(labelText: l.heroTitle),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _heroBody,
                        decoration: InputDecoration(labelText: l.heroBody),
                        maxLines: 4,
                      ),
                      const SizedBox(height: 14),
                      FilledButton(
                        onPressed: _saving ? null : _save,
                        child: _saving
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2))
                            : Text(l.save),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l.recentMessages,
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                        stream: FirebaseFirestore.instance
                            .collection('support_messages')
                            .orderBy('createdAt', descending: true)
                            .limit(20)
                            .snapshots(),
                        builder: (_, snap) {
                          if (!snap.hasData) {
                            return const Padding(
                              padding: EdgeInsets.all(12),
                              child: Center(child: CircularProgressIndicator()),
                            );
                          }
                          final docs = snap.data!.docs;
                          if (docs.isEmpty) return Text(l.noMessages);
                          return Column(
                            children: docs.map((d) {
                              final m = d.data();
                              return ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: const Icon(Icons.mail_outline),
                                title: Text(m['subject'] ?? l.noSubject),
                                subtitle: Text(
                                    '${m['name'] ?? ''} · ${m['email'] ?? ''}\n${m['message'] ?? ''}'),
                                isThreeLine: true,
                              );
                            }).toList(),
                          );
                        },
                      )
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

class _DirectoryReviewLink extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final care = context.watch<CareUiProvider>();
    final pendingDoctors = care.doctorDirectory
        .where((doctor) => doctor.verificationStatus.name == 'pending')
        .length;
    final pendingFacilities = care.facilities
        .where((facility) =>
            facility.listingVerificationStatus.name == 'unverified')
        .length;
    return SectionCard(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const DirectoryReviewScreen()),
      ),
      child: Row(
        children: [
          Icon(Icons.fact_check_outlined,
              color: Theme.of(context).colorScheme.primary, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                    l.tr('Directory review preview',
                        'Aperçu de la revue annuaire'),
                    style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 3),
                Text(l.tr(
                  '$pendingDoctors clinician profiles · $pendingFacilities facility listings need review',
                  '$pendingDoctors profils médicaux · $pendingFacilities établissements à vérifier',
                )),
                const SizedBox(height: 4),
                Text(
                    l.tr('Fictional data · session only',
                        'Données fictives · session uniquement'),
                    style: Theme.of(context).textTheme.labelSmall),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded),
        ],
      ),
    );
  }
}

class _CommunityModerationLink extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return SectionCard(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => const CommunityModerationScreen(),
        ),
      ),
      child: Row(
        children: [
          Icon(Icons.shield_outlined,
              color: Theme.of(context).colorScheme.primary, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.tr('Community moderation preview',
                      'Aperçu de la modération communautaire'),
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 3),
                Text(l.tr(
                  'Review fictional reports and preview keep or hide actions',
                  'Examine des signalements fictifs et prévisualise les actions de maintien ou retrait',
                )),
                const SizedBox(height: 4),
                Text(
                  l.tr('Fictional cases · session only',
                      'Cas fictifs · session uniquement'),
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded),
        ],
      ),
    );
  }
}

class _AnalyticsPreviewLink extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return SectionCard(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const AnalyticsPreviewScreen()),
      ),
      child: Row(
        children: [
          Icon(Icons.analytics_outlined,
              color: Theme.of(context).colorScheme.primary, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                    l.tr('Aggregate analytics preview',
                        'Aperçu des statistiques agrégées'),
                    style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 3),
                Text(l.tr(
                  'Preview reporting views and privacy guardrails',
                  'Prévisualise les rapports et protections de confidentialité',
                )),
                const SizedBox(height: 4),
                Text(
                    l.tr('No live or patient-level data',
                        'Aucune donnée réelle ou individuelle'),
                    style: Theme.of(context).textTheme.labelSmall),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded),
        ],
      ),
    );
  }
}

class _EducationGovernanceLink extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return SectionCard(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const EducationGovernanceScreen()),
      ),
      child: Row(
        children: [
          Icon(Icons.menu_book_outlined,
              color: Theme.of(context).colorScheme.primary, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                    l.tr('Education governance preview',
                        'Aperçu de la validation éducative'),
                    style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 3),
                Text(l.tr(
                  'Review source and clinician sign-off requirements',
                  'Consulte les exigences de sources et validation clinique',
                )),
                const SizedBox(height: 4),
                Text(
                    l.tr('No content marked clinically approved',
                        'Aucun contenu déclaré validé cliniquement'),
                    style: Theme.of(context).textTheme.labelSmall),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded),
        ],
      ),
    );
  }
}
