import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/strings.dart';
import '../../models/doctor_profile.dart';
import '../../providers/care_ui_provider.dart';
import '../../widgets/section_card.dart';
import '../../widgets/status_banner.dart';
import 'credential_submission_screen.dart';
import 'doctor_ui_components.dart';

/// Explains the UI-only professional verification journey.
///
/// Verification outcomes are intentionally supplied by the presentation layer;
/// this screen does not read or write a backend review record.
class DoctorVerificationStatusScreen extends StatelessWidget {
  const DoctorVerificationStatusScreen({
    super.key,
    required this.status,
    this.credentials = const [],
    this.onSubmitCredentials,
  });

  final DoctorVerificationStatus status;
  final List<DoctorCredential> credentials;
  final VoidCallback? onSubmitCredentials;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final l = context.l10n;
    final previewProfile = context.watch<CareUiProvider>().doctorProfile;
    final currentStatus = previewProfile?.verificationStatus ?? status;
    final currentCredentials = previewProfile?.credentials ?? credentials;
    final copy = _VerificationCopy.forStatus(currentStatus, l);
    final completed = currentStatus == DoctorVerificationStatus.approved;
    final needsAction = currentStatus == DoctorVerificationStatus.rejected;

    return Scaffold(
      appBar: AppBar(
        title: Text(
            l.tr('Professional verification', 'Vérification professionnelle')),
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 30),
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        cs.primary,
                        Color.lerp(cs.primary, Colors.black, 0.25)!,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(copy.icon, color: Colors.white, size: 28),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        copy.heroTitle,
                        style:
                            Theme.of(context).textTheme.headlineSmall?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        copy.heroMessage,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.9),
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 16),
                      DoctorStatusPill(status: currentStatus),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                StatusBanner(
                  tone: needsAction
                      ? StatusBannerTone.error
                      : completed
                          ? StatusBannerTone.success
                          : StatusBannerTone.info,
                  title: copy.bannerTitle,
                  message: copy.bannerMessage,
                ),
                const SizedBox(height: 24),
                Text(
                  l.tr('What happens next', 'Les prochaines étapes'),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 10),
                _VerificationStep(
                  number: 1,
                  title: l.tr(
                      'Professional details', 'Informations professionnelles'),
                  detail: l.tr(
                    'Your specialty, facility and availability are captured.',
                    'Votre spécialité, votre établissement et vos disponibilités sont renseignés.',
                  ),
                  state: _StepState.complete,
                ),
                _VerificationStep(
                  number: 2,
                  title: l.tr('Credentials submitted', 'Justificatifs soumis'),
                  detail: currentCredentials.isEmpty
                      ? l.tr(
                          'Add a licence or qualification for review.',
                          'Ajoute une licence ou une qualification à examiner.',
                        )
                      : l.tr(
                          '${currentCredentials.length} document${currentCredentials.length == 1 ? '' : 's'} ready for review.',
                          '${currentCredentials.length} document${currentCredentials.length == 1 ? '' : 's'} prêt${currentCredentials.length == 1 ? '' : 's'} à examiner.',
                        ),
                  state: currentCredentials.isEmpty
                      ? _StepState.current
                      : currentStatus == DoctorVerificationStatus.rejected
                          ? _StepState.needsAction
                          : _StepState.complete,
                ),
                _VerificationStep(
                  number: 3,
                  title: l.tr('Review outcome', 'Résultat de la vérification'),
                  detail: completed
                      ? l.tr(
                          'Your professional profile can be shown as verified.',
                          'Votre profil professionnel peut être présenté comme vérifié.',
                        )
                      : needsAction
                          ? l.tr(
                              'Update the requested information and submit again.',
                              'Mets à jour les informations demandées et soumets-les de nouveau.',
                            )
                          : l.tr(
                              'A review team will confirm your professional details.',
                              'Une équipe de vérification confirmera vos informations professionnelles.',
                            ),
                  state: completed
                      ? _StepState.complete
                      : needsAction
                          ? _StepState.needsAction
                          : _StepState.pending,
                  isLast: true,
                ),
                const SizedBox(height: 18),
                SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l.tr('Verification status', 'Statut de vérification'),
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        l.tr(
                          'This screen keeps its status for this app session. No licence, credential, or verification outcome is sent to a server from here.',
                          'Cet écran conserve son statut pour cette session de l’application. Aucune licence, aucun justificatif ni résultat de vérification n’est envoyé à un serveur depuis ici.',
                        ),
                        style: TextStyle(
                          color: cs.onSurfaceVariant,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!completed) ...[
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    onPressed: onSubmitCredentials ??
                        () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => CredentialSubmissionScreen(
                                  verificationStatus: currentStatus,
                                ),
                              ),
                            ),
                    icon: Icon(needsAction
                        ? Icons.edit_document
                        : Icons.upload_file_outlined),
                    label: Text(needsAction
                        ? l.tr('Update credentials',
                            'Mettre à jour les justificatifs')
                        : l.tr('Add credentials', 'Ajouter des justificatifs')),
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

