import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/strings.dart';
import '../../providers/care_ui_provider.dart';
import '../../widgets/section_card.dart';
import '../../widgets/status_banner.dart';
import '../facilities/facilities_screen.dart';
import 'appointment_request_screen.dart';
import 'care_partner_access_screen.dart';
import 'community_support_screen.dart';
import 'teleconsultation_preview_screen.dart';
import 'care_conversation_planner_screen.dart';
import 'clinician_directory_screen.dart';
import 'crisis_tracking_screen.dart';
import 'education_library_screen.dart';
import 'emergency_information_screen.dart';
import 'health_timeline_screen.dart';
import 'medication_hydration_screen.dart';
import 'warrior_health_profile_screen.dart';

/// Entry point for the richer warrior experience. All information is supplied
/// by [CareUiProvider]'s mock adapter until the data contract is approved.
class CareHubScreen extends StatelessWidget {
  const CareHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final care = context.watch<CareUiProvider>();
    if (care.isLoading && !care.hasLoaded) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (!care.hasLoaded && care.errorMessage != null) {
      return Scaffold(
        appBar: AppBar(title: Text(l.tr('My care', 'Mes soins'))),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: StatusBanner(
              tone: StatusBannerTone.error,
              title: l.tr(
                  'Care tools unavailable', 'Outils de soins indisponibles'),
              message: care.errorMessage,
              action: TextButton.icon(
                onPressed: care.retry,
                icon: const Icon(Icons.refresh),
                label: Text(l.tr('Try again', 'Réessayer')),
              ),
            ),
          ),
        ),
      );
    }

    final profile = care.warriorProfile;
    if (profile == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final progress = care.hydrationProgress.clamp(0.0, 1.0);
    return Scaffold(
      appBar: AppBar(title: Text(l.tr('My care', 'Mes soins'))),
      body: RefreshIndicator(
        onRefresh: () => care.load(force: true),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 30),
              children: [
                StatusBanner(
                  tone: StatusBannerTone.info,
                  title: l.tr('Your care space', 'Ton espace de soins'),
                  message: l.tr(
                    'Use these tools to organise your health information before care conversations. They do not replace professional medical advice or a clinical health record.',
                    'Utilise ces outils pour organiser tes informations de santé avant d’échanger avec l’équipe de soins. Ils ne remplacent ni un avis médical professionnel ni un dossier clinique.',
                  ),
                ),
                const SizedBox(height: 16),
                _CareHero(
                  name: profile.displayName,
                  hydrationMl: care.hydrationTodayMl,
                  hydrationGoalMl: care.hydrationGoalMl,
                  progress: progress,
                  crisisCount: care.painCrises.length,
                ),
                const SizedBox(height: 24),
                Text(
                  l.tr('My health tools', 'Mes outils de santé'),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 10),
                _CareLink(
                  icon: Icons.badge_outlined,
                  title: l.tr('Health profile', 'Profil de santé'),
                  subtitle: l.tr(
                    'Genotype, care team, triggers and notes',
                    'Génotype, équipe de soins, facteurs déclenchants et notes',
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          WarriorHealthProfileScreen(profile: profile),
                    ),
                  ),
                ),
                _CareLink(
                  icon: Icons.monitor_heart_outlined,
                  title: l.tr('Pain & symptom tracker',
                      'Suivi des douleurs et symptômes'),
                  subtitle: l.tr(
                    'Log a crisis or everyday symptoms with severity',
                    'Note une crise ou des symptômes quotidiens avec leur intensité',
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => const CrisisTrackingScreen()),
                  ),
                ),
                _CareLink(
                  icon: Icons.medication_outlined,
                  title: l.tr(
                      'Medicines & hydration', 'Médicaments et hydratation'),
                  subtitle: l.tr(
                    'Medicines, doses and hydration progress',
                    'Médicaments, doses et progression d’hydratation',
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const MedicationHydrationScreen(),
                    ),
                  ),
                ),
                _CareLink(
                  icon: Icons.timeline_outlined,
                  title: l.tr('Health timeline', 'Chronologie de santé'),
                  subtitle: l.tr(
                    'Review your care events in one place',
                    'Consulte tes événements de soins au même endroit',
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => const HealthTimelineScreen()),
                  ),
                ),
                _CareLink(
                  icon: Icons.calendar_month_outlined,
                  title: l.tr('Appointments', 'Rendez-vous'),
                  subtitle: l.tr(
                    'Prepare a request for your care team',
                    'Prépare une demande pour ton équipe de soins',
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const AppointmentRequestScreen(),
                    ),
                  ),
                ),
                _CareLink(
                  icon: Icons.video_call_outlined,
                  title: l.tr('Video visit preparation',
                      'Préparer une téléconsultation'),
                  subtitle: l.tr(
                    'Review privacy and preview a sample waiting room',
                    'Consulte la confidentialité et prévisualise une salle d’attente',
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const TeleconsultationPreviewScreen(),
                    ),
                  ),
                ),
                _CareLink(
                  icon: Icons.medical_services_outlined,
                  title: l.tr('Find a clinician', 'Trouver un médecin'),
                  subtitle: l.tr(
                    'Search sample professional profiles and review filters',
                    'Explore des profils professionnels d’exemple et les filtres',
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const ClinicianDirectoryScreen(),
                    ),
                  ),
                ),
                _CareLink(
                  icon: Icons.question_answer_outlined,
                  title: l.tr('Plan visit questions', 'Préparer mes questions'),
                  subtitle: l.tr(
                    'Keep a personal list for your next care conversation',
                    'Garde une liste personnelle pour ton prochain échange de soins',
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const CareConversationPlannerScreen(),
                    ),
                  ),
                ),
                _CareLink(
                  icon: Icons.volunteer_activism_outlined,
                  title:
                      l.tr('Care partner access', 'Accès d’un proche aidant'),
                  subtitle: l.tr(
                    'Review a private, time-limited sharing consent',
                    'Prévisualise un consentement de partage privé et limité dans le temps',
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const CarePartnerAccessScreen(),
                    ),
                  ),
                ),
                _CareLink(
                  icon: Icons.forum_outlined,
                  title: l.tr('Community & support', 'Communauté et soutien'),
                  subtitle: l.tr(
                    'Explore supportive topics and safety guidelines',
                    'Explore des thèmes de soutien et les règles de sécurité',
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const CommunitySupportScreen(),
                    ),
                  ),
                ),
                _CareLink(
                  icon: Icons.menu_book_outlined,
                  title: l.tr('Learning & support', 'Apprendre et se préparer'),
                  subtitle: l.tr(
                    'Prepare for visits and review planned topics',
                    'Prépare tes visites et consulte les thèmes prévus',
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const EducationLibraryScreen(),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  l.tr('Urgent care & support', 'Urgence et soutien'),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 10),
                _CareLink(
                  icon: Icons.emergency_outlined,
                  title:
                      l.tr('Emergency information', 'Informations d’urgence'),
                  subtitle: l.tr(
                    'A clear emergency card and trusted contact',
                    'Une carte d’urgence claire et un contact de confiance',
                  ),
                  accent: Theme.of(context).colorScheme.error,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const EmergencyInformationScreen(),
                    ),
                  ),
                ),
                _CareLink(
                  icon: Icons.local_hospital_outlined,
                  title: l.tr('Find a healthcare facility',
                      'Trouver un établissement de santé'),
                  subtitle: l.tr(
                    'Search, filter and inspect nearby care facilities',
                    'Recherche, filtre et consulte les établissements de santé proches',
                  ),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => FacilitiesScreen(
                        facilities: care.facilities,
                        onRefresh: () => care.load(force: true),
                        onFacilitySelected: care.selectFacility,
                        locationLabel: l.tr(
                          'Douala · nearby facilities',
                          'Douala · établissements proches',
                        ),
                      ),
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

class _CareHero extends StatelessWidget {
  const _CareHero({
    required this.name,
    required this.hydrationMl,
    required this.hydrationGoalMl,
    required this.progress,
    required this.crisisCount,
  });

  final String name;
  final int hydrationMl;
  final int hydrationGoalMl;
  final double progress;
  final int crisisCount;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return SectionCard(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [cs.primary, Color.lerp(cs.primary, Colors.black, 0.24)!],
      ),
      child: Row(
        children: [
          SizedBox(
            width: 84,
            height: 84,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 84,
                  height: 84,
                  child: CircularProgressIndicator(
                    value: progress,
                    strokeWidth: 8,
                    color: Colors.white,
                    backgroundColor: Colors.white.withValues(alpha: 0.22),
                  ),
                ),
                Text(
                  '${(progress * 100).round()}%',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n.tr(
                    'A clearer care view, $name',
                    'Une vue plus claire de tes soins, $name',
                  ),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 5),
                Text(
                  context.l10n.tr(
                    '${(hydrationMl / 1000).toStringAsFixed(1)} L of ${(hydrationGoalMl / 1000).toStringAsFixed(1)} L hydration goal',
                    '${(hydrationMl / 1000).toStringAsFixed(1)} L sur ${(hydrationGoalMl / 1000).toStringAsFixed(1)} L d’objectif d’hydratation',
                  ),
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.9)),
                ),
                const SizedBox(height: 4),
                Text(
                  context.l10n.tr(
                    '$crisisCount recent crisis ${crisisCount == 1 ? 'entry' : 'entries'}',
                    '$crisisCount entrée${crisisCount == 1 ? '' : 's'} de crise récente${crisisCount == 1 ? '' : 's'}',
                  ),
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.82),
                    fontSize: 12.5,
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

class _CareLink extends StatelessWidget {
  const _CareLink({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.accent,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final color = accent ?? cs.primary;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SectionCard(
        onTap: onTap,
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.11),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: cs.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}
