import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/strings.dart';
import '../../models/health_tracking.dart';
import '../../providers/care_ui_provider.dart';
import '../../widgets/section_card.dart';
import '../../widgets/status_banner.dart';
import 'care_conversation_planner_screen.dart';
import 'health_timeline_screen.dart';

/// A presentation-only appointment request flow for the warrior experience.
///
/// Requests are kept only for the active UI session. They are intentionally
/// not bookings, availability checks, notifications, or clinical records.
class AppointmentRequestScreen extends StatefulWidget {
  const AppointmentRequestScreen({
    super.key,
    this.initialFacilityName,
    this.initialCareTeamName,
  });

  /// Used when a warrior starts the preview from a facility detail page.
  /// It is display-only and never identifies or contacts a real facility.
  final String? initialFacilityName;
  final String? initialCareTeamName;

  @override
  State<AppointmentRequestScreen> createState() =>
      _AppointmentRequestScreenState();
}

class _AppointmentRequestScreenState extends State<AppointmentRequestScreen> {
  Future<void> _openRequestForm() async {
    final draft = await showModalBottomSheet<_AppointmentDraft>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => _AppointmentRequestForm(
        initialFacilityName: widget.initialFacilityName,
        initialCareTeamName: widget.initialCareTeamName,
      ),
    );
    if (draft == null || !mounted) return;

