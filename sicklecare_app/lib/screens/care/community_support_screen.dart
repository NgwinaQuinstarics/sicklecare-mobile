import 'package:flutter/material.dart';

import '../../l10n/strings.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/section_card.dart';
import '../../widgets/status_banner.dart';

/// Community and moderation interaction preview using invented sample posts.
class CommunitySupportScreen extends StatefulWidget {
  const CommunitySupportScreen({super.key});

  @override
  State<CommunitySupportScreen> createState() => _CommunitySupportScreenState();
}

class _CommunitySupportScreenState extends State<CommunitySupportScreen> {
  _CommunityTopic? _topicFilter;
  final Set<String> _savedPostIds = {};
  final Set<String> _encouragedPostIds = {};
  late final List<_CommunityPost> _posts = _samplePosts();

  Future<void> _compose() async {
    final draft = await Navigator.of(context).push<_CommunityPost>(
      MaterialPageRoute(builder: (_) => const _CommunityComposerScreen()),
    );
    if (!mounted || draft == null) return;
    setState(() {
      _posts.insert(0, draft);
      _topicFilter = null;
    });
  }

  Future<void> _report() async {
    final reason = await showDialog<_ReportReason>(
      context: context,
      builder: (_) => const _ReportDialog(),
    );
    if (!mounted || reason == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(context.l10n.tr(
          'Report preview saved on this screen only. Moderators were not contacted.',
          'Aperçu du signalement gardé uniquement sur cet écran. Aucun modérateur n’a été contacté.',
        )),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final filteredPosts = _posts
        .where((post) => _topicFilter == null || post.topic == _topicFilter)
        .toList();
    return Scaffold(
      appBar: AppBar(
        title: Text(l.tr('Community & support', 'Communauté et soutien')),
        actions: [
          IconButton(
            tooltip: l.tr('Community guidelines', 'Règles de la communauté'),
            icon: const Icon(Icons.shield_outlined),
            onPressed: _showGuidelines,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _compose,
        icon: const Icon(Icons.edit_outlined),
        label: Text(l.tr('Write a draft', 'Écrire un brouillon')),
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 96),
              children: [
                StatusBanner(
                  tone: StatusBannerTone.warning,
                  title: l.tr('Fictional community preview',
                      'Aperçu d’une communauté fictive'),
                  message: l.tr(
                    'All posts below are invented examples. Drafts and reports stay on this screen; nothing is published or sent to moderators.',
                    'Toutes les publications ci-dessous sont des exemples inventés. Les brouillons et signalements restent sur cet écran ; rien n’est publié ni envoyé aux modérateurs.',
                  ),
                ),
                const SizedBox(height: 12),
                SectionCard(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.health_and_safety_outlined,
                          color: Theme.of(context).colorScheme.error),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l.tr('Not for urgent or medical advice',
                                  'Pas pour les urgences ou les avis médicaux'),
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            const SizedBox(height: 3),
                            Text(l.tr(
                              'This preview is not monitored. For urgent symptoms, use Emergency information or contact local emergency services.',
                              'Cet aperçu n’est pas surveillé. En cas de symptômes urgents, ouvre les informations d’urgence ou contacte les services d’urgence locaux.',
                            )),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l.tr('A little support goes a long way',
                            'Un peu de soutien peut beaucoup aider'),
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _showGuidelines,
                      icon: const Icon(Icons.rule_outlined),
                      label: Text(l.tr('Guidelines', 'Règles')),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  l.tr(
                      'Peer support, everyday routines and family conversations.',
                      'Soutien entre pairs, routines du quotidien et échanges en famille.'),
                  style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _TopicChip(
                        label: l.tr('All topics', 'Tous les thèmes'),
                        selected: _topicFilter == null,
                        onTap: () => setState(() => _topicFilter = null),
                      ),
                      for (final topic in _CommunityTopic.values)
                        Padding(
                          padding: const EdgeInsets.only(left: 7),
                          child: _TopicChip(
                            label: _topicLabel(l, topic),
                            selected: _topicFilter == topic,
                            onTap: () => setState(() => _topicFilter = topic),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                if (filteredPosts.isEmpty)
                  EmptyState(
                    icon: Icons.forum_outlined,
                    title: l.tr('No posts in this topic',
                        'Aucune publication dans ce thème'),
                    subtitle: l.tr(
                        'Choose another topic to see the sample posts.',
                        'Choisis un autre thème pour voir les exemples.'),
                  )
                else
                  ...filteredPosts.map(
                    (post) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _CommunityPostCard(
                        post: post,
                        isSaved: _savedPostIds.contains(post.id),
                        isEncouraged: _encouragedPostIds.contains(post.id),
                        onSave: () => setState(() {
                          if (!_savedPostIds.add(post.id)) {
                            _savedPostIds.remove(post.id);
                          }
                        }),
                        onEncourage: () => setState(() {
                          if (!_encouragedPostIds.add(post.id)) {
                            _encouragedPostIds.remove(post.id);
                          }
                        }),
                        onReport: _report,
                        onDeleteDraft: post.isDraft
                            ? () => setState(() => _posts.remove(post))
                            : null,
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

  Future<void> _showGuidelines() async {
    final l = context.l10n;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 4, 22, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.tr('Community guidelines', 'Règles de la communauté'),
                  style: Theme.of(sheetContext).textTheme.titleLarge),
              const SizedBox(height: 10),
              _GuidelineRow(
                icon: Icons.lock_outline,
                text: l.tr(
                    'Protect your privacy. Do not post names, contact details or identifying health information.',
                    'Protège ta vie privée. Ne publie pas de noms, coordonnées ou informations de santé identifiantes.'),
              ),
              _GuidelineRow(
                icon: Icons.medical_information_outlined,
                text: l.tr(
                    'Share personal experiences without prescribing or telling others to change treatment.',
                    'Raconte ton expérience sans prescrire ni demander aux autres de modifier leur traitement.'),
              ),
              _GuidelineRow(
                icon: Icons.favorite_outline,
                text: l.tr(
                    'Be kind and report harassment, unsafe advice or private information.',
                    'Sois bienveillant et signale le harcèlement, les conseils dangereux ou les informations privées.'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CommunityPostCard extends StatelessWidget {
  const _CommunityPostCard({
    required this.post,
    required this.isSaved,
    required this.isEncouraged,
    required this.onSave,
    required this.onEncourage,
    required this.onReport,
    this.onDeleteDraft,
  });

  final _CommunityPost post;
  final bool isSaved;
  final bool isEncouraged;
  final VoidCallback onSave;
  final VoidCallback onEncourage;
  final VoidCallback onReport;
  final VoidCallback? onDeleteDraft;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                backgroundColor: cs.primaryContainer,
                child: Icon(
                  post.isDraft ? Icons.edit_outlined : Icons.forum_outlined,
                  color: cs.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      post.isDraft
                          ? l.tr('Your draft · not published',
                              'Ton brouillon · non publié')
                          : l.tr('Community member · sample',
                              'Membre de la communauté · exemple'),
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const SizedBox(height: 2),
                    Text(_topicLabel(l, post.topic),
                        style: TextStyle(color: cs.onSurfaceVariant)),
                  ],
                ),
              ),
              if (onDeleteDraft != null)
                IconButton(
                  tooltip: l.tr('Delete draft', 'Supprimer le brouillon'),
                  onPressed: onDeleteDraft,
                  icon: const Icon(Icons.delete_outline),
                )
              else
                IconButton(
                  tooltip: l.tr(
                      'Report sample post', 'Signaler la publication exemple'),
                  onPressed: onReport,
                  icon: const Icon(Icons.flag_outlined),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            l.fr ? post.titleFr ?? post.title : post.title,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 5),
          Text(l.fr ? post.bodyFr ?? post.body : post.body),
          const SizedBox(height: 12),
          if (post.isDraft)
            StatusBanner(
              tone: StatusBannerTone.info,
              title: l.tr('Private local draft', 'Brouillon local privé'),
              message: l.tr(
                  'This text is not published or shared. It disappears when you leave this preview.',
                  'Ce texte n’est ni publié ni partagé. Il disparaîtra en quittant cet aperçu.'),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                OutlinedButton.icon(
                  onPressed: onEncourage,
                  icon: Icon(
                      isEncouraged ? Icons.favorite : Icons.favorite_border),
                  label: Text(isEncouraged
                      ? l.tr('Encouragement sent · sample',
                          'Encouragement · exemple')
                      : l.tr('Send encouragement', 'Encourager')),
                ),
                TextButton.icon(
                  onPressed: onSave,
                  icon: Icon(isSaved ? Icons.bookmark : Icons.bookmark_border),
                  label: Text(isSaved
                      ? l.tr('Saved', 'Enregistré')
                      : l.tr('Save', 'Enregistrer')),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _CommunityComposerScreen extends StatefulWidget {
  const _CommunityComposerScreen();

  @override
  State<_CommunityComposerScreen> createState() =>
      _CommunityComposerScreenState();
}

class _CommunityComposerScreenState extends State<_CommunityComposerScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _body = TextEditingController();
  _CommunityTopic _topic = _CommunityTopic.dailyRoutines;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  void _saveDraft() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(
      _CommunityPost(
        id: 'draft-${DateTime.now().microsecondsSinceEpoch}',
        topic: _topic,
        title: _title.text.trim(),
        body: _body.text.trim(),
        isDraft: true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.tr('Write a private draft', 'Écrire un brouillon privé')),
        actions: [
          TextButton(
            onPressed: _saveDraft,
            child: Text(l.tr('Preview', 'Prévisualiser')),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
            children: [
              StatusBanner(
                tone: StatusBannerTone.warning,
                title: l.tr('Draft only · never published',
                    'Brouillon uniquement · jamais publié'),
                message: l.tr(
                  'Avoid names, contact details and personal health information. The draft stays in memory on this screen and is not sent anywhere.',
                  'Évite les noms, coordonnées et informations de santé personnelles. Le brouillon reste en mémoire sur cet écran et n’est envoyé nulle part.',
                ),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<_CommunityTopic>(
                initialValue: _topic,
                decoration: InputDecoration(
                  labelText: l.tr('Topic', 'Thème'),
                  prefixIcon: const Icon(Icons.sell_outlined),
                ),
                items: _CommunityTopic.values
                    .map((topic) => DropdownMenuItem(
                          value: topic,
                          child: Text(_topicLabel(l, topic)),
                        ))
                    .toList(),
                onChanged: (topic) {
                  if (topic != null) setState(() => _topic = topic);
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _title,
                maxLength: 70,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: l.tr('Short title', 'Titre court'),
                  hintText: l.tr('What would you like to talk about?',
                      'De quoi aimerais-tu parler ?'),
                ),
                validator: (value) => (value?.trim().isNotEmpty ?? false)
                    ? null
                    : l.tr('Add a short title.', 'Ajoute un titre court.'),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _body,
                maxLength: 280,
                maxLines: 5,
                minLines: 3,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  alignLabelWithHint: true,
                  labelText: l.tr('Your thought', 'Ton message'),
                  hintText: l.tr('Write a supportive, non-medical message…',
                      'Écris un message bienveillant, sans avis médical…'),
                ),
                validator: (value) => (value?.trim().length ?? 0) >= 12
                    ? null
                    : l.tr('Write at least 12 characters.',
                        'Écris au moins 12 caractères.'),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _saveDraft,
                icon: const Icon(Icons.visibility_outlined),
                label: Text(l.tr(
                    'Preview local draft', 'Prévisualiser le brouillon local')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReportDialog extends StatefulWidget {
  const _ReportDialog();

  @override
  State<_ReportDialog> createState() => _ReportDialogState();
}

class _ReportDialogState extends State<_ReportDialog> {
  _ReportReason _reason = _ReportReason.unsafeAdvice;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AlertDialog(
      icon: const Icon(Icons.flag_outlined),
      title: Text(l.tr('Report sample content', 'Signaler le contenu exemple')),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          RadioGroup<_ReportReason>(
            groupValue: _reason,
            onChanged: (value) {
              if (value != null) setState(() => _reason = value);
            },
            child: Column(
              children: _ReportReason.values
                  .map((reason) => RadioListTile<_ReportReason>(
                        contentPadding: EdgeInsets.zero,
                        value: reason,
                        title: Text(_reportReasonLabel(l, reason)),
                      ))
                  .toList(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_reason),
          child: Text(l.tr('Preview report', 'Prévisualiser le signalement')),
        ),
      ],
    );
  }
}

class _TopicChip extends StatelessWidget {
  const _TopicChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => FilterChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        showCheckmark: false,
      );
}

class _GuidelineRow extends StatelessWidget {
  const _GuidelineRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 10),
            Expanded(child: Text(text)),
          ],
        ),
      );
}

enum _CommunityTopic { dailyRoutines, familySupport, encouragement }

enum _ReportReason { unsafeAdvice, privateInformation, harassment, other }

class _CommunityPost {
  const _CommunityPost({
    required this.id,
    required this.topic,
    required this.title,
    required this.body,
    this.titleFr,
    this.bodyFr,
    this.isDraft = false,
  });

  final String id;
  final _CommunityTopic topic;
  final String title;
  final String body;
  final String? titleFr;
  final String? bodyFr;
  final bool isDraft;
}

List<_CommunityPost> _samplePosts() => const [
      _CommunityPost(
        id: 'sample-community-1',
        topic: _CommunityTopic.dailyRoutines,
        title: 'Small routines for busy days',
        body:
            'I keep my care card somewhere easy to reach and set a reminder before I head out. What small routine helps you feel prepared?',
        titleFr: 'De petites routines pour les journées chargées',
        bodyFr:
            'Je garde ma fiche de soins à portée de main et je règle un rappel avant de sortir. Quelle petite routine t’aide à te sentir prêt ?',
      ),
      _CommunityPost(
        id: 'sample-community-2',
        topic: _CommunityTopic.familySupport,
        title: 'Starting a family conversation',
        body:
            'I am looking for kind ways to explain sickle cell to relatives. What helped you start that conversation?',
        titleFr: 'Aborder le sujet en famille',
        bodyFr:
            'Je cherche une façon bienveillante d’expliquer la drépanocytose à mes proches. Qu’est-ce qui t’a aidé à commencer cette conversation ?',
      ),
      _CommunityPost(
        id: 'sample-community-3',
        topic: _CommunityTopic.encouragement,
        title: 'One small step is still a step',
        body:
            'Some days I only manage one small thing. What gentle reminders help you feel supported?',
        titleFr: 'Un petit pas reste un pas',
        bodyFr:
            'Certains jours, je ne réussis qu’une petite chose. Quels rappels bienveillants t’aident à te sentir soutenu ?',
      ),
    ];

String _topicLabel(L10n l, _CommunityTopic topic) => switch (topic) {
      _CommunityTopic.dailyRoutines =>
        l.tr('Daily routines', 'Routines du quotidien'),
      _CommunityTopic.familySupport =>
        l.tr('Family support', 'Soutien familial'),
      _CommunityTopic.encouragement => l.tr('Encouragement', 'Encouragement'),
    };

String _reportReasonLabel(L10n l, _ReportReason reason) => switch (reason) {
      _ReportReason.unsafeAdvice =>
        l.tr('Unsafe medical advice', 'Conseil médical dangereux'),
      _ReportReason.privateInformation =>
        l.tr('Private information', 'Information privée'),
      _ReportReason.harassment =>
        l.tr('Harassment or disrespect', 'Harcèlement ou manque de respect'),
      _ReportReason.other => l.tr('Something else', 'Autre motif'),
    };
