import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/strings.dart';
import '../../providers/reminder_provider.dart';
import '../../widgets/section_card.dart';
import '../../widgets/status_banner.dart';
import '../reminders_screen.dart';

/// Session-only preview of future notification preferences.
class NotificationPreferencesPreviewScreen extends StatefulWidget {
  const NotificationPreferencesPreviewScreen({super.key});

  @override
  State<NotificationPreferencesPreviewScreen> createState() =>
      _NotificationPreferencesPreviewScreenState();
}

class _NotificationPreferencesPreviewScreenState
    extends State<NotificationPreferencesPreviewScreen> {
  bool _appointmentUpdates = true;
  bool _learningReminders = false;
  bool _communityActivity = false;
  bool _quietHoursEnabled = true;
  TimeOfDay _quietStart = const TimeOfDay(hour: 22, minute: 0);
  TimeOfDay _quietEnd = const TimeOfDay(hour: 7, minute: 0);

  Future<void> _pickQuietTime({required bool isStart}) async {
    final selected = await showTimePicker(
      context: context,
      initialTime: isStart ? _quietStart : _quietEnd,
    );
    if (selected == null || !mounted) return;
    setState(() {
      if (isStart) {
        _quietStart = selected;
      } else {
        _quietEnd = selected;
      }
    });
  }

  void _savePreview() {
    final l = context.l10n;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l.tr(
          'Preference preview only. Nothing was saved or scheduled.',
          'Aperçu uniquement. Rien n’a été enregistré ni programmé.',
        )),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final reminders = context.watch<ReminderProvider>();
    final activeLocalReminders =
        reminders.items.where((item) => item.enabled).length;
    return Scaffold(
      appBar: AppBar(
        title: Text(
            l.tr('Notification preferences', 'Préférences de notification')),
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
              children: [
                StatusBanner(
                  tone: StatusBannerTone.warning,
                  title: l.tr('Preferences are a UI preview',
                      'Les préférences sont un aperçu d’interface'),
                  message: l.tr(
                    'These switches and quiet hours are kept only while this screen is open. They do not create push, SMS, community or care-team notifications.',
                    'Ces options et heures calmes restent uniquement sur cet écran. Elles ne créent aucune notification push, SMS, communauté ou équipe de soins.',
                  ),
                ),
                const SizedBox(height: 14),
                SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.alarm_on_outlined, color: cs.primary),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Text(
                                l.tr('Local reminders on this phone',
                                    'Rappels locaux sur ce téléphone'),
                                style: Theme.of(context).textTheme.titleMedium),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(l.tr(
                        '$activeLocalReminders active reminder(s) are managed separately from this preview.',
                        '$activeLocalReminders rappel(s) actif(s) sont gérés séparément de cet aperçu.',
                      )),
                      const SizedBox(height: 9),
                      OutlinedButton.icon(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const RemindersScreen(),
                          ),
                        ),
                        icon: const Icon(Icons.settings_outlined),
                        label: Text(l.tr('Manage local reminders',
                            'Gérer les rappels locaux')),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                    l.tr('Planned notification types',
                        'Types de notification prévus'),
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        )),
                const SizedBox(height: 5),
                Text(l.tr(
                  'Choose what would be useful in a future connected version.',
                  'Choisis ce qui serait utile dans une future version connectée.',
                )),
                const SizedBox(height: 9),
                SectionCard(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(
                    children: [
                      SwitchListTile.adaptive(
                        value: _appointmentUpdates,
                        onChanged: (value) =>
                            setState(() => _appointmentUpdates = value),
                        title: Text(l.tr('Appointment updates',
                            'Mises à jour de rendez-vous')),
                        subtitle: Text(l.tr('Confirmation or schedule changes',
                            'Confirmation ou modification d’horaire')),
                        secondary: const Icon(Icons.calendar_month_outlined),
                      ),
                      const Divider(height: 1),
                      SwitchListTile.adaptive(
                        value: _learningReminders,
                        onChanged: (value) =>
                            setState(() => _learningReminders = value),
                        title: Text(
                            l.tr('Learning reminders', 'Rappels éducatifs')),
                        subtitle: Text(l.tr(
                            'Optional prompts for reviewed content',
                            'Rappels facultatifs pour les contenus relus')),
                        secondary: const Icon(Icons.menu_book_outlined),
                      ),
                      const Divider(height: 1),
                      SwitchListTile.adaptive(
                        value: _communityActivity,
                        onChanged: (value) =>
                            setState(() => _communityActivity = value),
                        title: Text(l.tr(
                            'Community activity', 'Activité communautaire')),
                        subtitle: Text(l.tr(
                            'Replies and supportive interactions',
                            'Réponses et interactions de soutien')),
                        secondary: const Icon(Icons.forum_outlined),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                SectionCard(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(
                    children: [
                      SwitchListTile.adaptive(
                        value: _quietHoursEnabled,
                        onChanged: (value) =>
                            setState(() => _quietHoursEnabled = value),
                        title: Text(l.tr('Quiet hours', 'Heures calmes')),
                        subtitle: Text(l.tr(
                            'Planned for non-urgent updates only',
                            'Prévues uniquement pour les notifications non urgentes')),
                        secondary: const Icon(Icons.bedtime_outlined),
                      ),
                      if (_quietHoursEnabled) ...[
                        const Divider(height: 1),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
                          child: Row(
                            children: [
                              Expanded(
                                child: _QuietTimeButton(
                                  label: l.tr('From', 'De'),
                                  time: _quietStart.format(context),
                                  onTap: () => _pickQuietTime(isStart: true),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _QuietTimeButton(
                                  label: l.tr('Until', 'À'),
                                  time: _quietEnd.format(context),
                                  onTap: () => _pickQuietTime(isStart: false),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                StatusBanner(
                  tone: StatusBannerTone.info,
                  title: l.tr('Urgent access stays separate',
                      'L’accès aux urgences reste distinct'),
                  message: l.tr(
                    'This preview does not change emergency contacts, local alarms or Crisis mode.',
                    'Cet aperçu ne modifie pas les contacts d’urgence, les alarmes locales ou le mode crise.',
                  ),
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: _savePreview,
                  icon: const Icon(Icons.visibility_outlined),
                  label: Text(l.tr('Save preference preview',
                      'Enregistrer l’aperçu des préférences')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _QuietTimeButton extends StatelessWidget {
  const _QuietTimeButton({
    required this.label,
    required this.time,
    required this.onTap,
  });

  final String label;
  final String time;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => OutlinedButton(
        onPressed: onTap,
        child: Row(
          children: [
            Expanded(child: Text(label)),
            Text(time, style: const TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
      );
}
