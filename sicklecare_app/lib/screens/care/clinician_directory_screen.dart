import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/strings.dart';
import '../../models/doctor_profile.dart';
import '../../providers/care_ui_provider.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/section_card.dart';
import '../../widgets/status_banner.dart';
import '../doctor/doctor_ui_components.dart';
import 'appointment_request_screen.dart';

/// Patient-facing discovery preview using explicitly fictional clinician data.
/// Production discovery requires an agreed and reviewed directory source.
class ClinicianDirectoryScreen extends StatefulWidget {
  const ClinicianDirectoryScreen({super.key});

  @override
  State<ClinicianDirectoryScreen> createState() =>
      _ClinicianDirectoryScreenState();
}

class _ClinicianDirectoryScreenState extends State<ClinicianDirectoryScreen> {
  final _searchController = TextEditingController();
  String _city = '';
  String _specialty = '';
  String _language = '';
  bool _availableOnly = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<DoctorProfile> _visibleDoctors(List<DoctorProfile> directory) {
    final query = _searchController.text.trim().toLowerCase();
    return directory.where((doctor) {
      if (!doctor.isVerified) return false;
      if (_city.isNotEmpty && doctor.city != _city) return false;
      if (_specialty.isNotEmpty && doctor.specialty != _specialty) {
        return false;
      }
      if (_language.isNotEmpty && !doctor.languages.contains(_language)) {
        return false;
      }
      if (_availableOnly && !doctor.isAvailable) return false;
      if (query.isEmpty) return true;
      final searchable = [
        doctor.fullName,
        doctor.specialty,
        doctor.facilityName,
        doctor.city,
        ...doctor.qualifications,
        ...doctor.languages,
      ].join(' ').toLowerCase();
      return searchable.contains(query);
    }).toList(growable: false);
  }

