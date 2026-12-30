import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/strings.dart';
import '../../models/health_tracking.dart';
import '../../providers/care_ui_provider.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/section_card.dart';
import '../../widgets/status_banner.dart';

/// A private, session-only place to prepare questions before a care
/// conversation. It does not create a health record or contact a care team.
class CareConversationPlannerScreen extends StatefulWidget {
  const CareConversationPlannerScreen({super.key});

  @override
  State<CareConversationPlannerScreen> createState() =>
      _CareConversationPlannerScreenState();
}

class _CareConversationPlannerScreenState
    extends State<CareConversationPlannerScreen> {
  Future<void> _openQuestionForm([CareConversationQuestion? question]) async {
    final draft = await showModalBottomSheet<_QuestionDraft>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _QuestionFormSheet(initialQuestion: question),
    );
    if (draft == null || !mounted) return;

    final preparedQuestion = CareConversationQuestion(
      id: question?.id ??
          'care-question-${DateTime.now().microsecondsSinceEpoch}',
      question: draft.question,
      context: draft.context,
      createdAt: question?.createdAt ?? DateTime.now(),
    );
    final care = context.read<CareUiProvider>();
    final saved = question == null
        ? care.addCareConversationQuestion(preparedQuestion)
        : care.updateCareConversationQuestion(preparedQuestion);
    if (!saved || !mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          context.l10n.tr(
            question == null
                ? 'Question saved for this app session.'
                : 'Question updated for this app session.',
            question == null
                ? 'Question enregistrée pour cette session de l’application.'
                : 'Question mise à jour pour cette session de l’application.',
          ),
        ),
      ),
    );
  }

  Future<void> _confirmRemove(CareConversationQuestion question) async {
    final l = context.l10n;
    final shouldRemove = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l.tr('Remove this question?', 'Retirer cette question ?')),
        content: Text(
          l.tr(
            'This removes it from the current app session only. Nothing is sent to a care team.',
            'Cela la retire uniquement de la session actuelle de l’application. Rien n’est envoyé à une équipe de soins.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l.tr('Keep', 'Conserver')),
          ),
          FilledButton(
            key: const Key('care-question-remove-confirm'),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l.tr('Remove', 'Retirer')),
          ),
        ],
      ),
    );
    if (shouldRemove != true || !mounted) return;
    context.read<CareUiProvider>().removeCareConversationQuestion(question.id);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          context.l10n.tr(
            'Question removed from this app session.',
            'Question retirée de cette session de l’application.',
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final questions = context.watch<CareUiProvider>().careConversationQuestions;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.tr('Visit planner', 'Préparer une visite')),
        actions: [
          IconButton(
            key: const Key('care-question-add'),
            tooltip: l.tr('Add a question', 'Ajouter une question'),
            onPressed: _openQuestionForm,
            icon: const Icon(Icons.add_comment_outlined),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              key: const Key('care-conversation-planner-list'),
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 30),
              children: [
                StatusBanner(
                  tone: StatusBannerTone.info,
                  title: l.tr(
                    'Prepare at your own pace',
                    'Prépare-toi à ton rythme',
                  ),
                  message: l.tr(
                    'Keep a personal list of questions for a future care conversation. It is not medical advice or a message to a care team.',
                    'Garde une liste personnelle de questions pour un prochain échange de soins. Ce n’est ni un avis médical ni un message envoyé à une équipe de soins.',
                  ),
                ),
                const SizedBox(height: 16),
                _PlannerHero(questionCount: questions.length),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l.tr('Questions to bring', 'Questions à préparer'),
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _openQuestionForm,
                      icon: const Icon(Icons.add, size: 18),
                      label: Text(l.tr('Add', 'Ajouter')),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (questions.isEmpty)
                  SectionCard(
                    child: Column(
                      children: [
                        EmptyState(
                          icon: Icons.forum_outlined,
                          title: l.tr(
                            'No questions saved yet',
                            'Aucune question enregistrée',
                          ),
                          subtitle: l.tr(
                            'Add a question you would like to discuss at a future visit.',
                            'Ajoute une question que tu aimerais aborder lors d’une prochaine visite.',
                          ),
                        ),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            key: const Key('care-question-empty-add'),
                            onPressed: _openQuestionForm,
                            icon: const Icon(Icons.add_comment_outlined),
                            label: Text(
                              l.tr('Add a question', 'Ajouter une question'),
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  ...questions.map(
                    (question) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _QuestionCard(
                        question: question,
                        onEdit: () => _openQuestionForm(question),
                        onRemove: () => _confirmRemove(question),
                      ),
                    ),
                  ),
                const SizedBox(height: 10),
                StatusBanner(
                  tone: StatusBannerTone.warning,
                  title: l.tr(
                      'Private for this session', 'Privé pour cette session'),
                  message: l.tr(
                    'Questions remain only while this app session is open. They are not shared, submitted, or stored as a clinical record.',
                    'Les questions restent uniquement pendant cette session de l’application. Elles ne sont ni partagées, ni envoyées, ni enregistrées comme dossier clinique.',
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

class _PlannerHero extends StatelessWidget {
  const _PlannerHero({required this.questionCount});

  final int questionCount;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    return SectionCard(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [cs.primary, Color.lerp(cs.primary, Colors.black, .25)!],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .16),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.event_note_outlined, color: Colors.white),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.tr(
                    'Make the next conversation easier',
                    'Prépare plus facilement le prochain échange',
                  ),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 6),
                Text(
                  questionCount == 0
                      ? l.tr(
                          'Add the first question you would like to remember.',
                          'Ajoute la première question que tu souhaites retenir.',
                        )
                      : l.tr(
                          '$questionCount ${questionCount == 1 ? 'question' : 'questions'} ready for your personal list.',
                          '$questionCount question${questionCount == 1 ? '' : 's'} prête${questionCount == 1 ? '' : 's'} dans ta liste personnelle.',
                        ),
                  style: TextStyle(color: Colors.white.withValues(alpha: .9)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuestionCard extends StatelessWidget {
  const _QuestionCard({
    required this.question,
    required this.onEdit,
    required this.onRemove,
  });

  final CareConversationQuestion question;
  final VoidCallback onEdit;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    return SectionCard(
      padding: const EdgeInsets.all(15),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: cs.primary.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(Icons.question_answer_outlined, color: cs.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  question.question,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                if (question.context.trim().isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Text(
                    question.context,
                    style: TextStyle(color: cs.onSurfaceVariant, height: 1.35),
                  ),
                ],
                const SizedBox(height: 9),
                Text(
                  l.tr(
                    'Personal list · not sent',
                    'Liste personnelle · non envoyée',
                  ),
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: cs.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ],
            ),
          ),
          PopupMenuButton<_QuestionAction>(
            key: Key('care-question-actions-${question.id}'),
            tooltip: l.tr('Question actions', 'Actions sur la question'),
            onSelected: (action) {
              switch (action) {
                case _QuestionAction.edit:
                  onEdit();
                case _QuestionAction.remove:
                  onRemove();
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                key: Key('care-question-edit-${question.id}'),
                value: _QuestionAction.edit,
                child: Row(
                  children: [
                    const Icon(Icons.edit_outlined, size: 20),
                    const SizedBox(width: 10),
                    Text(l.tr('Edit', 'Modifier')),
                  ],
                ),
              ),
              PopupMenuItem(
                key: Key('care-question-remove-${question.id}'),
                value: _QuestionAction.remove,
                child: Row(
                  children: [
                    Icon(Icons.delete_outline, size: 20, color: cs.error),
                    const SizedBox(width: 10),
                    Text(
                      l.tr('Remove', 'Retirer'),
                      style: TextStyle(color: cs.error),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

enum _QuestionAction { edit, remove }

class _QuestionFormSheet extends StatefulWidget {
  const _QuestionFormSheet({this.initialQuestion});

  final CareConversationQuestion? initialQuestion;

  @override
  State<_QuestionFormSheet> createState() => _QuestionFormSheetState();
}

class _QuestionFormSheetState extends State<_QuestionFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _questionController;
  late final TextEditingController _contextController;

  bool get _editing => widget.initialQuestion != null;

  @override
  void initState() {
    super.initState();
    _questionController = TextEditingController(
      text: widget.initialQuestion?.question ?? '',
    );
    _contextController = TextEditingController(
      text: widget.initialQuestion?.context ?? '',
    );
  }

  @override
  void dispose() {
    _questionController.dispose();
    _contextController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(
      _QuestionDraft(
        question: _questionController.text.trim(),
        context: _contextController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final cs = Theme.of(context).colorScheme;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .88,
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, 16, 20, keyboard + 24),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: cs.outlineVariant,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  _editing
                      ? l.tr('Edit question', 'Modifier la question')
                      : l.tr('Add a question', 'Ajouter une question'),
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 6),
                Text(
                  l.tr(
                    'Keep it focused on what you would like to discuss. Do not use this as an urgent-care channel.',
                    'Reste centré sur ce que tu souhaites aborder. N’utilise pas cet espace pour une urgence.',
                  ),
                  style: TextStyle(color: cs.onSurfaceVariant),
                ),
                const SizedBox(height: 18),
                TextFormField(
                  key: const Key('care-question-field'),
                  controller: _questionController,
                  maxLines: 3,
                  maxLength: 220,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: l.tr(
                      'Question for your care team',
                      'Question pour ton équipe de soins',
                    ),
                    hintText: l.tr(
                      'What would you like to discuss?',
                      'Que voudrais-tu aborder ?',
                    ),
                    alignLabelWithHint: true,
                    prefixIcon: const Padding(
                      padding: EdgeInsets.only(bottom: 52),
                      child: Icon(Icons.question_answer_outlined),
                    ),
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? l.tr(
                          'Add a question before saving.',
                          'Ajoute une question avant l’enregistrement.',
                        )
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('care-question-context'),
                  controller: _contextController,
                  maxLines: 3,
                  maxLength: 250,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: l.tr(
                      'Context (optional)',
                      'Contexte (facultatif)',
                    ),
                    hintText: l.tr(
                      'Keep this brief and only for your own preparation.',
                      'Reste bref et utilise-le seulement pour ta préparation.',
                    ),
                    helperText: l.tr(
                      'Avoid personal or medical information you do not need here.',
                      'Évite les informations personnelles ou médicales qui ne sont pas nécessaires ici.',
                    ),
                    alignLabelWithHint: true,
                    prefixIcon: const Padding(
                      padding: EdgeInsets.only(bottom: 52),
                      child: Icon(Icons.notes_outlined),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                StatusBanner(
                  tone: StatusBannerTone.warning,
                  title: l.tr(
                    'Saved locally only',
                    'Enregistré localement uniquement',
                  ),
                  message: l.tr(
                    'This question is kept for the current app session. It is not sent to a clinician or saved as a clinical record.',
                    'Cette question est conservée pour la session actuelle de l’application. Elle n’est pas envoyée à un clinicien ni enregistrée comme dossier clinique.',
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    key: const Key('care-question-submit'),
                    onPressed: _submit,
                    icon: Icon(
                      _editing
                          ? Icons.save_outlined
                          : Icons.add_comment_outlined,
                    ),
                    label: Text(
                      _editing
                          ? l.tr(
                              'Save changes',
                              'Enregistrer les modifications',
                            )
                          : l.tr('Save question', 'Enregistrer la question'),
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

class _QuestionDraft {
  const _QuestionDraft({required this.question, required this.context});

  final String question;
  final String context;
}
