import 'package:flutter/material.dart';

import '../../l10n/strings.dart';
import '../../widgets/section_card.dart';
import '../../widgets/status_banner.dart';

/// Waiting-room and call-layout preview. It never accesses camera or audio.
class TeleconsultationPreviewScreen extends StatefulWidget {
  const TeleconsultationPreviewScreen({super.key});

  @override
  State<TeleconsultationPreviewScreen> createState() =>
      _TeleconsultationPreviewScreenState();
}

class _TeleconsultationPreviewScreenState
    extends State<TeleconsultationPreviewScreen> {
  final Set<int> _readinessItems = {};

  Future<void> _openRoomPreview() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _VideoRoomPreviewSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final readiness = [
      l.tr('Confirm the clinician and appointment through an approved channel.',
          'Confirme le médecin et le rendez-vous par un canal approuvé.'),
      l.tr('Choose a private place where you feel comfortable talking.',
          'Choisis un endroit privé où tu te sens à l’aise pour parler.'),
      l.tr('Keep your visit questions and care information nearby.',
          'Garde tes questions et informations de soins à portée de main.'),
      l.tr('Use another care option if you need urgent help.',
          'Utilise une autre option de soins si tu as besoin d’aide urgente.'),
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(
            l.tr('Video visit preparation', 'Préparer une téléconsultation')),
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 30),
              children: [
                StatusBanner(
                  tone: StatusBannerTone.warning,
                  title: l.tr('Video visits are not connected',
                      'Les téléconsultations ne sont pas connectées'),
                  message: l.tr(
                    'This preview does not start a call, access your camera or microphone, book an appointment, or contact a clinician.',
                    'Cet aperçu ne lance aucun appel, n’accède pas à ta caméra ou à ton micro, ne réserve pas de rendez-vous et ne contacte aucun médecin.',
                  ),
                ),
                const SizedBox(height: 14),
                SectionCard(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Theme.of(context).colorScheme.primary,
                      Color.lerp(Theme.of(context).colorScheme.primary,
                          Colors.black, .2)!,
                    ],
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.video_call_outlined,
                          color: Colors.white, size: 34),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                                l.tr('A calmer start to remote care',
                                    'Un début plus serein pour les soins à distance'),
                                style: Theme.of(context)
                                    .textTheme
                                    .titleLarge
                                    ?.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                    )),
                            const SizedBox(height: 4),
                            Text(
                                l.tr('A private waiting-room layout preview.',
                                    'Aperçu de mise en page d’une salle d’attente privée.'),
                                style: TextStyle(
                                    color: Colors.white.withValues(alpha: .9))),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Text(l.tr('Before a video visit', 'Avant une téléconsultation'),
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        )),
                const SizedBox(height: 5),
                Text(l.tr(
                  'These reminders are for planning only. No real appointment is attached.',
                  'Ces rappels servent uniquement à la préparation. Aucun rendez-vous réel n’est associé.',
                )),
                const SizedBox(height: 8),
                SectionCard(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Column(
                    children: List.generate(readiness.length, (index) {
                      final isChecked = _readinessItems.contains(index);
                      return CheckboxListTile(
                        value: isChecked,
                        onChanged: (value) => setState(() {
                          if (value ?? false) {
                            _readinessItems.add(index);
                          } else {
                            _readinessItems.remove(index);
                          }
                        }),
                        controlAffinity: ListTileControlAffinity.leading,
                        title: Text(readiness[index]),
                      );
                    }),
                  ),
                ),
                const SizedBox(height: 14),
                SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.shield_outlined,
                              color: Theme.of(context).colorScheme.primary),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Text(
                                l.tr('Safety and privacy',
                                    'Sécurité et confidentialité'),
                                style: Theme.of(context).textTheme.titleMedium),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(l.tr(
                        'A real video visit needs a verified clinician, a confirmed appointment, clear consent, secure media handling and a way to end the call.',
                        'Une vraie téléconsultation nécessite un médecin vérifié, un rendez-vous confirmé, un consentement clair, une transmission sécurisée et un moyen de terminer l’appel.',
                      )),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: _openRoomPreview,
                  icon: const Icon(Icons.visibility_outlined),
                  label: Text(l.tr('Preview waiting room',
                      'Prévisualiser la salle d’attente')),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(Icons.arrow_back_rounded),
                  label: Text(l.tr('Back to care', 'Retour aux soins')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _VideoRoomPreviewSheet extends StatefulWidget {
  const _VideoRoomPreviewSheet();

  @override
  State<_VideoRoomPreviewSheet> createState() => _VideoRoomPreviewSheetState();
}

class _VideoRoomPreviewSheetState extends State<_VideoRoomPreviewSheet> {
  bool _cameraOff = true;
  bool _microphoneMuted = true;
  bool _captionsOn = true;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 20),
        child: ListView(
          shrinkWrap: true,
          children: [
            Text(l.tr('Waiting room preview', 'Aperçu de la salle d’attente'),
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 10),
            Container(
              height: 230,
              decoration: BoxDecoration(
                color: const Color(0xFF1D2530),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _cameraOff
                          ? Icons.videocam_off_outlined
                          : Icons.videocam_outlined,
                      size: 42,
                      color: Colors.white,
                    ),
                    const SizedBox(height: 10),
                    Text(
                        l.tr('Camera preview is visual only',
                            'Aperçu caméra visuel uniquement'),
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(
                        l.tr('No camera or microphone is active',
                            'Aucune caméra ni aucun micro n’est activé'),
                        style: TextStyle(
                            color: Colors.white.withValues(alpha: .78))),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            StatusBanner(
              tone: StatusBannerTone.info,
              title: l.tr('Not connected', 'Non connecté'),
              message: l.tr(
                  'There is no clinician, appointment or live media session in this preview.',
                  'Aucun médecin, rendez-vous ou flux média en direct dans cet aperçu.'),
            ),
            const SizedBox(height: 8),
            SectionCard(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                children: [
                  SwitchListTile.adaptive(
                    value: !_cameraOff,
                    onChanged: (value) => setState(() => _cameraOff = !value),
                    title: Text(l.tr('Camera control · visual only',
                        'Commande caméra · visuelle uniquement')),
                    secondary: Icon(_cameraOff
                        ? Icons.videocam_off_outlined
                        : Icons.videocam_outlined),
                  ),
                  const Divider(height: 1),
                  SwitchListTile.adaptive(
                    value: !_microphoneMuted,
                    onChanged: (value) =>
                        setState(() => _microphoneMuted = !value),
                    title: Text(l.tr('Microphone control · visual only',
                        'Commande micro · visuelle uniquement')),
                    secondary: Icon(_microphoneMuted
                        ? Icons.mic_off_outlined
                        : Icons.mic_none_outlined),
                  ),
                  const Divider(height: 1),
                  SwitchListTile.adaptive(
                    value: _captionsOn,
                    onChanged: (value) => setState(() => _captionsOn = value),
                    title:
                        Text(l.tr('Show captions', 'Afficher les sous-titres')),
                    secondary: const Icon(Icons.closed_caption_outlined),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text(
                l.tr(
                  'This room is a presentation preview. Camera, microphone, captions, calling and emergency response are not connected.',
                  'Cette salle est un aperçu de présentation. La caméra, le micro, les sous-titres, les appels et la réponse d’urgence ne sont pas connectés.',
                ),
                style: TextStyle(color: cs.onSurfaceVariant)),
            const SizedBox(height: 10),
            FilledButton.tonalIcon(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.close_rounded),
              label: Text(l.tr('Close preview', 'Fermer l’aperçu')),
            ),
          ],
        ),
      ),
    );
  }
}
