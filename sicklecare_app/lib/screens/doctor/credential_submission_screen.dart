import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/strings.dart';
import '../../models/doctor_profile.dart';
import '../../providers/care_ui_provider.dart';
import '../../widgets/section_card.dart';
import '../../widgets/status_banner.dart';
import 'doctor_ui_components.dart';

/// UI-only credential capture. It never uploads a file or changes a backend
/// record; attached document state lives only for the current preview session.
class CredentialSubmissionScreen extends StatefulWidget {
  const CredentialSubmissionScreen({
    super.key,
    required this.verificationStatus,
  });

  final DoctorVerificationStatus verificationStatus;

  @override
  State<CredentialSubmissionScreen> createState() =>
      _CredentialSubmissionScreenState();
}

class _CredentialSubmissionScreenState
    extends State<CredentialSubmissionScreen> {
  static const _credentialTypes = [
    'Medical practice licence',
    'Specialty certificate',
    'Professional registration',
    'Facility appointment letter',
    'Other qualification',
  ];

  final _formKey = GlobalKey<FormState>();
  final _issuerController = TextEditingController();
  final _referenceController = TextEditingController();
  String _credentialType = _credentialTypes.first;
  String? _selectedFileLabel;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _issuerController.dispose();
    _referenceController.dispose();
    super.dispose();
  }

  Future<void> _choosePreviewDocument() async {
    final l = context.l10n;
    final choice = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.85,
          ),
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l.tr('Choose a document', 'Choisir un document'),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l.tr(
                      'Secure document upload will be available once storage and verification are connected.',
                      'L’envoi sécurisé de documents sera disponible lorsque le stockage et la vérification seront connectés.',
                    ),
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (final file in const [
                    'medical_licence.pdf',
                    'specialty_certificate.pdf',
                    'professional_registration.pdf',
                  ])
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.picture_as_pdf_outlined),
                      title: Text(file),
                      onTap: () => Navigator.pop(context, file),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (choice != null && mounted) setState(() => _selectedFileLabel = choice);
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_selectedFileLabel == null) {
      setState(() => _error = context.l10n.tr('Choose a document to continue.',
          'Choisis un document pour continuer.'));
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });
    await Future<void>.delayed(const Duration(milliseconds: 550));
    if (!mounted) return;

    final wasSaved = context.read<CareUiProvider>().submitDoctorCredential(
          DoctorCredential(
            id: 'preview-credential-${DateTime.now().millisecondsSinceEpoch}',
            title: _credentialType,
            issuedBy: _issuerController.text.trim(),
            submittedAt: DateTime.now(),
          ),
        );
    if (!mounted) return;
    setState(() => _submitting = false);
    if (!wasSaved) {
      setState(
        () => _error = context.l10n.tr(
          'We could not add this credential. Please try again.',
          'Nous n’avons pas pu ajouter ce justificatif. Réessaie.',
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(context.l10n.tr(
          'Credential details saved locally. No document has been uploaded yet.',
          'Les informations du justificatif sont enregistrées localement. Aucun document n’a encore été envoyé.',
        )),
      ),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final l = context.l10n;
    final profile = context.watch<CareUiProvider>().doctorProfile;
    final verificationStatus =
        profile?.verificationStatus ?? widget.verificationStatus;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.tr('Submit credentials', 'Envoyer des justificatifs')),
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Form(
              key: _formKey,
              child: ListView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 30),
                children: [
                  DoctorStatusBanner(
                    status: verificationStatus,
                    title:
                        l.tr('Credential review', 'Examen des justificatifs'),
                    message:
                        verificationStatus == DoctorVerificationStatus.rejected
                            ? l.tr(
                                'Update the requested document and submit the revised version.',
                                'Mets à jour le document demandé et soumets la version révisée.',
                              )
                            : l.tr(
                                'Add professional documentation for the verification workflow.',
                                'Ajoute des documents professionnels pour la vérification.',
                              ),
                  ),
                  const SizedBox(height: 16),
                  StatusBanner(
                    tone: StatusBannerTone.info,
                    title: l.tr('Prepare a document', 'Préparer un document'),
                    message: l.tr(
                      'This step records document details locally. It does not upload or retain a file outside this session.',
                      'Cette étape enregistre les informations localement. Elle n’envoie ni ne conserve de fichier hors de cette session.',
                    ),
                  ),
                  const SizedBox(height: 18),
                  SectionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l.tr('Credential details',
                              'Informations du justificatif'),
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<String>(
                          initialValue: _credentialType,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText:
                                l.tr('Document type', 'Type de document'),
                            prefixIcon: const Icon(Icons.badge_outlined),
                          ),
                          items: _credentialTypes
                              .map(
                                (type) => DropdownMenuItem(
                                  value: type,
                                  child:
                                      Text(_credentialTypeLabel(context, type)),
                                ),
                              )
                              .toList(growable: false),
                          onChanged: _submitting
                              ? null
                              : (value) {
                                  if (value != null) {
                                    setState(() => _credentialType = value);
                                  }
                                },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _issuerController,
                          textCapitalization: TextCapitalization.words,
                          decoration: InputDecoration(
                            labelText: l.tr('Issuing organisation',
                                'Organisation émettrice'),
                            hintText: l.tr(
                              'Medical council or training institution',
                              'Ordre professionnel ou établissement de formation',
                            ),
                            prefixIcon:
                                const Icon(Icons.account_balance_outlined),
                          ),
                          validator: (value) =>
                              value == null || value.trim().isEmpty
                                  ? l.tr(
                                      'Enter the issuing organisation.',
                                      'Indique l’organisation émettrice.',
                                    )
                                  : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _referenceController,
                          textCapitalization: TextCapitalization.characters,
                          decoration: InputDecoration(
                            labelText: l.tr('Reference number (optional)',
                                'Numéro de référence (facultatif)'),
                            prefixIcon: const Icon(Icons.tag_outlined),
                          ),
                        ),
                        const SizedBox(height: 16),
                        OutlinedButton.icon(
                          onPressed:
                              _submitting ? null : _choosePreviewDocument,
                          icon: const Icon(Icons.attach_file_outlined),
                          label: Text(
                            _selectedFileLabel == null
                                ? l.tr(
                                    'Attach a document', 'Joindre un document')
                                : _selectedFileLabel!,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (profile != null && profile.credentials.isNotEmpty)
                    SectionCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l.tr('Existing credentials',
                                'Justificatifs existants'),
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                          const SizedBox(height: 8),
                          for (final credential in profile.credentials) ...[
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 7),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Icon(Icons.description_outlined,
                                          color: cs.primary),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              _credentialTypeLabel(
                                                  context, credential.title),
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodyLarge
                                                  ?.copyWith(
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              credential.issuedBy,
                                              style: TextStyle(
                                                color: cs.onSurfaceVariant,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  DoctorStatusPill(
                                    status: credential.status,
                                    compact: true,
                                  ),
                                ],
                              ),
                            ),
                            if (credential != profile.credentials.last)
                              const Divider(),
                          ],
                        ],
                      ),
                    ),
                  if (_error != null) ...[
                    const SizedBox(height: 16),
                    StatusBanner(
                      tone: StatusBannerTone.error,
                      title: l.tr(
                          'Credential not added', 'Justificatif non ajouté'),
                      message: _error,
                    ),
                  ],
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: _submitting ? null : _submit,
                    icon: _submitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.upload_file_outlined),
                    label: Text(
                      _submitting
                          ? l.tr('Adding credential…', 'Ajout du justificatif…')
                          : l.tr('Add for review', 'Ajouter pour examen'),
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
}

String _credentialTypeLabel(BuildContext context, String type) {
  final l = context.l10n;
  return switch (type) {
    'Medical practice licence' =>
      l.tr('Medical practice licence', 'Licence d’exercice médical'),
    'Specialty certificate' =>
      l.tr('Specialty certificate', 'Certificat de spécialité'),
    'Professional registration' =>
      l.tr('Professional registration', 'Inscription professionnelle'),
    'Facility appointment letter' => l.tr(
        'Facility appointment letter', 'Lettre d’affectation en établissement'),
    'Other qualification' => l.tr('Other qualification', 'Autre qualification'),
    _ => type,
  };
}
