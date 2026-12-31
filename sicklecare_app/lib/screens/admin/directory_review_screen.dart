import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/strings.dart';
import '../../models/doctor_profile.dart';
import '../../models/healthcare_facility.dart';
import '../../providers/care_ui_provider.dart';
import '../../widgets/section_card.dart';
import '../../widgets/status_banner.dart';

/// Session-only admin review preview for synthetic directory entries.
class DirectoryReviewScreen extends StatelessWidget {
  const DirectoryReviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final care = context.watch<CareUiProvider>();
    final pendingDoctors = care.doctorDirectory
        .where((doctor) =>
            doctor.verificationStatus == DoctorVerificationStatus.pending)
        .length;
    final pendingFacilities = care.facilities
        .where((facility) =>
            facility.listingVerificationStatus ==
            FacilityListingVerificationStatus.unverified)
        .length;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l.tr('Directory review', 'Revue de l’annuaire')),
          bottom: TabBar(
            tabs: [
              Tab(
                icon: const Icon(Icons.medical_services_outlined),
                text: l.tr('Clinicians ($pendingDoctors)',
                    'Médecins ($pendingDoctors)'),
              ),
              Tab(
                icon: const Icon(Icons.local_hospital_outlined),
                text: l.tr('Facilities ($pendingFacilities)',
                    'Établissements ($pendingFacilities)'),
              ),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _ClinicianReviewList(doctors: care.doctorDirectory),
            _FacilityReviewList(facilities: care.facilities),
          ],
        ),
      ),
    );
  }
}

class _ClinicianReviewList extends StatefulWidget {
  const _ClinicianReviewList({required this.doctors});

  final List<DoctorProfile> doctors;

  @override
  State<_ClinicianReviewList> createState() => _ClinicianReviewListState();
}

class _ClinicianReviewListState extends State<_ClinicianReviewList> {
  final _search = TextEditingController();
  String _status = 'all';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final query = _search.text.trim().toLowerCase();
    final doctors = widget.doctors.where((doctor) {
      final statusMatches =
          _status == 'all' || doctor.verificationStatus.name == _status;
      final searchMatches = query.isEmpty ||
          '${doctor.fullName} ${doctor.specialty} ${doctor.facilityName} ${doctor.city}'
              .toLowerCase()
              .contains(query);
      return statusMatches && searchMatches;
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        _PreviewNotice(
          title: l.tr('Fictional review workspace', 'Espace de revue fictif'),
          body: l.tr(
            'These sample profiles and credentials are invented. Decisions stay in this app session and do not verify a real clinician or update any server record.',
            'Ces profils et justificatifs sont inventés. Les décisions restent dans la session et ne vérifient aucun vrai médecin ni ne modifient le serveur.',
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _search,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search),
            labelText: l.tr(
                'Search sample profiles', 'Rechercher des profils fictifs'),
            suffixIcon: _search.text.isEmpty
                ? null
                : IconButton(
                    tooltip: l.tr('Clear search', 'Effacer la recherche'),
                    onPressed: () {
                      _search.clear();
                      setState(() {});
                    },
                    icon: const Icon(Icons.close),
                  ),
          ),
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SegmentedButton<String>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(value: 'all', label: Text(l.tr('All', 'Tous'))),
              ButtonSegment(
                value: DoctorVerificationStatus.pending.name,
                label: Text(l.tr('Pending', 'En attente')),
              ),
              ButtonSegment(
                value: DoctorVerificationStatus.approved.name,
                label: Text(l.tr('Approved', 'Approuvés')),
              ),
              ButtonSegment(
                value: DoctorVerificationStatus.rejected.name,
                label: Text(l.tr('Needs changes', 'À corriger')),
              ),
            ],
            selected: {_status},
            onSelectionChanged: (values) =>
                setState(() => _status = values.first),
          ),
        ),
        const SizedBox(height: 14),
        if (doctors.isEmpty)
          _EmptyReviewState(
            icon: Icons.person_search_outlined,
            message: l.tr('No sample profiles match this view.',
                'Aucun profil fictif ne correspond à cette vue.'),
          )
        else
          ...doctors.map((doctor) => _DoctorReviewCard(doctor: doctor)),
      ],
    );
  }
}

class _DoctorReviewCard extends StatelessWidget {
  const _DoctorReviewCard({required this.doctor});

