import 'package:flutter/material.dart';

import '../../l10n/strings.dart';
import '../../widgets/section_card.dart';
import '../../widgets/status_banner.dart';

/// Consent and caregiver invitation UI preview. It never sends or stores data.
class CarePartnerAccessScreen extends StatefulWidget {
  const CarePartnerAccessScreen({super.key});

  @override
  State<CarePartnerAccessScreen> createState() =>
      _CarePartnerAccessScreenState();
}

class _CarePartnerAccessScreenState extends State<CarePartnerAccessScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  String _relationship = 'Family member';
  int _durationDays = 30;
  final Set<_CareDataCategory> _selectedCategories = {
    _CareDataCategory.emergency,
  };
  bool _previewPrepared = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _preparePreview() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCategories.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.l10n.tr(
            'Choose at least one item to include in this preview.',
            'Choisis au moins un élément pour cet aperçu.',
          )),
        ),
      );
      return;
    }

    final l = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.privacy_tip_outlined),
        title: Text(l.tr(
            'Review consent preview', 'Vérifier l’aperçu du consentement')),
        content: Text(l.tr(
          'This screen will only show a local preview. It will not send an invitation, grant access, or share health data.',
          'Cet écran affichera seulement un aperçu local. Il n’enverra aucune invitation, n’accordera aucun accès et ne partagera aucune donnée de santé.',
        )),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l.tr('Prepare preview', 'Préparer l’aperçu')),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    setState(() => _previewPrepared = true);
    _email.clear();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l.tr(
          'Preview prepared on this device. Nothing was sent.',
          'Aperçu préparé sur cet appareil. Rien n’a été envoyé.',
        )),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.tr('Care partner access', 'Accès d’un proche aidant')),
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
                  title: l.tr('Consent interface preview',
                      'Aperçu de l’interface de consentement'),
                  message: l.tr(
                    'Care partner access is not connected. This form does not create an account, send an invitation, or expose your health information.',
                    'L’accès d’un proche aidant n’est pas connecté. Ce formulaire ne crée aucun compte, n’envoie aucune invitation et ne révèle pas tes informations de santé.',
                  ),
                ),
                const SizedBox(height: 16),
                SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.volunteer_activism_outlined,
                              color: cs.primary),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Text(
                              l.tr('Choose what a trusted person could see',
                                  'Choisis ce qu’un proche pourrait consulter'),
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        l.tr(
                          'Access should be specific, time-limited and easy to revoke. Start with the smallest amount of information that helps.',
                          'L’accès devrait être précis, limité dans le temps et facile à révoquer. Commence par le minimum d’informations utiles.',
                        ),
                        style: TextStyle(color: cs.onSurfaceVariant),
                      ),
                      const SizedBox(height: 16),
                      Form(
                        key: _formKey,
                        child: Column(
                          children: [
                            DropdownButtonFormField<String>(
                              initialValue: _relationship,
                              decoration: InputDecoration(
                                labelText:
                                    l.tr('Relationship', 'Lien avec toi'),
                                prefixIcon: const Icon(Icons.people_outline),
                              ),
                              items: [
                                DropdownMenuItem(
                                  value: 'Family member',
                                  child: Text(l.tr(
                                      'Family member', 'Membre de la famille')),
                                ),
                                DropdownMenuItem(
                                  value: 'Care supporter',
                                  child: Text(l.tr(
                                      'Care supporter', 'Personne aidante')),
                                ),
                                DropdownMenuItem(
                                  value: 'Other trusted person',
                                  child: Text(l.tr('Other trusted person',
                                      'Autre personne de confiance')),
                                ),
                              ],
                              onChanged: (value) {
                                if (value != null) {
                                  setState(() => _relationship = value);
                                }
                              },
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _email,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.done,
                              decoration: InputDecoration(
                                labelText: l.tr('Invitee email (preview only)',
                                    'E-mail du proche (aperçu uniquement)'),
                                hintText: 'name@example.com',
                                prefixIcon: const Icon(Icons.mail_outline),
                                helperText: l.tr(
                                  'Used only to demonstrate form validation; it is cleared after preview.',
                                  'Utilisé uniquement pour montrer la validation ; le champ est effacé après l’aperçu.',
                                ),
                              ),
                              validator: (value) {
                                final email = value?.trim() ?? '';
                                if (email.isEmpty) {
                                  return l.tr('Enter an email for the preview.',
                                      'Saisis un e-mail pour l’aperçu.');
                                }
                                if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                                    .hasMatch(email)) {
                                  return l.validEmail;
                                }
                                return null;
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                          l.tr('Information to include',
                              'Informations à inclure'),
                          style: Theme.of(context).textTheme.titleSmall),
                      const SizedBox(height: 4),
                      ..._CareDataCategory.values.map((category) {
                        final selected = _selectedCategories.contains(category);
                        return CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          value: selected,
                          onChanged: (value) => setState(() {
                            if (value ?? false) {
                              _selectedCategories.add(category);
                            } else {
                              _selectedCategories.remove(category);
                            }
                          }),
                          title: Text(_categoryLabel(l, category)),
                          subtitle: Text(_categoryDescription(l, category)),
                          controlAffinity: ListTileControlAffinity.leading,
                        );
                      }),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<int>(
                        initialValue: _durationDays,
                        decoration: InputDecoration(
                          labelText: l.tr('Access duration (preview)',
                              'Durée d’accès (aperçu)'),
                          prefixIcon:
                              const Icon(Icons.hourglass_bottom_rounded),
                        ),
                        items: [7, 30, 90].map((days) {
                          return DropdownMenuItem(
                            value: days,
                            child: Text(l.tr('$days days', '$days jours')),
                          );
                        }).toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _durationDays = value);
                          }
                        },
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: _preparePreview,
                          icon: const Icon(Icons.visibility_outlined),
                          label: Text(l.tr('Review consent preview',
                              'Prévisualiser le consentement')),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                if (_previewPrepared)
                  SectionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.preview_outlined, color: cs.primary),
                            const SizedBox(width: 9),
                            Expanded(
                              child: Text(
                                l.tr('Consent request preview',
                                    'Aperçu de la demande de consentement'),
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(l.tr(
                          'Relationship: $_relationship',
                          'Lien : ${_relationship == 'Family member' ? 'Membre de la famille' : _relationship == 'Care supporter' ? 'Personne aidante' : 'Autre personne de confiance'}',
                        )),
                        Text(l.tr('Duration: $_durationDays days',
                            'Durée : $_durationDays jours')),
                        const SizedBox(height: 7),
                        Text(
                            l.tr('Selected categories',
                                'Catégories sélectionnées'),
                            style: Theme.of(context).textTheme.labelLarge),
                        const SizedBox(height: 5),
                        Wrap(
                          spacing: 7,
                          runSpacing: 6,
                          children: _selectedCategories
                              .map((category) => Chip(
                                    avatar: const Icon(Icons.lock_outline,
                                        size: 16),
                                    label: Text(_categoryLabel(l, category)),
                                  ))
                              .toList(),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          l.tr(
                              'Preview only · no invitation sent · no health data shared',
                              'Aperçu uniquement · aucune invitation envoyée · aucune donnée de santé partagée'),
                          style:
                              Theme.of(context).textTheme.labelMedium?.copyWith(
                                    color: cs.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: () =>
                                setState(() => _previewPrepared = false),
                            icon: const Icon(Icons.delete_outline),
                            label:
                                Text(l.tr('Clear preview', 'Effacer l’aperçu')),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 12),
                Text(
                  l.tr(
                    'A connected caregiver feature needs identity checks, an agreed consent and revocation policy, and server-side access controls before it can share health information.',
                    'Une fonction connectée pour les proches nécessite une vérification d’identité, une politique de consentement et de révocation, ainsi que des contrôles d’accès serveur avant tout partage d’informations de santé.',
                  ),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: cs.onSurfaceVariant,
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

enum _CareDataCategory { emergency, appointments, medications, healthTimeline }

String _categoryLabel(L10n l, _CareDataCategory category) => switch (category) {
      _CareDataCategory.emergency => l.tr('Emergency card', 'Fiche d’urgence'),
      _CareDataCategory.appointments => l.tr('Appointments', 'Rendez-vous'),
      _CareDataCategory.medications =>
        l.tr('Medication reminders', 'Rappels de médicaments'),
      _CareDataCategory.healthTimeline =>
        l.tr('Health timeline', 'Chronologie de santé'),
    };

String _categoryDescription(L10n l, _CareDataCategory category) =>
    switch (category) {
      _CareDataCategory.emergency => l.tr(
          'Emergency contact and essential instructions.',
          'Contact d’urgence et consignes essentielles.'),
      _CareDataCategory.appointments =>
        l.tr('Upcoming visit planning.', 'Préparation des prochaines visites.'),
      _CareDataCategory.medications => l.tr(
          'Reminder schedule only; no dose changes.',
          'Horaires de rappel uniquement ; aucun changement de dose.'),
      _CareDataCategory.healthTimeline => l.tr(
          'Selected events from your personal timeline.',
          'Événements choisis dans ton historique personnel.'),
    };