    final createdAt = DateTime.now();
    final request = AppointmentRequestPreview(
      id: 'appointment-${createdAt.microsecondsSinceEpoch}',
      facilityName: draft.facility,
      careTeamName: draft.careTeam,
      preferredTiming: draft.preferredTiming,
      note: draft.note,
      createdAt: createdAt,
    );
    context.read<CareUiProvider>().addAppointmentRequest(request);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          context.l10n.tr(
            'Appointment request saved for this session.',
            'Demande de rendez-vous enregistrée pour cette session.',
          ),
        ),
      ),
    );
  }

  Future<void> _editRequest(AppointmentRequestPreview request) async {
    final draft = await showModalBottomSheet<_AppointmentDraft>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => _AppointmentRequestForm(
        initialRequest: request,
      ),
    );
    if (draft == null || !mounted) return;

    context.read<CareUiProvider>().updateAppointmentRequest(
          request.copyWith(
            facilityName: draft.facility,
            careTeamName: draft.careTeam,
            preferredTiming: draft.preferredTiming,
            note: draft.note,
          ),
        );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          context.l10n.tr(
            'Saved request updated for this session.',
            'Demande enregistrée mise à jour pour cette session.',
          ),
        ),
      ),
    );
  }

  Future<void> _confirmRemove(AppointmentRequestPreview request) async {
    final l = context.l10n;
    final shouldRemove = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
            l.tr('Remove saved request?', 'Retirer la demande enregistrée ?')),
        content: Text(
          l.tr(
            'This only removes the request from this app session. It does not cancel an appointment with a care team.',
            'Cela retire uniquement la demande de cette session de l’application. Cela n’annule pas de rendez-vous auprès d’une équipe de soins.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l.tr('Keep request', 'Garder la demande')),
          ),
          FilledButton(
            key: const Key('appointment-remove-confirm'),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l.tr('Remove request', 'Retirer la demande')),
          ),
        ],
      ),
    );
    if (shouldRemove != true || !mounted) return;

    context.read<CareUiProvider>().removeAppointmentRequest(request.id);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          context.l10n.tr(
            'Saved request removed from this session.',
            'Demande enregistrée retirée de cette session.',
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final requests = context.watch<CareUiProvider>().appointmentRequests;
    return Scaffold(
      appBar: AppBar(title: Text(l.tr('Appointments', 'Rendez-vous'))),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              key: const Key('appointment-request-list'),
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 30),
              children: [
                StatusBanner(
                  tone: StatusBannerTone.info,
                  title: l.tr(
                    'Appointment requests',
                    'Demandes de rendez-vous',
                  ),
                  message: l.tr(
                    'Requests are kept only for this app session. They are not sent, booked, or shared with a care team.',
                    'Les demandes sont conservées uniquement pour cette session de l’application. Elles ne sont ni envoyées, ni réservées, ni partagées avec une équipe de soins.',
                  ),
                ),
                const SizedBox(height: 16),
                _AppointmentHero(
                  title: l.tr(
                    'Plan your next care conversation',
                    'Prépare ton prochain échange de soins',
                  ),
                  subtitle: l.tr(
                    'Prepare a request and questions for your care team.',
                    'Prépare une demande et tes questions pour ton équipe de soins.',
                  ),
                  requestCount: requests.length,
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  key: const Key('appointment-request-cta'),
                  onPressed: _openRequestForm,
                  icon: const Icon(Icons.calendar_month_outlined),
                  label: Text(
                    requests.isEmpty
                        ? l.tr(
                            'Request an appointment', 'Demander un rendez-vous')
                        : l.tr('Create another request',
                            'Créer une autre demande'),
                  ),
                ),
                const SizedBox(height: 24),
                if (requests.isEmpty)
                  _AppointmentEmptyState(
                    title: l.tr(
                      'No appointment requests yet',
                      'Aucune demande de rendez-vous',
                    ),
                    subtitle: l.tr(
                      'When the data contract is approved, this area can show request, confirmation, and follow-up states.',
                      'Quand le contrat de données sera validé, cet espace pourra afficher les états de demande, de confirmation et de suivi.',
                    ),
                  )
                else ...[
                  Text(
                    l.tr('Your saved requests', 'Tes demandes enregistrées'),
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 10),
                  for (final request in requests) ...[
                    _AppointmentRequestCard(
                      request: request,
                      onEdit: () => _editRequest(request),
                      onRemove: () => _confirmRemove(request),
                    ),
                    const SizedBox(height: 10),
                  ],
                ],
                const SizedBox(height: 16),
                _VisitPreparationCard(),
                if (requests.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const HealthTimelineScreen(
                            initialFilter: HealthTimelineEventType.appointment,
                          ),
                        ),
                      ),
                      icon: const Icon(Icons.timeline_outlined),
                      label: Text(
                        l.tr('View in health timeline',
                            'Voir dans la chronologie de santé'),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                StatusBanner(
                  tone: StatusBannerTone.warning,
                  title: l.tr(
                    'Need urgent help?',
                    'Besoin d’une aide urgente ?',
                  ),
                  message: l.tr(
                    'Do not wait for an appointment request if you have urgent symptoms. Use the emergency information card instead.',
                    'N’attends pas une demande de rendez-vous en cas de symptôme urgent. Utilise plutôt la carte d’informations d’urgence.',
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

class _AppointmentHero extends StatelessWidget {
  const _AppointmentHero({
    required this.title,
    required this.subtitle,
    required this.requestCount,
  });

  final String title;
  final String subtitle;
  final int requestCount;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return SectionCard(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [cs.primary, Color.lerp(cs.primary, Colors.black, .26)!],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .16),
              borderRadius: BorderRadius.circular(16),
            ),
            child:
                const Icon(Icons.event_available_outlined, color: Colors.white),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 7),
          Text(
            subtitle,
            style: TextStyle(color: Colors.white.withValues(alpha: .9)),
          ),
          const SizedBox(height: 14),
          Text(
            context.l10n.tr(
              '$requestCount saved ${requestCount == 1 ? 'request' : 'requests'}',
              '$requestCount demande${requestCount == 1 ? '' : 's'} enregistrée${requestCount == 1 ? '' : 's'}',
            ),
            style: TextStyle(
              color: Colors.white.withValues(alpha: .9),
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _AppointmentEmptyState extends StatelessWidget {
  const _AppointmentEmptyState({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return SectionCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Container(
            width: 62,
            height: 62,
            decoration: BoxDecoration(
              color: cs.primary.withValues(alpha: .1),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.calendar_today_outlined, color: cs.primary),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(color: cs.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _AppointmentRequestCard extends StatelessWidget {
  const _AppointmentRequestCard({
    required this.request,
    required this.onEdit,
    required this.onRemove,
  });

  final AppointmentRequestPreview request;
  final VoidCallback onEdit;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final status = request.status;
    return SectionCard(
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: status.color.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(status.icon, color: status.color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  request.facilityName,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _RequestDetail(
            icon: Icons.groups_2_outlined,
            text: request.careTeamName,
          ),
          const SizedBox(height: 8),
          _RequestDetail(
            icon: Icons.schedule_outlined,
            text: request.preferredTiming,
          ),
          if (request.note.isNotEmpty) ...[
            const SizedBox(height: 8),
            _RequestDetail(icon: Icons.notes_outlined, text: request.note),
          ],
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _StatusPill(status: status),
              Text(
                l.tr(
                    'Saved for this session', 'Enregistrée pour cette session'),
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: cs.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ],
          ),
          const Divider(height: 26),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              TextButton.icon(
                key: Key('appointment-edit-${request.id}'),
                onPressed: onEdit,
                icon: const Icon(Icons.edit_calendar_outlined, size: 18),
                label: Text(l.tr('Edit request', 'Modifier la demande')),
              ),
              TextButton.icon(
                key: Key('appointment-remove-${request.id}'),
                onPressed: onRemove,
                style: TextButton.styleFrom(foregroundColor: cs.error),
                icon: const Icon(Icons.delete_outline, size: 18),
                label: Text(l.tr('Remove', 'Retirer')),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _VisitPreparationCard extends StatelessWidget {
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
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: cs.primary.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(Icons.fact_check_outlined, color: cs.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.tr('Prepare for a care conversation',
                      'Prépare ton échange de soins'),
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 3),
                Text(
                  l.tr(
                    'Review your health timeline and note questions you want to discuss. This does not replace professional medical advice.',
                    'Consulte ta chronologie de santé et note les questions que tu souhaites aborder. Cela ne remplace pas un avis médical professionnel.',
                  ),
                  style: TextStyle(color: cs.onSurfaceVariant, height: 1.32),
                ),
                const SizedBox(height: 7),
                TextButton.icon(
                  key: const Key('appointment-open-question-planner'),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const CareConversationPlannerScreen(),
                    ),
                  ),
                  icon: const Icon(Icons.question_answer_outlined, size: 18),
                  label: Text(
                    l.tr('Plan questions', 'Préparer mes questions'),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const HealthTimelineScreen(),
                    ),
                  ),
                  icon: const Icon(Icons.timeline_outlined, size: 18),
                  label: Text(
                    l.tr('Review health timeline',
                        'Consulter la chronologie de santé'),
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

class _RequestDetail extends StatelessWidget {
  const _RequestDetail({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: cs.onSurfaceVariant),
        const SizedBox(width: 9),
        Expanded(child: Text(text)),
      ],
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status});

  final AppointmentRequestStatus status;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: status.color.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        status.label(l),
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: status.color,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}

class _AppointmentRequestForm extends StatefulWidget {
  const _AppointmentRequestForm({
    this.initialFacilityName,
    this.initialCareTeamName,
    this.initialRequest,
  });

  final String? initialFacilityName;
  final String? initialCareTeamName;
  final AppointmentRequestPreview? initialRequest;

  @override
  State<_AppointmentRequestForm> createState() =>
      _AppointmentRequestFormState();
}

class _AppointmentRequestFormState extends State<_AppointmentRequestForm> {
  static const _selectedFacilityId = 'selected-facility';
  static const _selectedCareTeamId = 'selected-care-team';

  final _formKey = GlobalKey<FormState>();
  final _noteController = TextEditingController();
  String? _facility;
  String? _careTeam;
  String? _preferredTiming;
  bool _showTimingError = false;

  String? get _initialFacilityName {
    final value =
        widget.initialRequest?.facilityName ?? widget.initialFacilityName;
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }

  String? get _initialCareTeamName {
    final trimmed =
        (widget.initialRequest?.careTeamName ?? widget.initialCareTeamName)
            ?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }

  bool get _isEditing => widget.initialRequest != null;

  @override
  void initState() {
    super.initState();
    if (_initialFacilityName != null) {
      _facility = _selectedFacilityId;
    }
    if (_initialCareTeamName != null) {
      _careTeam = _selectedCareTeamId;
    }
    _preferredTiming = widget.initialRequest?.preferredTiming;
    _noteController.text = widget.initialRequest?.note ?? '';
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  void _submit() {
    final valid = _formKey.currentState?.validate() ?? false;
    setState(() => _showTimingError = _preferredTiming == null);
    if (!valid || _preferredTiming == null) return;
    final l = context.l10n;
    final facility = _facility == _selectedFacilityId
        ? _initialFacilityName!
        : _facilityOptions
            .singleWhere((option) => option.id == _facility)
            .label(l);
    Navigator.of(context).pop(
      _AppointmentDraft(
        facility: facility,
        careTeam: _careTeam == _selectedCareTeamId
            ? _initialCareTeamName!
            : _careTeamOptions
                .singleWhere((option) => option.id == _careTeam)
                .label(l),
        preferredTiming: _preferredTiming!,
        note: _noteController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final selectedFacility = _initialFacilityName;
    final selectedCareTeam = _initialCareTeamName;
    final facilityItems = <DropdownMenuItem<String>>[
      if (selectedFacility != null)
        DropdownMenuItem(
          value: _selectedFacilityId,
          child: Text(selectedFacility),
        ),
      ..._facilityOptions
          .where((option) => option.label(l) != selectedFacility)
          .map(
            (option) => DropdownMenuItem(
              value: option.id,
              child: Text(option.label(l)),
            ),
          ),
    ];
    final careTeamItems = <DropdownMenuItem<String>>[
      if (selectedCareTeam != null)
        DropdownMenuItem(
          value: _selectedCareTeamId,
          child: Text(selectedCareTeam),
        ),
      ..._careTeamOptions
          .where((option) => option.label(l) != selectedCareTeam)
          .map(
            (option) => DropdownMenuItem(
              value: option.id,
              child: Text(option.label(l)),
            ),
          ),
    ];
    final showsCustomTiming = _preferredTiming != null &&
        !_timingOptions.any((option) => option.label(l) == _preferredTiming);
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
                  _isEditing
                      ? l.tr('Edit saved request',
                          'Modifier la demande enregistrée')
                      : l.tr(
                          'Request an appointment',
                          'Demander un rendez-vous',
                        ),
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 6),
                Text(
                  _isEditing
                      ? l.tr(
                          'Update the care options or timing you would prefer.',
                          'Mets à jour les préférences de soins ou le créneau souhaité.',
                        )
                      : l.tr(
                          'Choose your preferred care options and timing.',
                          'Choisis tes préférences de soins et de disponibilité.',
                        ),
                  style: TextStyle(color: cs.onSurfaceVariant),
                ),
                const SizedBox(height: 18),
                DropdownButtonFormField<String>(
                  key: const Key('appointment-facility-select'),
                  isExpanded: true,
                  initialValue: _facility,
                  decoration: InputDecoration(
                    labelText:
                        l.tr('Preferred facility', 'Établissement souhaité'),
                    prefixIcon: const Icon(Icons.local_hospital_outlined),
                  ),
                  items: facilityItems,
                  onChanged: (value) => setState(() => _facility = value),
                  validator: (value) => value == null
                      ? l.tr('Choose a facility.', 'Choisis un établissement.')
                      : null,
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  key: const Key('appointment-team-select'),
                  isExpanded: true,
                  initialValue: _careTeam,
                  decoration: InputDecoration(
                    labelText: l.tr(
                        'Preferred care team', 'Équipe de soins souhaitée'),
                    prefixIcon: const Icon(Icons.groups_2_outlined),
                  ),
                  items: careTeamItems,
                  onChanged: (value) => setState(() => _careTeam = value),
                  validator: (value) => value == null
                      ? l.tr(
                          'Choose a care team.', 'Choisis une équipe de soins.')
                      : null,
                ),
                const SizedBox(height: 18),
                Text(
                  l.tr('Preferred timing', 'Moment souhaité'),
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (showsCustomTiming)
                      ChoiceChip(
                        key: const Key('appointment-timing-saved'),
                        label: Text(_preferredTiming!),
                        selected: true,
                        onSelected: (_) {},
                      ),
                    ..._timingOptions.map(
                      (option) => ChoiceChip(
                        key: Key('appointment-timing-${option.id}'),
                        label: Text(option.label(l)),
                        selected: _preferredTiming == option.label(l),
                        onSelected: (_) => setState(() {
                          _preferredTiming = option.label(l);
                          _showTimingError = false;
                        }),
                      ),
                    ),
                  ],
                ),
                if (_showTimingError) ...[
                  const SizedBox(height: 6),
                  Text(
                    l.tr('Choose a preferred timing.',
                        'Choisis un moment souhaité.'),
                    style: TextStyle(color: cs.error),
                  ),
                ],
                const SizedBox(height: 16),
                TextFormField(
                  key: const Key('appointment-note-field'),
                  controller: _noteController,
                  maxLines: 3,
                  maxLength: 200,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: l.tr('Note (optional)', 'Note (facultative)'),
                    hintText: l.tr(
                      'Keep it general; it stays in this app session.',
                      'Reste général : cette note reste dans cette session de l’application.',
                    ),
                    helperText: l.tr(
                      'Do not include sensitive information; nothing is sent.',
                      'N’ajoute pas d’information sensible ; rien n’est envoyé.',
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
                  title: _isEditing
                      ? l.tr('Changes stay private',
                          'Les modifications restent privées')
                      : l.tr('Not a booking', 'Ce n’est pas une réservation'),
                  message: _isEditing
                      ? l.tr(
                          'Changes stay in this app session. They do not send, cancel, or change an appointment with a care team.',
                          'Les modifications restent dans cette session de l’application. Elles n’envoient, n’annulent ni ne modifient un rendez-vous auprès d’une équipe de soins.',
                        )
                      : l.tr(
                          'Saving keeps this request in this app session. It does not book an appointment or send it to a care team.',
                          'L’enregistrement conserve cette demande dans cette session de l’application. Il ne réserve pas de rendez-vous et ne l’envoie pas à une équipe de soins.',
                        ),
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  key: const Key('appointment-request-submit'),
                  onPressed: _submit,
                  icon: Icon(
                    _isEditing ? Icons.save_outlined : Icons.add_task_outlined,
                  ),
                  label: Text(
                    _isEditing
                        ? l.tr('Save changes', 'Enregistrer les modifications')
                        : l.tr('Save request', 'Enregistrer la demande'),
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

class _AppointmentDraft {
  const _AppointmentDraft({
    required this.facility,
    required this.careTeam,
    required this.preferredTiming,
    required this.note,
  });

  final String facility;
  final String careTeam;
  final String preferredTiming;
  final String note;
}

extension on AppointmentRequestStatus {
  Color get color => switch (this) {
        AppointmentRequestStatus.pending => const Color(0xFFB54708),
        AppointmentRequestStatus.confirmed => const Color(0xFF067647),
        AppointmentRequestStatus.declined => const Color(0xFFB42318),
      };

  IconData get icon => switch (this) {
        AppointmentRequestStatus.pending => Icons.bookmark_added_outlined,
        AppointmentRequestStatus.confirmed => Icons.check_circle_outline,
        AppointmentRequestStatus.declined => Icons.cancel_outlined,
      };

  String label(L10n l) => switch (this) {
        AppointmentRequestStatus.pending => l.tr('Saved', 'Enregistrée'),
        AppointmentRequestStatus.confirmed => l.tr('Confirmed', 'Confirmé'),
        AppointmentRequestStatus.declined =>
          l.tr('Unavailable', 'Indisponible'),
      };
}

class _TimingOption {
  const _TimingOption(this.id, this.label);

  final String id;
  final String Function(L10n l) label;
}

class _PreviewOption {
  const _PreviewOption(this.id, this.label);

  final String id;
  final String Function(L10n l) label;
}

const _facilityOptions = <_PreviewOption>[
  _PreviewOption('preview-hospital', _previewHospitalLabel),
  _PreviewOption('preview-clinic', _previewClinicLabel),
  _PreviewOption('community-centre', _communityCentreLabel),
];

const _careTeamOptions = <_PreviewOption>[
  _PreviewOption('next-available', _nextAvailableTeamLabel),
  _PreviewOption('haematology', _haematologyTeamLabel),
  _PreviewOption('general-care', _generalCareTeamLabel),
];

const _timingOptions = <_TimingOption>[
  _TimingOption('next-available', _nextAvailableLabel),
  _TimingOption('this-week', _thisWeekLabel),
  _TimingOption('next-week', _nextWeekLabel),
];

String _nextAvailableLabel(L10n l) =>
    l.tr('Next available', 'Dès que possible');
String _thisWeekLabel(L10n l) => l.tr('This week', 'Cette semaine');
String _nextWeekLabel(L10n l) => l.tr('Next week', 'La semaine prochaine');
String _previewHospitalLabel(L10n l) =>
    l.tr('SickleCare General Hospital', 'Hôpital général SickleCare');
String _previewClinicLabel(L10n l) =>
    l.tr('SickleCare Community Clinic', 'Clinique communautaire SickleCare');
String _communityCentreLabel(L10n l) =>
    l.tr('Community care centre', 'Centre de soins communautaire');
String _nextAvailableTeamLabel(L10n l) => l.tr(
      'Care team · next available',
      'Équipe de soins · prochaine disponibilité',
    );
String _haematologyTeamLabel(L10n l) =>
    l.tr('Haematology team', 'Équipe d’hématologie');
String _generalCareTeamLabel(L10n l) =>
    l.tr('General care team', 'Équipe de soins généraux');