  Future<void> _openFilters(List<DoctorProfile> directory) async {
    final verified = directory.where((doctor) => doctor.isVerified);
    final cities = verified.map((doctor) => doctor.city).toSet().toList()
      ..sort();
    final specialties =
        verified.map((doctor) => doctor.specialty).toSet().toList()..sort();
    final languages =
        verified.expand((doctor) => doctor.languages).toSet().toList()..sort();
    final result = await showModalBottomSheet<_DirectoryFilters>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => _DirectoryFilterSheet(
        cities: cities,
        specialties: specialties,
        languages: languages,
        initial: _DirectoryFilters(
          city: _city,
          specialty: _specialty,
          language: _language,
          availableOnly: _availableOnly,
        ),
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      _city = result.city;
      _specialty = result.specialty;
      _language = result.language;
      _availableOnly = result.availableOnly;
    });
  }

  void _clearFilters() {
    setState(() {
      _city = '';
      _specialty = '';
      _language = '';
      _availableOnly = false;
      _searchController.clear();
    });
  }

  Future<void> _showDoctor(DoctorProfile doctor) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => _ClinicianDetailsSheet(
        doctor: doctor,
        onPrepareRequest: () {
          Navigator.of(sheetContext).pop();
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => AppointmentRequestScreen(
                initialFacilityName: doctor.facilityName,
                initialCareTeamName: doctor.fullName,
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final care = context.watch<CareUiProvider>();
    if (care.isLoading && !care.hasLoaded) {
      return Scaffold(
        appBar:
            AppBar(title: Text(l.tr('Find a clinician', 'Trouver un médecin'))),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (!care.hasLoaded && care.errorMessage != null) {
      return Scaffold(
        appBar:
            AppBar(title: Text(l.tr('Find a clinician', 'Trouver un médecin'))),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: StatusBanner(
              tone: StatusBannerTone.error,
              title: l.tr('Directory unavailable', 'Annuaire indisponible'),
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
    if (!care.hasLoaded) {
      return Scaffold(
        appBar: AppBar(
          title: Text(l.tr('Find a clinician', 'Trouver un médecin')),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final doctors = _visibleDoctors(care.doctorDirectory);
    final hasReviewedProfiles =
        care.doctorDirectory.any((doctor) => doctor.isVerified);
    final hasFilters = _city.isNotEmpty ||
        _specialty.isNotEmpty ||
        _language.isNotEmpty ||
        _availableOnly;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.tr('Find a clinician', 'Trouver un médecin')),
        actions: [
          IconButton(
            key: const Key('clinician-directory-filters'),
            tooltip: l.tr('Filter clinicians', 'Filtrer les médecins'),
            onPressed: () => _openFilters(care.doctorDirectory),
            icon: const Icon(Icons.tune_rounded),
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
              key: const Key('clinician-directory-list'),
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 30),
              children: [
                StatusBanner(
                  tone: StatusBannerTone.warning,
                  title: l.tr(
                    'Fictional directory preview',
                    'Aperçu d’un annuaire fictif',
                  ),
                  message: l.tr(
                    'Every name, qualification, location and availability below is sample content. No clinician is listed as a real or confirmed provider.',
                    'Tous les noms, qualifications, lieux et disponibilités ci-dessous sont des exemples. Aucun médecin n’est présenté comme un professionnel réel ou confirmé.',
                  ),
                ),
                const SizedBox(height: 14),
                SectionCard(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Theme.of(context).colorScheme.primary,
                      Color.lerp(
                        Theme.of(context).colorScheme.primary,
                        Colors.black,
                        .24,
                      )!,
                    ],
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.medical_services_outlined,
                        color: Colors.white,
                        size: 30,
                      ),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l.tr(
                                'Care from the right professional',
                                'Trouver le bon professionnel de santé',
                              ),
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              l.tr(
                                'Search sample profiles by specialty, city and language.',
                                'Recherche des profils d’exemple par spécialité, ville et langue.',
                              ),
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: .9),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  key: const Key('clinician-directory-search'),
                  controller: _searchController,
                  textInputAction: TextInputAction.search,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: l.tr(
                      'Search clinicians, specialties or facilities',
                      'Rechercher un médecin, une spécialité ou un établissement',
                    ),
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchController.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip:
                                l.tr('Clear search', 'Effacer la recherche'),
                            onPressed: () => setState(_searchController.clear),
                            icon: const Icon(Icons.close),
                          ),
                  ),
                ),
                if (hasFilters || _searchController.text.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 7,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (_city.isNotEmpty)
                        _ActiveFilterChip(
                          label: _city,
                          onDeleted: () => setState(() => _city = ''),
                        ),
                      if (_specialty.isNotEmpty)
                        _ActiveFilterChip(
                          label: _specialty,
                          onDeleted: () => setState(() => _specialty = ''),
                        ),
                      if (_language.isNotEmpty)
                        _ActiveFilterChip(
                          label: _language,
                          onDeleted: () => setState(() => _language = ''),
                        ),
                      if (_availableOnly)
                        _ActiveFilterChip(
                          label: l.tr(
                              'Example available', 'Disponibilité exemple'),
                          onDeleted: () =>
                              setState(() => _availableOnly = false),
                        ),
                      TextButton(
                        onPressed: _clearFilters,
                        child: Text(l.tr('Clear all', 'Tout effacer')),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 18),
                DoctorSectionHeader(
                  title: l.tr('Directory preview', 'Aperçu de l’annuaire'),
                  subtitle: l.tr(
                    '${doctors.length} sample ${doctors.length == 1 ? 'profile' : 'profiles'}',
                    '${doctors.length} profil${doctors.length == 1 ? '' : 's'} d’exemple',
                  ),
                ),
                const SizedBox(height: 10),
                if (doctors.isEmpty)
                  SectionCard(
                    child: EmptyState(
                      icon: Icons.search_off_outlined,
                      title: hasReviewedProfiles
                          ? l.tr(
                              'No sample profiles match',
                              'Aucun profil d’exemple correspondant',
                            )
                          : l.tr(
                              'No reviewed clinician profiles yet',
                              'Aucun profil de médecin vérifié pour le moment',
                            ),
                      subtitle: hasReviewedProfiles
                          ? l.tr(
                              'Try a different search or remove one of the filters.',
                              'Essaie une autre recherche ou retire un filtre.',
                            )
                          : l.tr(
                              'Profiles appear here only after an authorized reviewer approves their professional credentials.',
                              'Les profils apparaîtront ici après validation des justificatifs professionnels par un responsable autorisé.',
                            ),
                    ),
                  )
                else
                  ...doctors.map(
                    (doctor) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _ClinicianCard(
                        doctor: doctor,
                        onTap: () => _showDoctor(doctor),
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

class _ClinicianCard extends StatelessWidget {
  const _ClinicianCard({required this.doctor, required this.onTap});

  final DoctorProfile doctor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    return SectionCard(
      onTap: onTap,
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DoctorAvatar(
                name: doctor.fullName,
                radius: 24,
                showAvailability: true,
                isAvailable: doctor.isAvailable,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      doctor.fullName,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      doctor.specialty,
                      style: TextStyle(color: cs.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 7,
            runSpacing: 6,
            children: [
              _SampleBadge(
                label: l.tr('Verified · sample', 'Vérifié · exemple'),
                icon: Icons.verified_outlined,
                color: const Color(0xFF3B7658),
              ),
              _SampleBadge(
                label: doctor.isAvailable
                    ? l.tr('Availability example', 'Disponibilité exemple')
                    : l.tr('Unavailable example', 'Indisponibilité exemple'),
                icon: doctor.isAvailable
                    ? Icons.schedule_outlined
                    : Icons.event_busy_outlined,
                color: cs.primary,
              ),
            ],
          ),
          const SizedBox(height: 10),
          _ClinicianMetaLine(
            icon: Icons.local_hospital_outlined,
            text: '${doctor.facilityName} · ${doctor.city}',
          ),
          if (doctor.yearsOfExperience != null) ...[
            const SizedBox(height: 6),
            _ClinicianMetaLine(
              icon: Icons.timeline_outlined,
              text: l.tr(
                '${doctor.yearsOfExperience} years of experience · sample',
                '${doctor.yearsOfExperience} ans d’expérience · exemple',
              ),
            ),
          ],
          if (doctor.languages.isNotEmpty) ...[
            const SizedBox(height: 6),
            _ClinicianMetaLine(
              icon: Icons.translate_outlined,
              text: doctor.languages.join(' · '),
            ),
          ],
          const SizedBox(height: 10),
          Text(
            l.tr('View sample profile', 'Voir le profil d’exemple'),
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: cs.primary,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}

class _ClinicianMetaLine extends StatelessWidget {
  const _ClinicianMetaLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 17,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 8),
        Expanded(child: Text(text)),
      ],
    );
  }
}

class _SampleBadge extends StatelessWidget {
  const _SampleBadge({
    required this.label,
    required this.icon,
    required this.color,
  });

  final String label;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .1),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}

class _ActiveFilterChip extends StatelessWidget {
  const _ActiveFilterChip({required this.label, required this.onDeleted});

  final String label;
  final VoidCallback onDeleted;

  @override
  Widget build(BuildContext context) {
    return InputChip(
      label: Text(label),
      onDeleted: onDeleted,
    );
  }
}

class _DirectoryFilterSheet extends StatefulWidget {
  const _DirectoryFilterSheet({
    required this.cities,
    required this.specialties,
    required this.languages,
    required this.initial,
  });

  final List<String> cities;
  final List<String> specialties;
  final List<String> languages;
  final _DirectoryFilters initial;

  @override
  State<_DirectoryFilterSheet> createState() => _DirectoryFilterSheetState();
}

class _DirectoryFilterSheetState extends State<_DirectoryFilterSheet> {
  late String _city = widget.initial.city;
  late String _specialty = widget.initial.specialty;
  late String _language = widget.initial.language;
  late bool _availableOnly = widget.initial.availableOnly;

  Widget _selector({
    required String label,
    required String value,
    required List<String> choices,
    required ValueChanged<String> onChanged,
  }) {
    final l = context.l10n;
    return DropdownButtonFormField<String>(
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: [
        DropdownMenuItem(
          value: '',
          child: Text(l.tr('Any', 'Toutes')),
        ),
        ...choices.map(
          (choice) => DropdownMenuItem(value: choice, child: Text(choice)),
        ),
      ],
      onChanged: (next) => onChanged(next ?? ''),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .88,
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, 18, 20, keyboard + 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l.tr('Filter sample profiles', 'Filtrer les profils d’exemple'),
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 12),
              _selector(
                label: l.tr('City', 'Ville'),
                value: _city,
                choices: widget.cities,
                onChanged: (value) => setState(() => _city = value),
              ),
              const SizedBox(height: 10),
              _selector(
                label: l.tr('Specialty', 'Spécialité'),
                value: _specialty,
                choices: widget.specialties,
                onChanged: (value) => setState(() => _specialty = value),
              ),
              const SizedBox(height: 10),
              _selector(
                label: l.tr('Language', 'Langue'),
                value: _language,
                choices: widget.languages,
                onChanged: (value) => setState(() => _language = value),
              ),
              const SizedBox(height: 4),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: _availableOnly,
                onChanged: (value) => setState(() => _availableOnly = value),
                title: Text(
                  l.tr(
                    'Show sample profiles marked available',
                    'Afficher les profils d’exemple indiqués disponibles',
                  ),
                ),
                subtitle: Text(
                  l.tr(
                    'This is illustrative and does not confirm real availability.',
                    'Cet exemple ne confirme aucune disponibilité réelle.',
                  ),
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                key: const Key('clinician-directory-apply-filters'),
                onPressed: () => Navigator.of(context).pop(
                  _DirectoryFilters(
                    city: _city,
                    specialty: _specialty,
                    language: _language,
                    availableOnly: _availableOnly,
                  ),
                ),
                child: Text(l.tr('Show profiles', 'Afficher les profils')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DirectoryFilters {
  const _DirectoryFilters({
    required this.city,
    required this.specialty,
    required this.language,
    required this.availableOnly,
  });

  final String city;
  final String specialty;
  final String language;
  final bool availableOnly;
}

class _ClinicianDetailsSheet extends StatelessWidget {
  const _ClinicianDetailsSheet({
    required this.doctor,
    required this.onPrepareRequest,
  });

  final DoctorProfile doctor;
  final VoidCallback onPrepareRequest;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .88,
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            20,
            18,
            20,
            MediaQuery.viewInsetsOf(context).bottom + 24,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: DoctorAvatar(
                  name: doctor.fullName,
                  radius: 32,
                  showAvailability: true,
                  isAvailable: doctor.isAvailable,
                ),
              ),
              const SizedBox(height: 12),
              Center(
                child: Text(
                  doctor.fullName,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
              const SizedBox(height: 4),
              Center(
                child: Text(
                  doctor.specialty,
                  style: TextStyle(color: cs.onSurfaceVariant),
                ),
              ),
              const SizedBox(height: 14),
              StatusBanner(
                tone: StatusBannerTone.warning,
                title:
                    l.tr('Sample profile only', 'Profil d’exemple uniquement'),
                message: l.tr(
                  'This fictional profile cannot confirm credentials, care, contact details or appointment availability.',
                  'Ce profil fictif ne confirme ni les qualifications, ni les soins, ni les coordonnées, ni la disponibilité pour un rendez-vous.',
                ),
              ),
              const SizedBox(height: 14),
              _ClinicianMetaLine(
                icon: Icons.local_hospital_outlined,
                text: '${doctor.facilityName} · ${doctor.city}',
              ),
              const SizedBox(height: 10),
              _ClinicianMetaLine(
                icon: Icons.school_outlined,
                text: doctor.qualifications.join(', '),
              ),
              if (doctor.yearsOfExperience != null) ...[
                const SizedBox(height: 10),
                _ClinicianMetaLine(
                  icon: Icons.timeline_outlined,
                  text: l.tr(
                    '${doctor.yearsOfExperience} years of experience · sample',
                    '${doctor.yearsOfExperience} ans d’expérience · exemple',
                  ),
                ),
              ],
              if (doctor.languages.isNotEmpty) ...[
                const SizedBox(height: 10),
                _ClinicianMetaLine(
                  icon: Icons.translate_outlined,
                  text: doctor.languages.join(' · '),
                ),
              ],
              const SizedBox(height: 10),
              _ClinicianMetaLine(
                icon: Icons.schedule_outlined,
                text: doctor.availabilitySummary,
              ),
              if (doctor.bio.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(doctor.bio),
              ],
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  key: const Key('clinician-directory-prepare-request'),
                  onPressed: onPrepareRequest,
                  icon: const Icon(Icons.calendar_month_outlined),
                  label: Text(
                    l.tr(
                      'Prepare a sample appointment request',
                      'Préparer une demande de rendez-vous exemple',
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
