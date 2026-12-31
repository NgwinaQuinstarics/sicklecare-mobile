import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../providers/tracker_provider.dart';
import 'status_banner.dart';

/// Network and local tracker sync state. The tracker keeps entries on-device
/// first and owns the existing sync operation.
class SyncStatusNotice extends StatelessWidget {
  const SyncStatusNotice({
    super.key,
    required this.isOffline,
    required this.pendingSyncCount,
    this.padding = const EdgeInsets.fromLTRB(16, 10, 16, 0),
  });

  final bool isOffline;
  final int pendingSyncCount;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    if (!isOffline && pendingSyncCount == 0) return const SizedBox.shrink();
    final l = context.l10n;
    final hasPending = pendingSyncCount > 0;
    return Padding(
      padding: padding,
      child: StatusBanner(
        tone: isOffline ? StatusBannerTone.warning : StatusBannerTone.info,
        title: isOffline
            ? l.tr('Offline mode', 'Mode hors ligne')
            : l.tr('Saved on this phone', 'Enregistré sur ce téléphone'),
        message: hasPending
            ? l.tr(
                '$pendingSyncCount health log ${pendingSyncCount == 1 ? 'entry is' : 'entries are'} waiting to sync. Your entries remain saved on this phone.',
                '$pendingSyncCount entrée(s) du journal santé attend(ent) la synchronisation. Elles restent enregistrées sur ce téléphone.',
              )
            : l.tr(
                'Your offline-first health log remains available. Screens that need a network connection can wait until you reconnect.',
                'Ton journal santé hors ligne reste disponible. Les écrans qui ont besoin du réseau pourront attendre la reconnexion.',
              ),
        action: hasPending && !isOffline
            ? Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () =>
                      context.read<TrackerProvider>().syncPending(),
                  icon: const Icon(Icons.sync_rounded),
                  label: Text(l.tr('Sync now', 'Synchroniser')),
                ),
              )
            : null,
      ),
    );
  }
}
