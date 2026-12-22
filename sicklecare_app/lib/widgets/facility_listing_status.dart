import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../models/healthcare_facility.dart';

/// A truthful status for data shown in the facility directory. It intentionally
/// avoids presenting fixture information as a confirmed clinical directory.
class FacilityListingStatusBadge extends StatelessWidget {
  const FacilityListingStatusBadge({
    super.key,
    required this.status,
  });

  final FacilityListingVerificationStatus status;

  @override
  Widget build(BuildContext context) {
    final presentation = FacilityListingStatusPresentation.of(context, status);
    return Semantics(
      label: presentation.label,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 210),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(
            color: presentation.color.withValues(alpha: 0.11),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(presentation.icon, color: presentation.color, size: 15),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  presentation.label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: presentation.color,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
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

class FacilityListingStatusPanel extends StatelessWidget {
  const FacilityListingStatusPanel({
    super.key,
    required this.facility,
  });

  final HealthcareFacility facility;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final presentation = FacilityListingStatusPresentation.of(
      context,
      facility.listingVerificationStatus,
    );
    final lastUpdated = facility.lastUpdatedAt == null
        ? l.tr('Date unavailable', 'Date indisponible')
        : MaterialLocalizations.of(context)
            .formatMediumDate(facility.lastUpdatedAt!);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(presentation.icon, color: presentation.color, size: 20),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.tr('Listing status', 'Statut de la fiche'),
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 5),
                FacilityListingStatusBadge(
                  status: facility.listingVerificationStatus,
                ),
                const SizedBox(height: 8),
                Text(
                  l.tr('Last updated: $lastUpdated',
                      'Dernière mise à jour : $lastUpdated'),
                  style: TextStyle(
                    color: cs.onSurfaceVariant,
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  facility.listingVerificationStatus ==
                          FacilityListingVerificationStatus.verified
                      ? l.tr(
                          'Verify details directly with the facility before travelling or seeking care.',
                          'Confirme directement les détails auprès de l’établissement avant de te déplacer ou de demander des soins.',
                        )
                      : l.tr(
                          'This listing has not been independently verified in SickleCare. Confirm contact details, hours and services directly with the facility.',
                          'Cette fiche n’a pas été vérifiée de manière indépendante dans SickleCare. Confirme directement les coordonnées, horaires et services auprès de l’établissement.',
                        ),
                  style: TextStyle(
                    color: cs.onSurfaceVariant,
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

class FacilityListingStatusPresentation {
  const FacilityListingStatusPresentation({
    required this.label,
    required this.icon,
    required this.color,
  });

  final String label;
  final IconData icon;
  final Color color;

  factory FacilityListingStatusPresentation.of(
    BuildContext context,
    FacilityListingVerificationStatus status,
  ) {
    final l = context.l10n;
    return switch (status) {
      FacilityListingVerificationStatus.unverified =>
        FacilityListingStatusPresentation(
          label: l.tr(
              'Not verified in SickleCare', 'Non vérifiée dans SickleCare'),
          icon: Icons.info_outline,
          color: const Color(0xFF9A6700),
        ),
      FacilityListingVerificationStatus.verified =>
        FacilityListingStatusPresentation(
          label: l.tr('Verified in SickleCare', 'Vérifiée dans SickleCare'),
          icon: Icons.verified_outlined,
          color: const Color(0xFF19713A),
        ),
    };
  }
}