  final DoctorProfile doctor;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final care = context.read<CareUiProvider>();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SectionCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(child: Text(_initials(doctor.fullName))),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(doctor.fullName,
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 3),
                      Text('${doctor.specialty} · ${doctor.city}'),
                      Text(doctor.facilityName,
                          style: TextStyle(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant)),
                    ],
                  ),
                ),
                _DoctorStatusPill(status: doctor.verificationStatus),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              l.tr('Qualifications (sample)', 'Qualifications (exemple)'),
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 4),
            Text(doctor.qualifications.join(' · ')),
            if (doctor.yearsOfExperience != null ||
                doctor.languages.isNotEmpty) ...[
              const SizedBox(height: 5),
              Text([
                if (doctor.yearsOfExperience != null)
                  l.tr('${doctor.yearsOfExperience} years (sample)',
                      '${doctor.yearsOfExperience} ans (exemple)'),
                if (doctor.languages.isNotEmpty) doctor.languages.join(' · '),
              ].join(' · ')),
            ],
            const SizedBox(height: 12),
            Text(l.tr('Submitted credentials', 'Justificatifs soumis'),
                style: Theme.of(context).textTheme.titleSmall),
            if (doctor.credentials.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(l.tr('No sample credentials submitted.',
                    'Aucun justificatif fictif soumis.')),
              )
            else
              ...doctor.credentials.map(
                (credential) => _CredentialReviewTile(
                  credential: credential,
                  onApprove: () => care.updateDirectoryCredentialStatus(
                    doctor.id,
                    credential.id,
                    DoctorVerificationStatus.approved,
                  ),
                  onRequestChanges: () => care.updateDirectoryCredentialStatus(
                    doctor.id,
                    credential.id,
                    DoctorVerificationStatus.rejected,
                    rejectionReason: l.tr(
                        'Sample review: please provide a clearer copy.',
                        'Revue fictive : merci de fournir une copie plus lisible.'),
                  ),
                ),
              ),
            const SizedBox(height: 10),
            Text(
              l.tr('Profile status · session preview',
                  'Statut du profil · aperçu de session'),
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: doctor.verificationStatus ==
                          DoctorVerificationStatus.pending
                      ? null
                      : () => care.updateDirectoryDoctorVerificationStatus(
                          doctor.id, DoctorVerificationStatus.pending),
                  icon: const Icon(Icons.hourglass_top_rounded),
                  label: Text(l.tr('Keep pending', 'Laisser en attente')),
                ),
                OutlinedButton.icon(
                  onPressed: doctor.verificationStatus ==
                          DoctorVerificationStatus.rejected
                      ? null
                      : () => care.updateDirectoryDoctorVerificationStatus(
                          doctor.id, DoctorVerificationStatus.rejected),
                  icon: const Icon(Icons.edit_note_rounded),
                  label:
                      Text(l.tr('Request changes', 'Demander des corrections')),
                ),
                FilledButton.icon(
                  onPressed: doctor.verificationStatus ==
                          DoctorVerificationStatus.approved
                      ? null
                      : () => care.updateDirectoryDoctorVerificationStatus(
                          doctor.id, DoctorVerificationStatus.approved),
                  icon: const Icon(Icons.verified_outlined),
                  label: Text(l.tr('Approve sample', 'Approuver l’exemple')),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CredentialReviewTile extends StatelessWidget {
  const _CredentialReviewTile({
    required this.credential,
    required this.onApprove,
    required this.onRequestChanges,
  });

  final DoctorCredential credential;
  final VoidCallback onApprove;
  final VoidCallback onRequestChanges;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final statusLabel = switch (credential.status) {
      DoctorVerificationStatus.pending => l.tr('Pending', 'En attente'),
      DoctorVerificationStatus.approved =>
        l.tr('Approved · sample', 'Approuvé · exemple'),
      DoctorVerificationStatus.rejected =>
        l.tr('Changes requested', 'Corrections demandées'),
    };
    return Card(
      margin: const EdgeInsets.only(top: 7),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(11, 8, 11, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(credential.title,
                style: Theme.of(context).textTheme.titleSmall),
            Text('${credential.issuedBy} · $statusLabel'),
            if (credential.rejectionReason != null)
              Text(credential.rejectionReason!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: [
                TextButton.icon(
                  onPressed:
                      credential.status == DoctorVerificationStatus.approved
                          ? null
                          : onApprove,
                  icon: const Icon(Icons.check_circle_outline),
                  label: Text(l.tr('Accept', 'Accepter')),
                ),
                TextButton.icon(
                  onPressed:
                      credential.status == DoctorVerificationStatus.rejected
                          ? null
                          : onRequestChanges,
                  icon: const Icon(Icons.feedback_outlined),
                  label: Text(l.tr('Needs changes', 'À corriger')),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FacilityReviewList extends StatefulWidget {
  const _FacilityReviewList({required this.facilities});

  final List<HealthcareFacility> facilities;

  @override
  State<_FacilityReviewList> createState() => _FacilityReviewListState();
}

class _FacilityReviewListState extends State<_FacilityReviewList> {
  final _search = TextEditingController();
  bool _unverifiedOnly = true;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final query = _search.text.trim().toLowerCase();
    final facilities = widget.facilities.where((facility) {
      if (_unverifiedOnly &&
          facility.listingVerificationStatus ==
              FacilityListingVerificationStatus.verified) {
        return false;
      }
      return query.isEmpty ||
          '${facility.name} ${facility.city} ${facility.address} ${facility.type.label}'
              .toLowerCase()
              .contains(query);
    }).toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        _PreviewNotice(
          title: l.tr(
              'Fictional facility listings', 'Fiches d’établissement fictives'),
          body: l.tr(
            'All details are sample content. Marking a listing verified here is a local UI demonstration, not confirmation that a real facility or service exists.',
            'Toutes les informations sont des exemples. Marquer une fiche comme vérifiée ici ne confirme pas l’existence réelle d’un établissement ou d’un service.',
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _search,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search),
            labelText: l.tr('Search sample facilities',
                'Rechercher des établissements fictifs'),
            suffixIcon: _search.text.isEmpty
                ? null
                : IconButton(
                    tooltip: l.tr('Clear search', 'Effacer la recherche'),
                    onPressed: () {
                      _search.clear();
                      setState(() {});
                    },
                    icon: const Icon(Icons.close),
                  ),
          ),
        ),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          value: _unverifiedOnly,
          onChanged: (value) => setState(() => _unverifiedOnly = value),
          title: Text(l.tr('Needs review only', 'À vérifier uniquement')),
          subtitle: Text(l.tr(
              'Hide sample listings marked verified in this session.',
              'Masquer les exemples marqués vérifiés pendant cette session.')),
        ),
        const SizedBox(height: 4),
        if (facilities.isEmpty)
          _EmptyReviewState(
            icon: Icons.domain_verification_outlined,
            message: l.tr('No sample facilities match this view.',
                'Aucun établissement fictif ne correspond à cette vue.'),
          )
        else
          ...facilities
              .map((facility) => _FacilityReviewCard(facility: facility)),
      ],
    );
  }
}

class _FacilityReviewCard extends StatelessWidget {
  const _FacilityReviewCard({required this.facility});

  final HealthcareFacility facility;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final care = context.read<CareUiProvider>();
    final verified = facility.listingVerificationStatus ==
        FacilityListingVerificationStatus.verified;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SectionCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  child: Icon(facility.type == FacilityType.hospital
                      ? Icons.local_hospital_outlined
                      : Icons.medical_services_outlined),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(facility.name,
                          style: Theme.of(context).textTheme.titleMedium),
                      Text('${facility.type.label} · ${facility.city}'),
                    ],
                  ),
                ),
                _FacilityStatusPill(verified: verified),
              ],
            ),
            const SizedBox(height: 12),
            Text(facility.address),
            const SizedBox(height: 3),
            Text(
                '${l.tr('Sample phone', 'Téléphone fictif')}: ${facility.phoneNumber}'),
            const SizedBox(height: 10),
            Text(l.tr('Listed services (sample)', 'Services listés (exemple)'),
                style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 5),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: facility.services
                  .map((service) => Chip(
                        visualDensity: VisualDensity.compact,
                        label: Text(service.name),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: verified
                  ? OutlinedButton.icon(
                      onPressed: () =>
                          care.updateFacilityListingVerificationStatus(
                        facility.id,
                        FacilityListingVerificationStatus.unverified,
                      ),
                      icon: const Icon(Icons.undo_rounded),
                      label: Text(l.tr('Return to review queue',
                          'Remettre en attente de revue')),
                    )
                  : FilledButton.icon(
                      onPressed: () =>
                          care.updateFacilityListingVerificationStatus(
                        facility.id,
                        FacilityListingVerificationStatus.verified,
                      ),
                      icon: const Icon(Icons.verified_outlined),
                      label: Text(l.tr(
                          'Mark sample verified', 'Marquer l’exemple vérifié')),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PreviewNotice extends StatelessWidget {
  const _PreviewNotice({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) => StatusBanner(
        tone: StatusBannerTone.warning,
        title: title,
        message: body,
      );
}

class _DoctorStatusPill extends StatelessWidget {
  const _DoctorStatusPill({required this.status});

  final DoctorVerificationStatus status;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final (label, color) = switch (status) {
      DoctorVerificationStatus.pending => (
          l.tr('Pending', 'En attente'),
          Colors.orange.shade800
        ),
      DoctorVerificationStatus.approved => (
          l.tr('Approved · sample', 'Approuvé · exemple'),
          Colors.green.shade800
        ),
      DoctorVerificationStatus.rejected => (
          l.tr('Needs changes', 'À corriger'),
          Theme.of(context).colorScheme.error
        ),
    };
    return _StatusPill(label: label, color: color);
  }
}

class _FacilityStatusPill extends StatelessWidget {
  const _FacilityStatusPill({required this.verified});

  final bool verified;

  @override
  Widget build(BuildContext context) => _StatusPill(
        label: verified
            ? context.l10n.tr('Verified · sample', 'Vérifié · exemple')
            : context.l10n.tr('Needs review', 'À vérifier'),
        color: verified ? Colors.green.shade800 : Colors.orange.shade800,
      );
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(maxWidth: 135),
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: .1),
          borderRadius: BorderRadius.circular(99),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
        ),
      );
}

class _EmptyReviewState extends StatelessWidget {
  const _EmptyReviewState({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) => SectionCard(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            children: [
              Icon(icon,
                  size: 34, color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 9),
              Text(message, textAlign: TextAlign.center),
            ],
          ),
        ),
      );
}

String _initials(String name) {
  final parts = name
      .replaceFirst(RegExp(r'^Dr\.\s*'), '')
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.isEmpty) return '?';
  return parts.take(2).map((part) => part[0].toUpperCase()).join();
}
