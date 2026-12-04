import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/strings.dart';
import '../../models/health_tracking.dart';
import '../../providers/care_ui_provider.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/section_card.dart';
import '../../widgets/status_banner.dart';
import 'health_timeline_screen.dart';

/// Medication reminder and hydration UI backed only by the mock care provider.
class MedicationHydrationScreen extends StatelessWidget {
  const MedicationHydrationScreen({super.key});

  Future<void> _configureHydrationReminder(BuildContext context) async {
    final care = context.read<CareUiProvider>();
    final interval = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        final l = sheetContext.l10n;
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.85,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l.tr(
                      'Hydration reminder schedule',
                      'Programmation du rappel d’hydratation',
                    ),
                    style: Theme.of(sheetContext).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l.tr(
                      'Choose how often you want to be reminded. This screen does not activate device notifications.',
                      'Choisis la fréquence des rappels souhaitée. Cet écran n’active pas de notification sur l’appareil.',
                    ),
                    style: TextStyle(
                      color:
                          Theme.of(sheetContext).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final hours in const [1, 2, 3, 4])
                        ChoiceChip(
                          key: Key('hydration-reminder-${hours}h'),
                          label: Text(
                            _hydrationIntervalLabel(sheetContext, hours),
                          ),
                          selected:
                              care.hydrationReminderIntervalHours == hours,
                          onSelected: (_) => Navigator.pop(sheetContext, hours),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton(
                      onPressed: () => Navigator.pop(sheetContext),
                      child: Text(l.tr('Cancel', 'Annuler')),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    if (interval != null && context.mounted) {
      context
          .read<CareUiProvider>()
          .setHydrationReminderIntervalHours(interval);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.l10n.tr(
              'Hydration reminder schedule set to ${_hydrationIntervalLabel(context, interval).toLowerCase()} for this session.',
              'Programmation du rappel d’hydratation réglée sur ${_hydrationIntervalLabel(context, interval).toLowerCase()} pour cette session.',
            ),
          ),
        ),
      );
    }
  }

  Future<void> _addMedication(BuildContext context) async {
    final name = TextEditingController();
    final dosage = TextEditingController();
    final schedule = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final medication = await showModalBottomSheet<MedicationPlan>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        final l = sheetContext.l10n;
        return Padding(
          padding: EdgeInsets.only(
            left: 18,
            right: 18,
            top: 18,
            bottom: MediaQuery.viewInsetsOf(sheetContext).bottom + 20,
          ),
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l.tr('Add medication', 'Ajouter un médicament'),
                    style: Theme.of(sheetContext).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l.tr(
                      'Add a medicine to your care list. Follow a clinician’s prescription and care plan.',
                      'Ajoute un médicament à ta liste de soins. Suis toujours l’ordonnance et le plan de soins de ton professionnel de santé.',
                    ),
                    style: TextStyle(
                      color:
                          Theme.of(sheetContext).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: name,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(
                      labelText: l.tr('Medication name', 'Nom du médicament'),
                      prefixIcon: const Icon(Icons.medication_outlined),
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? l.tr(
                            'Enter a medication name.',
                            'Saisis le nom du médicament.',
                          )
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: dosage,
                    decoration: InputDecoration(
                      labelText: l.tr('Dose', 'Dose'),
                      hintText: l.tr('e.g. 500 mg', 'ex. 500 mg'),
                      prefixIcon: const Icon(Icons.scale_outlined),
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? l.tr('Enter a dose.', 'Saisis une dose.')
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: schedule,
                    decoration: InputDecoration(
                      labelText: l.tr('Schedule', 'Horaire'),
                      hintText: l.tr('e.g. Every morning', 'ex. Chaque matin'),
                      prefixIcon: const Icon(Icons.schedule_outlined),
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? l.tr('Enter a schedule.', 'Saisis un horaire.')
                        : null,
                  ),
                  const SizedBox(height: 18),
                  FilledButton(
                    onPressed: () {
                      if (!(formKey.currentState?.validate() ?? false)) return;
                      Navigator.pop(
                        sheetContext,
                        MedicationPlan(
                          id: 'preview-medication-${DateTime.now().millisecondsSinceEpoch}',
                          name: name.text.trim(),
                          dosage: dosage.text.trim(),
                          scheduleLabel: schedule.text.trim(),
                        ),
                      );
                    },
                    child:
                        Text(l.tr('Add medication', 'Ajouter le médicament')),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
    name.dispose();
    dosage.dispose();
    schedule.dispose();
    if (medication != null && context.mounted) {
      final didSave = context.read<CareUiProvider>().addMedication(medication);
      if (didSave) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              context.l10n.tr(
                'Medication added to your care list.',
                'Médicament ajouté à ta liste de soins.',
              ),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final care = context.watch<CareUiProvider>();
    final progress = care.hydrationProgress.clamp(0.0, 1.0).toDouble();
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title:
            Text(l.tr('Medicines & hydration', 'Médicaments et hydratation')),
        actions: [
          IconButton(
            tooltip: l.tr('Add medication', 'Ajouter un médicament'),
            onPressed: () => _addMedication(context),
            icon: const Icon(Icons.add),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 30),
              children: [
                StatusBanner(
                  tone: StatusBannerTone.info,
                  title: l.tr('Your daily routine', 'Ta routine quotidienne'),
                  message: l.tr(
                    'Use this space to track prescribed medicines, dose actions and hydration. It does not prescribe medication or activate device notifications.',
                    'Utilise cet espace pour suivre les médicaments prescrits, les prises et l’hydratation. Il ne prescrit pas de médicament et n’active pas de notification sur l’appareil.',
                  ),
                ),
                const SizedBox(height: 16),
                SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              color: cs.primary.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(Icons.water_drop_outlined,
                                color: cs.primary),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l.tr('Today’s hydration',
                                      'Hydratation du jour'),
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  l.tr(
                                    '${care.hydrationTodayMl} ml of ${care.hydrationGoalMl} ml goal',
                                    '${care.hydrationTodayMl} ml sur un objectif de ${care.hydrationGoalMl} ml',
                                  ),
                                  style: TextStyle(color: cs.onSurfaceVariant),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '${(progress * 100).round()}%',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 10,
                          backgroundColor: cs.surfaceContainerHighest,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final amount in const [250, 400, 500])
                            OutlinedButton.icon(
                              onPressed: () {
                                final didLog = care.logHydration(amount);
                                if (didLog) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        l.tr(
                                          '$amount ml added to today’s hydration.',
                                          '$amount ml ajoutés à l’hydratation du jour.',
                                        ),
                                      ),
                                    ),
                                  );
                                }
                              },
                              icon: const Icon(Icons.add),
                              label: Text('$amount ml'),
                            ),
                        ],
                      ),
                      const Divider(height: 28),
                      SwitchListTile.adaptive(
                        key: const Key('hydration-reminder-switch'),
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          l.tr('Hydration reminder', 'Rappel d’hydratation'),
                        ),
                        subtitle: Text(
                          care.hydrationReminderEnabled
                              ? l.tr(
                                  '${_hydrationIntervalLabel(context, care.hydrationReminderIntervalHours)} for this session',
                                  '${_hydrationIntervalLabel(context, care.hydrationReminderIntervalHours)} pour cette session',
                                )
                              : l.tr(
                                  'Reminders paused',
                                  'Rappels en pause',
                                ),
                        ),
                        value: care.hydrationReminderEnabled,
                        onChanged: care.setHydrationReminderEnabled,
                      ),
                      if (care.hydrationReminderEnabled)
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: TextButton.icon(
                            key: const Key('hydration-reminder-interval'),
                            onPressed: () =>
                                _configureHydrationReminder(context),
                            icon: const Icon(Icons.schedule_outlined),
                            label: Text(
                              l.tr('Change interval', 'Modifier l’intervalle'),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l.tr('Medication plan', 'Plan de médicaments'),
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => _addMedication(context),
                      icon: const Icon(Icons.add),
                      label: Text(l.tr('Add', 'Ajouter')),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (care.activeMedications.isEmpty)
                  EmptyState(
                    icon: Icons.medication_outlined,
                    title: l.tr(
                      'No medicines yet',
                      'Aucun médicament pour le moment',
                    ),
                    subtitle: l.tr(
                      'Add medicines you already use to organise your care.',
                      'Ajoute les médicaments que tu utilises déjà pour organiser tes soins.',
                    ),
                  )
                else
                  for (final medication in care.activeMedications) ...[
                    _MedicationCard(medication: medication),
                    const SizedBox(height: 10),
                  ],
                if (care.errorMessage != null) ...[
                  const SizedBox(height: 16),
                  StatusBanner(
                    tone: StatusBannerTone.error,
                    title: l.tr(
                      'Could not update medicines',
                      'Impossible de mettre à jour les médicaments',
                    ),
                    message: care.errorMessage,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

String _hydrationIntervalLabel(BuildContext context, int hours) {
  final l = context.l10n;
  if (hours == 1) return l.tr('Every hour', 'Toutes les heures');
  return l.tr('Every $hours hours', 'Toutes les $hours heures');
}

String _doseStatusLabel(BuildContext context, MedicationDoseStatus status) {
  final l = context.l10n;
  return switch (status) {
    MedicationDoseStatus.taken => l.tr('Taken', 'Prise'),
    MedicationDoseStatus.skipped => l.tr('Skipped', 'Ignorée'),
    MedicationDoseStatus.missed => l.tr('Missed', 'Manquée'),
  };
}

String _doseStatusRecordedMessage(
  BuildContext context,
  MedicationDoseStatus status,
) {
  final label = _doseStatusLabel(context, status);
  return context.l10n.tr(
    '$label recorded.',
    'Statut « $label » enregistré.',
  );
}

class _MedicationCard extends StatelessWidget {
  const _MedicationCard({required this.medication});

  final MedicationPlan medication;

  @override
  Widget build(BuildContext context) {
    final care = context.read<CareUiProvider>();
    final cs = Theme.of(context).colorScheme;
    final l = context.l10n;
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: cs.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(Icons.medication_outlined, color: cs.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      medication.name,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${medication.dosage} · ${medication.scheduleLabel}',
                      style: TextStyle(color: cs.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: l.tr(
                  'Remove medication',
                  'Retirer ce médicament',
                ),
                onPressed: () => care.removeMedication(medication.id),
                icon: const Icon(Icons.close_outlined),
              ),
            ],
          ),
          if (medication.instructions.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              medication.instructions,
              style: TextStyle(color: cs.onSurfaceVariant, height: 1.35),
            ),
          ],
          const SizedBox(height: 10),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: Text(l.tr('Medication reminder', 'Rappel de médicament')),
            subtitle: Text(
              medication.reminderEnabled
                  ? l.tr(
                      'Shown as enabled for this session',
                      'Indiqué comme actif pour cette session',
                    )
                  : l.tr(
                      'Shown as paused for this session',
                      'Indiqué comme mis en pause pour cette session',
                    ),
            ),
            value: medication.reminderEnabled,
            onChanged: (_) => care.toggleMedicationReminder(medication.id),
          ),
          const SizedBox(height: 8),
          Text(
            l.tr('Dose status', 'État de la dose'),
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final status in MedicationDoseStatus.values)
                _DoseStatusButton(
                  key: Key('medication-dose-${medication.id}-${status.name}'),
                  status: status,
                  onPressed: () {
                    care.recordMedicationDose(medication.id, status);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          _doseStatusRecordedMessage(context, status),
                        ),
                      ),
                    );
                  },
                ),
            ],
          ),
          const SizedBox(height: 4),
          TextButton.icon(
            key: Key('medication-history-${medication.id}'),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const HealthTimelineScreen(
                  initialFilter: HealthTimelineEventType.medication,
                ),
              ),
            ),
            icon: const Icon(Icons.history_outlined),
            label: Text(l.tr('View history', 'Voir l’historique')),
          ),
        ],
      ),
    );
  }
}

class _DoseStatusButton extends StatelessWidget {
  const _DoseStatusButton({
    super.key,
    required this.status,
    required this.onPressed,
  });

  final MedicationDoseStatus status;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final icon = switch (status) {
      MedicationDoseStatus.taken => Icons.check_circle_outline,
      MedicationDoseStatus.skipped => Icons.redo_outlined,
      MedicationDoseStatus.missed => Icons.schedule_outlined,
    };

    if (status == MedicationDoseStatus.taken) {
      return FilledButton.tonalIcon(
        onPressed: onPressed,
        icon: Icon(icon),
        label: Text(_doseStatusLabel(context, status)),
      );
    }

    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon),
      label: Text(_doseStatusLabel(context, status)),
    );
  }
}
