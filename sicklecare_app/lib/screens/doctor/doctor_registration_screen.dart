import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/strings.dart';
import '../doctor/doctor_dashboard_screen.dart';
import '../doctor/doctor_ui_components.dart';
import '../doctor/doctor_verification_status_screen.dart';
import '../../models/doctor_profile.dart';
import '../../providers/care_ui_provider.dart';
import '../../widgets/section_card.dart';

/// UI-facing data emitted after a valid clinician registration form is
/// submitted. The integration layer can map this lightweight draft to its
/// domain model or backend request without making this screen Firebase-aware.
class DoctorRegistrationDraft {
  const DoctorRegistrationDraft({
    required this.fullName,
    required this.email,
    required this.phone,
    required this.specialty,
    required this.licenseNumber,
    required this.qualifications,
    required this.facilityName,
    required this.city,
    required this.languages,
    required this.yearsOfExperience,
    required this.availabilityDays,
    required this.bio,
  });

  final String fullName;
  final String email;
  final String phone;
  final String specialty;
  final String licenseNumber;
  final String qualifications;
  final String facilityName;
  final String city;
  final String languages;
  final int yearsOfExperience;
  final List<String> availabilityDays;
  final String bio;
}

typedef DoctorRegistrationSubmitter = Future<void> Function(
  DoctorRegistrationDraft draft,
);

/// Clinician-specific onboarding screen.
///
/// It is deliberately presentation-only: if [onSubmitted] is omitted, it
/// uses a brief in-memory loading state and routes to the mock dashboard.
class DoctorRegistrationScreen extends StatefulWidget {
  const DoctorRegistrationScreen({
    super.key,
    this.onSubmitted,
  });

  final DoctorRegistrationSubmitter? onSubmitted;

  @override
  State<DoctorRegistrationScreen> createState() =>
      _DoctorRegistrationScreenState();
}

class _DoctorRegistrationScreenState extends State<DoctorRegistrationScreen> {
  static const _specialties = [
    'Haematology',
    'General practice',
    'Paediatrics',
    'Internal medicine',
    'Nursing',
    'Pharmacy',
    'Other',
  ];

  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _licenseController = TextEditingController();
  final _qualificationsController = TextEditingController();
  final _facilityController = TextEditingController();
  final _cityController = TextEditingController();
  final _languagesController = TextEditingController();
  final _yearsController = TextEditingController();
  final _bioController = TextEditingController();

  String _specialty = _specialties.first;
  final Set<String> _availabilityDays = {'Mon', 'Tue', 'Wed', 'Thu', 'Fri'};
  bool _credentialsConfirmed = false;
  bool _isSubmitting = false;
  String? _submitError;

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _licenseController.dispose();
    _qualificationsController.dispose();
    _facilityController.dispose();
    _cityController.dispose();
    _languagesController.dispose();
    _yearsController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  String? _required(String? value, String englishLabel, String frenchLabel) {
    if (value == null || value.trim().isEmpty) {
      return context.l10n.tr(
        'Enter your $englishLabel.',
        'Saisis $frenchLabel.',
      );
    }
    return null;
  }

  String? _emailValidator(String? value) {
    final required = _required(value, 'email address', 'une adresse e-mail');
    if (required != null) return required;
    if (!RegExp(r'^\S+@\S+\.\S+$').hasMatch(value!.trim())) {
      return context.l10n.tr(
        'Enter a valid email address.',
        'Saisis une adresse e-mail valide.',
      );
    }
    return null;
  }

  String _weekdayLabel(String day, L10n l) => switch (day) {
        'Mon' => l.tr('Mon', 'Lun'),
        'Tue' => l.tr('Tue', 'Mar'),
        'Wed' => l.tr('Wed', 'Mer'),
        'Thu' => l.tr('Thu', 'Jeu'),
        'Fri' => l.tr('Fri', 'Ven'),
        'Sat' => l.tr('Sat', 'Sam'),
        'Sun' => l.tr('Sun', 'Dim'),
        _ => day,
      };

  String _specialtyLabel(String specialty, L10n l) => switch (specialty) {
        'Haematology' => l.tr('Haematology', 'Hématologie'),
        'General practice' => l.tr('General practice', 'Médecine générale'),
        'Paediatrics' => l.tr('Paediatrics', 'Pédiatrie'),
        'Internal medicine' => l.tr('Internal medicine', 'Médecine interne'),
        'Nursing' => l.tr('Nursing', 'Soins infirmiers'),
        'Pharmacy' => l.tr('Pharmacy', 'Pharmacie'),
        'Other' => l.tr('Other', 'Autre'),
        _ => specialty,
      };