enum _StepState { complete, current, pending, needsAction }

class _VerificationStep extends StatelessWidget {
  const _VerificationStep({
    required this.number,
    required this.title,
    required this.detail,
    required this.state,
    this.isLast = false,
  });

  final int number;
  final String title;
  final String detail;
  final _StepState state;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final presentation = switch (state) {
      _StepState.complete => (Icons.check_rounded, const Color(0xFF198754)),
      _StepState.current => (Icons.edit_outlined, cs.primary),
      _StepState.pending => (Icons.more_horiz_rounded, cs.outline),
      _StepState.needsAction => (Icons.priority_high_rounded, cs.error),
    };

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 44,
            child: Column(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: presentation.$2.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child:
                      Icon(presentation.$1, size: 18, color: presentation.$2),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 6),
                      color: cs.outlineVariant,
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$number. $title',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    detail,
                    style: TextStyle(color: cs.onSurfaceVariant, height: 1.35),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _VerificationCopy {
  const _VerificationCopy({
    required this.icon,
    required this.heroTitle,
    required this.heroMessage,
    required this.bannerTitle,
    required this.bannerMessage,
  });

  final IconData icon;
  final String heroTitle;
  final String heroMessage;
  final String bannerTitle;
  final String bannerMessage;

  factory _VerificationCopy.forStatus(
    DoctorVerificationStatus status,
    L10n l,
  ) {
    return switch (status) {
      DoctorVerificationStatus.approved => _VerificationCopy(
          icon: Icons.verified_rounded,
          heroTitle: l.tr(
            'Your professional profile is verified',
            'Votre profil professionnel est vérifié',
          ),
          heroMessage: l.tr(
            'Your professional details are ready to appear with a verified status.',
            'Vos informations professionnelles peuvent être présentées avec un statut vérifié.',
          ),
          bannerTitle: l.tr('Verification complete', 'Vérification terminée'),
          bannerMessage: l.tr(
            'Keep professional credentials current when your requirements change.',
            'Maintenez vos justificatifs professionnels à jour lorsque vos exigences évoluent.',
          ),
        ),
      DoctorVerificationStatus.pending => _VerificationCopy(
          icon: Icons.hourglass_top_rounded,
          heroTitle: l.tr(
            'Your verification is in progress',
            'Votre vérification est en cours',
          ),
          heroMessage: l.tr(
            'Complete your professional profile while credentials are queued for review.',
            'Complétez votre profil professionnel pendant que vos justificatifs attendent d’être examinés.',
          ),
          bannerTitle: l.tr('Awaiting review', 'En attente de vérification'),
          bannerMessage: l.tr(
            'You can continue preparing your workspace. Review timing will be defined with the care team.',
            'Vous pouvez continuer à préparer votre espace de travail. Le délai de vérification sera défini avec l’équipe de soins.',
          ),
        ),
      DoctorVerificationStatus.rejected => _VerificationCopy(
          icon: Icons.edit_document,
          heroTitle: l.tr(
            'Your submission needs an update',
            'Votre soumission doit être mise à jour',
          ),
          heroMessage: l.tr(
            'Review the requested information and provide an updated credential.',
            'Vérifiez les informations demandées et fournissez un justificatif à jour.',
          ),
          bannerTitle: l.tr('Action required', 'Action requise'),
          bannerMessage: l.tr(
            'Nothing is changed automatically. Re-submit only after reviewing the requested details.',
            'Aucune modification n’est effectuée automatiquement. Soumettez de nouveau uniquement après avoir vérifié les informations demandées.',
          ),
        ),
    };
  }
}
