import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../constants/app_strings.dart';
import '../../l10n/strings.dart';
import '../../models/warrior_health_profile.dart';
import '../../providers/care_ui_provider.dart';
import '../../widgets/section_card.dart';
import '../../widgets/status_banner.dart';
import '../facilities/facilities_screen.dart';

/// A concise emergency information card. The medical values shown are mock
/// data and it deliberately routes urgent needs to local emergency services.
class EmergencyInformationScreen extends StatefulWidget {
  const EmergencyInformationScreen({super.key});

  @override
  State<EmergencyInformationScreen> createState() =>
      _EmergencyInformationScreenState();
}

class _EmergencyInformationScreenState
    extends State<EmergencyInformationScreen> {
  Future<void> _call(String number, String unavailableMessage) async {
    final uri = Uri(scheme: 'tel', path: number.replaceAll(' ', ''));
    try {
      final didLaunch = await launchUrl(uri);
      if (!didLaunch && mounted) _showUnavailable(unavailableMessage);
    } catch (_) {
      if (mounted) _showUnavailable(unavailableMessage);
    }
  }

  void _showUnavailable(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _openEmergencyFacilities() {
    final l = context.l10n;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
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
              initialEmergencyOnly: true,
              locationLabel: l.tr(
                'Emergency care · preview area',
                'Soins d’urgence · zone de démonstration',
              ),
              onRetry: care.retry,
              onRefresh: () => care.load(force: true),
              onFacilitySelected: care.selectFacility,
            );
          },
        ),
      ),
    );
  }

  Future<void> _editContact(EmergencyContact contact) async {
    final name = TextEditingController(text: contact.name);
    final relation = TextEditingController(text: contact.relationship);
    final phone = TextEditingController(text: contact.phoneNumber);
    final alternate =
        TextEditingController(text: contact.alternatePhoneNumber ?? '');
    final formKey = GlobalKey<FormState>();
    final updated = await showModalBottomSheet<EmergencyContact>(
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
                    l.tr('Edit emergency contact',
                        'Modifier le contact d’urgence'),
                    style: Theme.of(sheetContext).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l.tr(
                      'This changes only the local UI preview.',
                      'Cette modification ne concerne que l’aperçu local de l’interface.',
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
                      labelText: l.tr('Contact name', 'Nom du contact'),
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? l.tr('Enter a contact name.',
                            'Saisis un nom de contact.')
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: relation,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(
                      labelText: l.tr('Relationship', 'Lien avec vous'),
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? l.tr(
                            'Enter the relationship.',
                            'Saisis le lien avec ce contact.',
                          )
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: phone,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: l.tr('Primary phone', 'Téléphone principal'),
                    ),
                    validator: (value) =>
                        value == null || value.trim().length < 7
                            ? l.tr(
                                'Enter a valid phone number.',
                                'Saisis un numéro de téléphone valide.',
                              )
                            : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: alternate,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: l.tr(
                        'Alternative phone (optional)',
                        'Autre téléphone (facultatif)',
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  FilledButton(
                    onPressed: () {
                      if (!(formKey.currentState?.validate() ?? false)) return;
                      Navigator.pop(
                        sheetContext,
                        contact.copyWith(
                          name: name.text.trim(),
                          relationship: relation.text.trim(),
                          phoneNumber: phone.text.trim(),
                          alternatePhoneNumber: alternate.text.trim().isEmpty
                              ? null
                              : alternate.text.trim(),
                          clearAlternatePhoneNumber:
                              alternate.text.trim().isEmpty,
                        ),
                      );
                    },
                    child: Text(
                      l.tr(
                        'Save preview contact',
                        'Enregistrer le contact d’aperçu',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
    name.dispose();
    relation.dispose();
    phone.dispose();
    alternate.dispose();
    if (updated != null && mounted) {
      context.read<CareUiProvider>().updateEmergencyContact(updated);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.l10n.tr(
              'Emergency contact updated in this preview.',
              'Le contact d’urgence a été mis à jour dans cet aperçu.',
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final care = context.watch<CareUiProvider>();
    if (!care.hasLoaded && care.errorMessage != null) {
      final cs = Theme.of(context).colorScheme;
      return Scaffold(
        appBar: AppBar(
          title: Text(l.tr('Emergency information', 'Informations d’urgence')),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                StatusBanner(
                  tone: StatusBannerTone.error,
                  title: l.tr(
                    'Emergency preview unavailable',
                    'Aperçu d’urgence indisponible',
                  ),
                  message: care.errorMessage!,
                  action: TextButton.icon(
                    onPressed: care.retry,
                    icon: const Icon(Icons.refresh),
                    label: Text(l.tr('Try again', 'Réessayer')),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: cs.error,
                    foregroundColor: cs.onError,
                  ),
                  onPressed: () => _call(
                    AppStrings.emergencyHotline,
                    l.tr(
                      'Emergency calling is unavailable on this device.',
                      'Les appels d’urgence ne sont pas disponibles sur cet appareil.',
                    ),
                  ),
                  icon: const Icon(Icons.call_outlined),
                  label: Text(
                    l.tr(
                      'Call emergency services (112)',
                      'Appeler les urgences (112)',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final profile = care.warriorProfile;
    if (profile == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final contact = profile.emergencyContact;
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.tr('Emergency information', 'Informations d’urgence')),
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: ListView(
              key: const Key('emergency-information-list'),
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 30),
              children: [
                StatusBanner(
                  tone: StatusBannerTone.error,
                  title: l.tr(
                    'Seek urgent help for serious symptoms',
                    'Demande une aide urgente en cas de symptômes graves',
                  ),
                  message: l.tr(
                    'Severe pain, chest pain, breathing trouble, fever, weakness on one side, or confusion need urgent medical assessment.',
                    'Une douleur intense, une douleur thoracique, une difficulté à respirer, de la fièvre, une faiblesse d’un côté ou une confusion nécessitent une évaluation médicale urgente.',
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: cs.errorContainer,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: cs.error.withValues(alpha: 0.2)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.emergency_rounded, color: cs.error, size: 36),
                      const SizedBox(height: 14),
                      Text(
                        l.tr('Emergency card', 'Carte d’urgence'),
                        style:
                            Theme.of(context).textTheme.headlineSmall?.copyWith(
                                  color: cs.onErrorContainer,
                                  fontWeight: FontWeight.w700,
                                ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        l.tr(
                          'Show this information to a clinician when you need urgent care. Confirm all medical information with your care team.',
                          'Montre ces informations à un clinicien lorsque tu as besoin de soins urgents. Confirme toutes les informations médicales avec ton équipe de soins.',
                        ),
                        style:
                            TextStyle(color: cs.onErrorContainer, height: 1.4),
                      ),
                      const SizedBox(height: 18),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: cs.error,
                          foregroundColor: cs.onError,
                        ),
                        onPressed: () => _call(
                          AppStrings.emergencyHotline,
                          l.tr(
                            'Emergency calling is unavailable on this device.',
                            'Les appels d’urgence ne sont pas disponibles sur cet appareil.',
                          ),
                        ),
                        icon: const Icon(Icons.call_outlined),
                        label: Text(
                          l.tr(
                            'Call emergency services (112)',
                            'Appeler les urgences (112)',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.local_hospital_outlined,
                            color: cs.primary,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              l.tr(
                                'Find emergency-capable care',
                                'Trouver des soins pouvant gérer une urgence',
                              ),
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        l.tr(
                          'Browse preview facilities marked for emergency care. Confirm availability directly with the facility; this directory does not replace calling emergency services.',
                          'Parcours les établissements de démonstration indiqués pour les urgences. Confirme la disponibilité directement auprès de l’établissement : cet annuaire ne remplace pas l’appel aux urgences.',
                        ),
                        style: TextStyle(
                          color: cs.onSurfaceVariant,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 14),
                      OutlinedButton.icon(
                        onPressed: _openEmergencyFacilities,
                        icon: const Icon(Icons.search_outlined),
                        label: Text(
                          l.tr(
                            'Find emergency-capable care',
                            'Trouver des soins pouvant gérer une urgence',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                _InfoGroup(
                  title: l.tr(
                    'Essential health details',
                    'Informations de santé essentielles',
                  ),
                  children: [
                    _InfoLine(
                      icon: Icons.bloodtype_outlined,
                      label: l.tr('Genotype', 'Génotype'),
                      value: profile.genotype,
                    ),
                    _InfoLine(
                      icon: Icons.water_drop_outlined,
                      label: l.tr('Blood group', 'Groupe sanguin'),
                      value: profile.bloodGroup,
                    ),
                    _InfoLine(
                      icon: Icons.local_hospital_outlined,
                      label:
                          l.tr('Primary facility', 'Établissement principal'),
                      value: profile.primaryFacilityName,
                    ),
                    _InfoLine(
                      icon: Icons.medical_services_outlined,
                      label: l.tr('Primary clinician', 'Clinicien principal'),
                      value: profile.primaryDoctorName ??
                          l.tr('Not added yet', 'Pas encore renseigné'),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _InfoGroup(
                  title: l.tr(
                    'Allergies & care notes',
                    'Allergies et notes de soins',
                  ),
                  children: [
                    _InfoLine(
                      icon: Icons.warning_amber_outlined,
                      label: l.tr('Allergies', 'Allergies'),
                      value: profile.allergies.join(', '),
                    ),
                    _InfoLine(
                      icon: Icons.note_alt_outlined,
                      label: l.tr('Care notes', 'Notes de soins'),
                      value: profile.careNotes,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              l.tr('Emergency contact', 'Contact d’urgence'),
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                          ),
                          IconButton(
                            tooltip: l.tr(
                              'Edit emergency contact',
                              'Modifier le contact d’urgence',
                            ),
                            onPressed: () => _editContact(contact),
                            icon: const Icon(Icons.edit_outlined),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        contact.name,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      Text(
                        contact.relationship,
                        style: TextStyle(color: cs.onSurfaceVariant),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: () => _call(
                          contact.phoneNumber,
                          l.tr(
                            'Calling this contact is unavailable on this device.',
                            'Il est impossible d’appeler ce contact depuis cet appareil.',
                          ),
                        ),
                        icon: const Icon(Icons.phone_outlined),
                        label: Text(contact.phoneNumber),
                      ),
                      if (contact.alternatePhoneNumber != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          l.tr(
                            'Alternative: ${contact.alternatePhoneNumber}',
                            'Autre numéro : ${contact.alternatePhoneNumber}',
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                StatusBanner(
                  tone: StatusBannerTone.warning,
                  title: l.tr(
                    'Preview information only',
                    'Informations de démonstration uniquement',
                  ),
                  message: l.tr(
                    'This screen uses fictional values. Do not rely on it as a medical emergency record until secure profile and emergency-contact storage are agreed.',
                    'Cet écran utilise des données fictives. Ne l’utilise pas comme dossier médical d’urgence tant que le stockage sécurisé du profil et des contacts d’urgence n’est pas validé.',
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

class _InfoGroup extends StatelessWidget {
  const _InfoGroup({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 8),
          ...children,
        ],
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: cs.primary),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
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
