import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/strings.dart';
import '../../models/doctor_profile.dart';
import '../../providers/care_ui_provider.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/section_card.dart';
import '../../widgets/status_banner.dart';
import '../../widgets/sync_status_notice.dart';
import 'credential_submission_screen.dart';
import 'doctor_profile_screen.dart';
import 'doctor_schedule_screen.dart';
import 'doctor_ui_components.dart';
import 'doctor_verification_status_screen.dart';
import '../facilities/facilities_screen.dart';
import '../settings/settings_screen.dart';

/// A clinician home workspace designed to work with temporary presentation
/// data. Integrators can pass the current profile values or wire its actions
/// to a provider without changing the screen layout.
class DoctorDashboardScreen extends StatefulWidget {
  const DoctorDashboardScreen({
    super.key,
    this.doctorName = 'Dr. Amara Nfor',
    this.specialty = 'Haematology',
    this.facilityName = 'Buea Regional Hospital',
    this.verificationStatus = DoctorVerificationStatus.pending,
    this.isOffline = false,
    this.pendingSyncCount = 0,
    this.onOpenAppointments,
  });

  final String doctorName;
  final String specialty;
  final String facilityName;
  final DoctorVerificationStatus verificationStatus;
  final bool isOffline;
  final int pendingSyncCount;
  final VoidCallback? onOpenAppointments;

  @override
  State<DoctorDashboardScreen> createState() => _DoctorDashboardScreenState();
}

class _DoctorDashboardScreenState extends State<DoctorDashboardScreen> {
  static const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri'];
  static const _dates = ['12', '13', '14', '15', '16'];

  bool _isAvailable = true;
  bool _isRefreshing = false;
  bool _showEmptySchedule = false;
  int _selectedDay = 0;

  Future<void> _refresh() async {
    setState(() => _isRefreshing = true);
    await Future<void>.delayed(const Duration(milliseconds: 650));
    if (mounted) setState(() => _isRefreshing = false);
  }