  Future<void> _submit() async {
    final l = context.l10n;
    FocusScope.of(context).unfocus();
    final valid = _formKey.currentState?.validate() ?? false;
    if (!valid) return;

    if (_availabilityDays.isEmpty) {
      setState(() {
        _submitError = l.tr(
          'Choose at least one day that you are available.',
          'Choisis au moins un jour de disponibilité.',
        );
      });
      return;
    }
    if (!_credentialsConfirmed) {
      setState(() {
        _submitError = l.tr(
          'Please confirm that the professional information is accurate.',
          'Confirme que les informations professionnelles sont exactes.',
        );
      });
      return;
    }

    final years = int.tryParse(_yearsController.text.trim());
    if (years == null || years < 0 || years > 80) {
      setState(() {
        _submitError = l.tr(
          'Enter a valid number of years of experience.',
          'Saisis un nombre valide d’années d’expérience.',
        );
      });
      return;
    }

    final draft = DoctorRegistrationDraft(
      fullName: _fullNameController.text.trim(),
      email: _emailController.text.trim(),
      phone: _phoneController.text.trim(),
      specialty: _specialty,
      licenseNumber: _licenseController.text.trim(),
      qualifications: _qualificationsController.text.trim(),
      facilityName: _facilityController.text.trim(),
      city: _cityController.text.trim(),
      languages: _languagesController.text.trim(),
      yearsOfExperience: years,
      availabilityDays:
          _weekdays.where(_availabilityDays.contains).toList(growable: false),
      bio: _bioController.text.trim(),
    );

    setState(() {
      _isSubmitting = true;
      _submitError = null;
    });

    try {
      final submitter = widget.onSubmitted;
      if (submitter == null) {
        await Future<void>.delayed(const Duration(milliseconds: 850));
      } else {
        await submitter(draft);
      }
      if (!mounted) return;

      // Preserve the information the clinician just entered for the remainder
      // of this preview session. This state is in-memory only and never
      // creates a Firebase profile or uploads a credential.
      final qualifications = draft.qualifications
          .split(',')
          .map((value) => value.trim())
          .where((value) => value.isNotEmpty)
          .toList(growable: false);
      context.read<CareUiProvider>().updateDoctorProfile(
            DoctorProfile(
              id: 'preview-doctor-${DateTime.now().millisecondsSinceEpoch}',
              fullName: draft.fullName,
              specialty: draft.specialty,
              qualifications: qualifications.isEmpty
                  ? [draft.qualifications]
                  : qualifications,
              facilityName: draft.facilityName,
              city: draft.city,
              email: draft.email,
              phoneNumber: draft.phone,
              availabilitySummary: l.tr(
                '${draft.availabilityDays.join(', ')} · Hours to be confirmed',
                '${draft.availabilityDays.map((day) => _weekdayLabel(day, l)).join(', ')} · Horaires à confirmer',
              ),
              isAvailable: true,
              verificationStatus: DoctorVerificationStatus.pending,
              credentials: const [],
              bio: draft.bio,
              languages: draft.languages
                  .split(',')
                  .map((value) => value.trim())
                  .where((value) => value.isNotEmpty)
                  .toList(growable: false),
              yearsOfExperience: draft.yearsOfExperience,
            ),
          );

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l.tr(
            'Professional profile created. Credentials are ready for review.',
            'Profil professionnel créé. Les justificatifs peuvent être soumis à vérification.',
          )),
        ),
      );
      // Completing onboarding starts a new clinician session. Clearing the
      // registration stack makes the workspace the root screen, so Android
      // Back cannot return to role selection and make the user repeat setup.
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => DoctorDashboardScreen(
            doctorName: draft.fullName,
            specialty: draft.specialty,
            facilityName: draft.facilityName,
            verificationStatus: DoctorVerificationStatus.pending,
          ),
        ),
        (route) => false,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _submitError = l.tr(
          'We could not create your professional profile. Check your connection and try again.',
          'Impossible de créer ton profil professionnel. Vérifie ta connexion et réessaie.',
        );
      });
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final l = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title:
            Text(l.tr('Create clinician profile', 'Créer un profil médecin')),
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Form(
              key: _formKey,
              child: ListView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 30),
                children: [
                  SectionCard(
                    gradient: LinearGradient(
                      colors: [
                        cs.primary,
                        Color.lerp(cs.primary, Colors.black, 0.2)!,
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.medical_information_outlined,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 13),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l.tr(
                                  'Build a trusted care profile',
                                  'Créer un profil de soins fiable',
                                ),
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                l.tr(
                                  'Your details stay in this profile while professional credentials are reviewed.',
                                  'Tes informations restent dans ce profil pendant la vérification des justificatifs professionnels.',
                                ),
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.88),
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  DoctorSectionHeader(
                    title: l.tr('About you', 'À propos de toi'),
                    subtitle: l.tr(
                      'Use the professional details you want patients to see.',
                      'Choisis les informations professionnelles que les patients pourront voir.',
                    ),
                  ),
                  const SizedBox(height: 12),
                  SectionCard(
                    child: Column(
                      children: [
                        TextFormField(
                          controller: _fullNameController,
                          textCapitalization: TextCapitalization.words,
                          decoration: InputDecoration(
                            labelText: l.tr('Full professional name',
                                'Nom professionnel complet'),
                            hintText:
                                l.tr('e.g. Dr. A. Sample', 'ex. Dr A. Exemple'),
                            prefixIcon:
                                const Icon(Icons.person_outline_rounded),
                          ),
                          validator: (value) =>
                              _required(value, 'full name', 'ton nom complet'),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          autocorrect: false,
                          decoration: InputDecoration(
                            labelText: l.tr(
                                'Professional email', 'E-mail professionnel'),
                            hintText: 'name@hospital.org',
                            prefixIcon: const Icon(Icons.email_outlined),
                          ),
                          validator: _emailValidator,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _phoneController,
                          keyboardType: TextInputType.phone,
                          decoration: InputDecoration(
                            labelText:
                                l.tr('Phone number', 'Numéro de téléphone'),
                            hintText: '+237 6XX XXX XXX',
                            prefixIcon: const Icon(Icons.phone_outlined),
                          ),
                          validator: (value) => _required(
                              value, 'phone number', 'ton numéro de téléphone'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  DoctorSectionHeader(
                    title: l.tr('Professional details',
                        'Informations professionnelles'),
                    subtitle: l.tr(
                      'These details help people find appropriate care.',
                      'Ces informations aident les personnes à trouver des soins adaptés.',
                    ),
                  ),
                  const SizedBox(height: 12),
                  SectionCard(
                    child: Column(
                      children: [
                        DropdownButtonFormField<String>(
                          initialValue: _specialty,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: l.tr(
                                'Primary specialty', 'Spécialité principale'),
                            prefixIcon:
                                const Icon(Icons.medical_services_outlined),
                          ),
                          items: _specialties
                              .map(
                                (specialty) => DropdownMenuItem(
                                  value: specialty,
                                  child: Text(_specialtyLabel(specialty, l)),
                                ),
                              )
                              .toList(growable: false),
                          onChanged: _isSubmitting
                              ? null
                              : (value) {
                                  if (value != null) {
                                    setState(() => _specialty = value);
                                  }
                                },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _qualificationsController,
                          textCapitalization: TextCapitalization.words,
                          decoration: InputDecoration(
                            labelText: l.tr('Qualifications', 'Qualifications'),
                            hintText: 'e.g. MBBS, MSc Haematology',
                            prefixIcon:
                                const Icon(Icons.workspace_premium_outlined),
                          ),
                          validator: (value) => _required(
                              value, 'qualifications', 'tes qualifications'),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _licenseController,
                          textCapitalization: TextCapitalization.characters,
                          decoration: InputDecoration(
                            labelText: l.tr('Professional registration number',
                                'Numéro d’inscription professionnelle'),
                            hintText: l.tr(
                                'Enter the number shown on your licence',
                                'Saisis le numéro indiqué sur ton autorisation'),
                            prefixIcon: const Icon(Icons.badge_outlined),
                          ),
                          validator: (value) => _required(
                              value,
                              'registration number',
                              'ton numéro d’inscription'),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _facilityController,
                          textCapitalization: TextCapitalization.words,
                          decoration: InputDecoration(
                            labelText: l.tr('Primary facility or practice',
                                'Établissement ou cabinet principal'),
                            hintText: l.tr('e.g. Regional Hospital Buea',
                                'ex. Hôpital régional de Buea'),
                            prefixIcon:
                                const Icon(Icons.local_hospital_outlined),
                          ),
                          validator: (value) => _required(
                              value,
                              'facility or practice',
                              'ton établissement ou cabinet'),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _cityController,
                          textCapitalization: TextCapitalization.words,
                          decoration: InputDecoration(
                            labelText: l.tr('City or service area',
                                'Ville ou zone de soins'),
                            hintText: l.tr('e.g. Douala', 'ex. Douala'),
                            prefixIcon: const Icon(Icons.location_on_outlined),
                          ),
                          validator: (value) =>
                              _required(value, 'city', 'ta ville'),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _languagesController,
                          textCapitalization: TextCapitalization.words,
                          decoration: InputDecoration(
                            labelText:
                                l.tr('Languages spoken', 'Langues parlées'),
                            hintText: l.tr('e.g. English, French',
                                'ex. français, anglais'),
                            helperText: l.tr(
                                'Separate each language with a comma.',
                                'Sépare chaque langue par une virgule.'),
                            prefixIcon: const Icon(Icons.translate_outlined),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _yearsController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: l.tr('Years of clinical experience',
                                'Années d’expérience clinique'),
                            hintText: '0',
                            prefixIcon: const Icon(Icons.timeline_outlined),
                          ),
                          validator: (value) {
                            final required = _required(
                                value,
                                'years of experience',
                                'tes années d’expérience');
                            if (required != null) return required;
                            final years = int.tryParse(value!.trim());
                            if (years == null || years < 0 || years > 80) {
                              return l.tr('Enter a number from 0 to 80.',
                                  'Saisis un nombre entre 0 et 80.');
                            }
                            return null;
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  DoctorSectionHeader(
                    title: l.tr('Availability', 'Disponibilité'),
                    subtitle: l.tr(
                      'You can refine hours and appointment rules later.',
                      'Tu pourras préciser les horaires et les modalités de rendez-vous plus tard.',
                    ),
                  ),
                  const SizedBox(height: 12),
                  SectionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l.tr('Usual working days',
                              'Jours habituels de consultation'),
                          style:
                              Theme.of(context).textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l.tr(
                            'Select each day you usually accept consultations.',
                            'Sélectionne les jours où tu reçois habituellement en consultation.',
                          ),
                          style: TextStyle(color: cs.onSurfaceVariant),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _weekdays
                              .map(
                                (day) => FilterChip(
                                  label: Text(_weekdayLabel(day, l)),
                                  selected: _availabilityDays.contains(day),
                                  onSelected: _isSubmitting
                                      ? null
                                      : (selected) {
                                          setState(() {
                                            if (selected) {
                                              _availabilityDays.add(day);
                                            } else {
                                              _availabilityDays.remove(day);
                                            }
                                            _submitError = null;
                                          });
                                        },
                                ),
                              )
                              .toList(growable: false),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  DoctorSectionHeader(
                    title: l.tr('Short introduction', 'Courte présentation'),
                    subtitle: l.tr(
                      'Optional, patient-friendly information about your care approach.',
                      'Présente brièvement ton approche des soins, dans un langage accessible aux patients.',
                    ),
                  ),
                  const SizedBox(height: 12),
                  SectionCard(
                    child: TextFormField(
                      controller: _bioController,
                      minLines: 4,
                      maxLines: 6,
                      maxLength: 400,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        labelText: l.tr(
                            'Professional bio', 'Présentation professionnelle'),
                        hintText: l.tr(
                          'Share your areas of focus and approach to care.',
                          'Présente tes domaines d’intérêt et ton approche des soins.',
                        ),
                        alignLabelWithHint: true,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SectionCard(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    child: Material(
                      color: Colors.transparent,
                      child: CheckboxListTile(
                        value: _credentialsConfirmed,
                        controlAffinity: ListTileControlAffinity.leading,
                        title: Text(l.tr(
                          'I confirm these professional details are accurate.',
                          'Je confirme l’exactitude de ces informations professionnelles.',
                        )),
                        subtitle: Text(
                          l.tr(
                            'You will be asked to submit supporting credentials next.',
                            'Tu pourras ensuite soumettre les justificatifs nécessaires.',
                          ),
                          style: TextStyle(color: cs.onSurfaceVariant),
                        ),
                        onChanged: _isSubmitting
                            ? null
                            : (value) {
                                setState(() {
                                  _credentialsConfirmed = value ?? false;
                                  _submitError = null;
                                });
                              },
                      ),
                    ),
                  ),
                  if (_submitError != null) ...[
                    const SizedBox(height: 14),
                    _RegistrationError(message: _submitError!),
                  ],
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: _isSubmitting ? null : _submit,
                    icon: _isSubmitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.arrow_forward_rounded),
                    label: Text(
                      _isSubmitting
                          ? l.tr('Creating profile…', 'Création du profil…')
                          : l.tr('Create professional profile',
                              'Créer le profil professionnel'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: _isSubmitting
                        ? null
                        : () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) =>
                                    const DoctorVerificationStatusScreen(
                                  status: DoctorVerificationStatus.pending,
                                ),
                              ),
                            ),
                    child: Text(l.tr(
                      'Already submitted? View verification status',
                      'Déjà soumis ? Voir le statut de vérification',
                    )),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RegistrationError extends StatelessWidget {
  const _RegistrationError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: cs.errorContainer,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.error_outline_rounded, color: cs.onErrorContainer),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: TextStyle(color: cs.onErrorContainer, height: 1.35),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