  void _openAppointments() {
    final callback = widget.onOpenAppointments;
    if (callback != null) {
      callback();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const DoctorScheduleScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l = context.l10n;
    final care = context.watch<CareUiProvider>();
    final previewProfile = care.doctorProfile;
    final doctorName = previewProfile?.fullName ?? widget.doctorName;
    final specialty = previewProfile?.specialty ?? widget.specialty;
    final facilityName = previewProfile?.facilityName ?? widget.facilityName;
    final verificationStatus =
        previewProfile?.verificationStatus ?? widget.verificationStatus;
    final credentials =
        previewProfile?.credentials ?? const <DoctorCredential>[];
    final isAvailable = previewProfile?.isAvailable ?? _isAvailable;
    final hour = TimeOfDay.now().hour;
    final greeting = hour < 12
        ? l.tr('Good morning', 'Bonjour')
        : hour < 18
            ? l.tr('Good afternoon', 'Bon après-midi')
            : l.tr('Good evening', 'Bonsoir');
    final days = l.fr ? const ['Lun', 'Mar', 'Mer', 'Jeu', 'Ven'] : _days;
    final nameWithoutTitle = doctorName
        .replaceFirst(RegExp(r'^Dr\.?\s*', caseSensitive: false), '')
        .trim();

    return Scaffold(
      appBar: AppBar(
        title: Text(l.tr('Care workspace', 'Espace de soins')),
        actions: [
          IconButton(
            tooltip: l.tr('Verification status', 'Statut de vérification'),
            icon: Badge(
              isLabelVisible:
                  verificationStatus != DoctorVerificationStatus.approved,
              smallSize: 8,
              child: const Icon(Icons.verified_user_outlined),
            ),
            onPressed: () => _openVerification(verificationStatus, credentials),
          ),
          IconButton(
            tooltip: l.tr('Professional profile', 'Profil professionnel'),
            icon: const Icon(Icons.account_circle_outlined),
            onPressed: () => _openProfile(
              doctorName: doctorName,
              specialty: specialty,
              facilityName: facilityName,
              verificationStatus: verificationStatus,
              profile: previewProfile,
            ),
          ),
          IconButton(
            tooltip: l.tr('Settings and account', 'Réglages et compte'),
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        top: false,
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 880),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 30),
                children: [
                  if (widget.isOffline || widget.pendingSyncCount > 0) ...[
                    SyncStatusNotice(
                      isOffline: widget.isOffline,
                      pendingSyncCount: widget.pendingSyncCount,
                      padding: EdgeInsets.zero,
                    ),
                    const SizedBox(height: 12),
                  ],
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                                '$greeting${nameWithoutTitle.isEmpty ? '' : ', Dr. $nameWithoutTitle'}',
                                style: tt.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                )),
                            const SizedBox(height: 3),
                            Text(
                              '$specialty · $facilityName',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: cs.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 14),
                      DoctorAvatar(
                        name: doctorName,
                        showAvailability: true,
                        isAvailable: isAvailable,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  StatusBanner(
                    tone: StatusBannerTone.info,
                    title:
                        l.tr('Professional workspace', 'Espace professionnel'),
                    message: l.tr(
                      'Manage your profile, availability, credentials and verification in one private workspace.',
                      'Gère ton profil, ta disponibilité, tes justificatifs et ta vérification dans un espace privé.',
                    ),
                  ),
                  const SizedBox(height: 18),
                  DoctorStatusBanner(
                    status: verificationStatus,
                    onTap: () =>
                        _openVerification(verificationStatus, credentials),
                  ),
                  const SizedBox(height: 12),
                  SectionCard(
                    padding: const EdgeInsets.fromLTRB(15, 12, 10, 12),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: (isAvailable
                                    ? const Color(0xFF198754)
                                    : cs.outline)
                                .withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            isAvailable
                                ? Icons.toggle_on_outlined
                                : Icons.pause_circle_outline,
                            color: isAvailable
                                ? const Color(0xFF198754)
                                : cs.outline,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isAvailable
                                    ? l.tr('Accepting consultations',
                                        'Accepte les consultations')
                                    : l.tr('Not accepting consultations',
                                        'N’accepte pas les consultations'),
                                style: tt.titleSmall
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                isAvailable
                                    ? l.tr(
                                        'Your availability is marked active.',
                                        'Ta disponibilité est activée.',
                                      )
                                    : l.tr(
                                        'Turn this on when you are ready to receive requests.',
                                        'Active ceci lorsque tu es prêt à recevoir des demandes.',
                                      ),
                                style: TextStyle(
                                    color: cs.onSurfaceVariant, fontSize: 12.5),
                              ),
                            ],
                          ),
                        ),
                        Switch.adaptive(
                          value: isAvailable,
                          onChanged: (value) {
                            setState(() => _isAvailable = value);
                            context
                                .read<CareUiProvider>()
                                .setDoctorAvailability(value);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  value
                                      ? l.tr('You are marked as available.',
                                          'Tu es indiqué comme disponible.')
                                      : l.tr('You are marked as unavailable.',
                                          'Tu es indiqué comme indisponible.'),
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  DoctorSectionHeader(
                    title: l.tr('At a glance', 'En un coup d’œil'),
                    subtitle: l.tr(
                      'Illustrative counts only · no live patient or schedule data.',
                      'Chiffres d’exemple uniquement · aucune donnée patient ou d’agenda en direct.',
                    ),
                    actionLabel: _isRefreshing
                        ? l.tr('Refreshing…', 'Actualisation…')
                        : l.tr('Refresh', 'Actualiser'),
                    onAction: _isRefreshing ? null : _refresh,
                  ),
                  const SizedBox(height: 12),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final columns = constraints.maxWidth >= 700 ? 4 : 2;
                      return GridView.count(
                        crossAxisCount: columns,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        // Metric cards include an icon, a large value and two
                        // supporting lines. A fixed extent prevents a narrow
                        // phone from making their height depend on width and
                        // clipping the final helper line.
                        mainAxisExtent: columns == 4 ? 180 : 184,
                        children: [
                          DoctorMetricCard(
                            label: l.tr(
                                'Today’s sessions', 'Consultations du jour'),
                            value: '8',
                            helper: l.tr('2 remaining', '2 restantes'),
                            icon: Icons.calendar_today_outlined,
                            onTap: _openAppointments,
                          ),
                          DoctorMetricCard(
                            label: l.tr('Care-plan reviews',
                                'Relectures de plan de soins'),
                            value: '4',
                            helper:
                                l.tr('Due this week', 'À faire cette semaine'),
                            icon: Icons.fact_check_outlined,
                            color: Color(0xFF4966C5),
                          ),
                          DoctorMetricCard(
                            label: l.tr('Follow-ups', 'Suivis'),
                            value: '5',
                            helper: l.tr('Next 7 days', 'Prochains 7 jours'),
                            icon: Icons.favorite_outline_rounded,
                            color: Color(0xFFB26A00),
                          ),
                          DoctorMetricCard(
                            label: l.tr('Profile score', 'Profil complété'),
                            value: '86%',
                            helper: l.tr(
                                'Add credentials', 'Ajouter des justificatifs'),
                            icon: Icons.account_circle_outlined,
                            color: const Color(0xFF198754),
                            onTap: () => _openProfile(
                              doctorName: doctorName,
                              specialty: specialty,
                              facilityName: facilityName,
                              verificationStatus: verificationStatus,
                              profile: previewProfile,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: DoctorSectionHeader(
                          title: l.tr(
                              'Today’s schedule', 'Planning d’aujourd’hui'),
                          subtitle: l.tr(
                            'Use the calendar view for all sessions.',
                            'Utilise la vue calendrier pour toutes les consultations.',
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: _showEmptySchedule
                            ? l.tr('Show schedule', 'Afficher le planning')
                            : l.tr('Show empty state', 'Afficher l’état vide'),
                        icon: Icon(
                          _showEmptySchedule
                              ? Icons.calendar_month_outlined
                              : Icons.filter_alt_outlined,
                        ),
                        onPressed: () {
                          setState(
                              () => _showEmptySchedule = !_showEmptySchedule);
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 72,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _days.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final selected = _selectedDay == index;
                        return InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => setState(() => _selectedDay = index),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            width: 56,
                            decoration: BoxDecoration(
                              color: selected
                                  ? cs.primary
                                  : cs.surfaceContainerLow,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  days[index],
                                  style: TextStyle(
                                    color: selected
                                        ? cs.onPrimary
                                        : cs.onSurfaceVariant,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _dates[index],
                                  style: tt.titleMedium?.copyWith(
                                    color:
                                        selected ? cs.onPrimary : cs.onSurface,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: _showEmptySchedule
                        ? SectionCard(
                            key: const ValueKey('empty-schedule'),
                            child: SizedBox(
                              height: 185,
                              child: EmptyState(
                                icon: Icons.event_available_outlined,
                                title: l.tr('No sessions on this day',
                                    'Aucune consultation ce jour'),
                                subtitle: l.tr(
                                  'Your open time can be used for care-plan reviews or preparation.',
                                  'Ton temps libre peut servir aux relectures de plans de soins ou à la préparation.',
                                ),
                              ),
                            ),
                          )
                        : SectionCard(
                            key: const ValueKey('schedule'),
                            onTap: _openAppointments,
                            padding: const EdgeInsets.all(8),
                            child: Column(
                              children: [
                                _ScheduleItem(
                                  time: '09:00',
                                  title: l.tr('New consultation',
                                      'Nouvelle consultation'),
                                  detail: l.tr('30-minute appointment',
                                      'Consultation de 30 minutes'),
                                  color: Color(0xFF4966C5),
                                ),
                                Divider(height: 1),
                                _ScheduleItem(
                                  time: '11:30',
                                  title: l.tr('Care-plan follow-up',
                                      'Suivi du plan de soins'),
                                  detail: l.tr('20-minute appointment',
                                      'Consultation de 20 minutes'),
                                  color: Color(0xFF198754),
                                ),
                                Divider(height: 1),
                                _ScheduleItem(
                                  time: '15:00',
                                  title:
                                      l.tr('Clinical review', 'Revue clinique'),
                                  detail: l.tr('30-minute appointment',
                                      'Consultation de 30 minutes'),
                                  color: Color(0xFFB26A00),
                                ),
                              ],
                            ),
                          ),
                  ),
                  const SizedBox(height: 24),
                  DoctorSectionHeader(
                    title: l.tr('Professional profile', 'Profil professionnel'),
                    subtitle: l.tr(
                      'Keep your verification and credentials current.',
                      'Garde ta vérification et tes justificatifs à jour.',
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _DashboardAction(
                          icon: Icons.account_circle_outlined,
                          title: l.tr('View profile', 'Voir le profil'),
                          onTap: () => _openProfile(
                            doctorName: doctorName,
                            specialty: specialty,
                            facilityName: facilityName,
                            verificationStatus: verificationStatus,
                            profile: previewProfile,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _DashboardAction(
                          icon: Icons.upload_file_outlined,
                          title: l.tr('Credentials', 'Justificatifs'),
                          onTap: () => _openCredentials(verificationStatus),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () =>
                        _openVerification(verificationStatus, credentials),
                    icon: const Icon(Icons.verified_user_outlined),
                    label: Text(l.tr('Review verification status',
                        'Consulter le statut de vérification')),
                  ),
                  const SizedBox(height: 24),
                  DoctorSectionHeader(
                    title: l.tr('Care directory', 'Répertoire de soins'),
                    subtitle: l.tr(
                      'Find nearby facilities and services for care coordination.',
                      'Trouve des établissements et services proches pour coordonner les soins.',
                    ),
                  ),
                  const SizedBox(height: 12),
                  SectionCard(
                    onTap: _openCareDirectory,
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: cs.primary.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            Icons.local_hospital_outlined,
                            color: cs.primary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l.tr('Browse care facilities',
                                    'Parcourir les établissements'),
                                style: tt.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                l.tr(
                                  'Search services, opening hours and contact details.',
                                  'Recherche les services, horaires et coordonnées.',
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: cs.onSurfaceVariant,
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: cs.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _openCredentials(DoctorVerificationStatus verificationStatus) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CredentialSubmissionScreen(
          verificationStatus: verificationStatus,
        ),
      ),
    );
  }

  void _openCareDirectory() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Consumer<CareUiProvider>(
          builder: (context, care, _) {
            final viewState = care.isLoading && !care.hasLoaded
                ? FacilitiesViewState.loading
                : !care.hasLoaded && care.errorMessage != null
                    ? FacilitiesViewState.error
                    : FacilitiesViewState.content;
            return FacilitiesScreen(
              facilities: care.facilities,
              viewState: viewState,
              errorMessage: care.errorMessage,
              onRetry: care.retry,
              onRefresh: () => care.load(force: true),
              onFacilitySelected: care.selectFacility,
              locationLabel: context.l10n.tr(
                'Care network · nearby facilities',
                'Réseau de soins · établissements proches',
              ),
              allowAppointmentRequests: false,
            );
          },
        ),
      ),
    );
  }

  void _openVerification(
    DoctorVerificationStatus verificationStatus,
    List<DoctorCredential> credentials,
  ) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DoctorVerificationStatusScreen(
          status: verificationStatus,
          credentials: credentials,
          onSubmitCredentials: () => _openCredentials(verificationStatus),
        ),
      ),
    );
  }

  void _openProfile({
    required String doctorName,
    required String specialty,
    required String facilityName,
    required DoctorVerificationStatus verificationStatus,
    DoctorProfile? profile,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DoctorProfessionalProfileScreen(
          fullName: doctorName,
          specialty: specialty,
          facilityName: facilityName,
          verificationStatus: verificationStatus,
          profile: profile,
        ),
      ),
    );
  }
}

class _ScheduleItem extends StatelessWidget {
  const _ScheduleItem({
    required this.time,
    required this.title,
    required this.detail,
    required this.color,
  });

  final String time;
  final String title;
  final String detail;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      child: Row(
        children: [
          SizedBox(
            width: 48,
            child: Text(
              time,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: cs.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
          Container(
            width: 4,
            height: 38,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 2),
                Text(detail, style: TextStyle(color: cs.onSurfaceVariant)),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: cs.onSurfaceVariant),
        ],
      ),
    );
  }
}

class _DashboardAction extends StatelessWidget {
  const _DashboardAction({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return SectionCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 17),
      child: Row(
        children: [
          Icon(icon, color: cs.primary),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: cs.onSurfaceVariant),
        ],
      ),
    );
  }
}
