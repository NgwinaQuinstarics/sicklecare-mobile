/// A medication card and reminder displayed in the warrior experience.
class MedicationPlan {
  const MedicationPlan({
    required this.id,
    required this.name,
    required this.dosage,
    required this.scheduleLabel,
    this.nextDoseAt,
    this.reminderEnabled = true,
    this.isActive = true,
    this.instructions = '',
  });

  final String id;
  final String name;
  final String dosage;
  final String scheduleLabel;
  final DateTime? nextDoseAt;
  final bool reminderEnabled;
  final bool isActive;
  final String instructions;

  MedicationPlan copyWith({
    String? id,
    String? name,
    String? dosage,
    String? scheduleLabel,
    DateTime? nextDoseAt,
    bool? reminderEnabled,
    bool? isActive,
    String? instructions,
  }) {
    return MedicationPlan(
      id: id ?? this.id,
      name: name ?? this.name,
      dosage: dosage ?? this.dosage,
      scheduleLabel: scheduleLabel ?? this.scheduleLabel,
      nextDoseAt: nextDoseAt ?? this.nextDoseAt,
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
      isActive: isActive ?? this.isActive,
      instructions: instructions ?? this.instructions,
    );
  }
}

/// A user-reported medication status kept in the local UI timeline.
///
/// This is deliberately a record of an interaction, not advice about whether
/// someone should take, skip, or change a prescribed medicine.
enum MedicationDoseStatus {
  taken(label: 'Taken', timelineVerb: 'taken'),
  skipped(label: 'Skipped', timelineVerb: 'skipped'),
  missed(label: 'Missed', timelineVerb: 'missed');

  const MedicationDoseStatus({
    required this.label,
    required this.timelineVerb,
  });

  final String label;
  final String timelineVerb;
}

/// A warrior's session-only appointment request preview.
///
/// This is deliberately not a booking, availability result, notification, or
/// clinical record. It gives the presentation layer a stable shape to use
/// while the facility, scheduling, and consent contracts are being agreed.
class AppointmentRequestPreview {
  const AppointmentRequestPreview({
    required this.id,
    required this.facilityName,
    required this.careTeamName,
    required this.preferredTiming,
    required this.createdAt,
    this.note = '',
    this.status = AppointmentRequestStatus.pending,
  });

  final String id;
  final String facilityName;
  final String careTeamName;
  final String preferredTiming;
  final DateTime createdAt;
  final String note;
  final AppointmentRequestStatus status;

  AppointmentRequestPreview copyWith({
    String? id,
    String? facilityName,
    String? careTeamName,
    String? preferredTiming,
    DateTime? createdAt,
    String? note,
    AppointmentRequestStatus? status,
  }) {
    return AppointmentRequestPreview(
      id: id ?? this.id,
      facilityName: facilityName ?? this.facilityName,
      careTeamName: careTeamName ?? this.careTeamName,
      preferredTiming: preferredTiming ?? this.preferredTiming,
      createdAt: createdAt ?? this.createdAt,
      note: note ?? this.note,
      status: status ?? this.status,
    );
  }
}

/// UI statuses reserved for the future scheduling contract. New local preview
/// requests always begin as [pending].
enum AppointmentRequestStatus { pending, confirmed, declined }

/// A personal question prepared for a future care conversation.
///
/// It remains a presentation-layer draft: it is neither a clinical note nor a
/// message sent to a facility, clinician, or care team.
class CareConversationQuestion {
  const CareConversationQuestion({
    required this.id,
    required this.question,
    required this.createdAt,
    this.context = '',
  });

  final String id;
  final String question;
  final String context;
  final DateTime createdAt;

  CareConversationQuestion copyWith({
    String? id,
    String? question,
    String? context,
    DateTime? createdAt,
  }) {
    return CareConversationQuestion(
      id: id ?? this.id,
      question: question ?? this.question,
      context: context ?? this.context,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

/// A presentation-level crisis log. It does not encode a clinical assessment.
class PainCrisis {
  const PainCrisis({
    required this.id,
    required this.startedAt,
    required this.intensity,
    required this.symptoms,
    required this.affectedAreas,
    this.endedAt,
    this.notes = '',
    this.actionTaken = '',
    this.requiresMedicalAttention = false,
  }) : assert(intensity >= 0 && intensity <= 10);

  final String id;
  final DateTime startedAt;
  final DateTime? endedAt;
  final int intensity;
  final List<String> symptoms;
  final List<String> affectedAreas;
  final String notes;
  final String actionTaken;
  final bool requiresMedicalAttention;

  bool get isOngoing => endedAt == null;

  PainCrisis copyWith({
    String? id,
    DateTime? startedAt,
    DateTime? endedAt,
    int? intensity,
    List<String>? symptoms,
    List<String>? affectedAreas,
    String? notes,
    String? actionTaken,
    bool? requiresMedicalAttention,
  }) {
    return PainCrisis(
      id: id ?? this.id,
      startedAt: startedAt ?? this.startedAt,
      endedAt: endedAt ?? this.endedAt,
      intensity: intensity ?? this.intensity,
      symptoms: symptoms ?? this.symptoms,
      affectedAreas: affectedAreas ?? this.affectedAreas,
      notes: notes ?? this.notes,
      actionTaken: actionTaken ?? this.actionTaken,
      requiresMedicalAttention:
          requiresMedicalAttention ?? this.requiresMedicalAttention,
    );
  }
}

enum HealthTimelineEventType {
  symptom,
  crisis,
  medication,
  hydration,
  appointment,
  note,
}

extension HealthTimelineEventTypeLabel on HealthTimelineEventType {
  String get label {
    switch (this) {
      case HealthTimelineEventType.symptom:
        return 'Symptom';
      case HealthTimelineEventType.crisis:
        return 'Pain crisis';
      case HealthTimelineEventType.medication:
        return 'Medication';
      case HealthTimelineEventType.hydration:
        return 'Hydration';
      case HealthTimelineEventType.appointment:
        return 'Appointment';
      case HealthTimelineEventType.note:
        return 'Health note';
    }
  }
}

/// A chronological item for the health-history UI.
class HealthTimelineEvent {
  const HealthTimelineEvent({
    required this.id,
    required this.occurredAt,
    required this.type,
    required this.title,
    this.description = '',
    this.severity,
  }) : assert(severity == null || (severity >= 0 && severity <= 10));

  final String id;
  final DateTime occurredAt;
  final HealthTimelineEventType type;
  final String title;
  final String description;
  final int? severity;

  HealthTimelineEvent copyWith({
    String? id,
    DateTime? occurredAt,
    HealthTimelineEventType? type,
    String? title,
    String? description,
    int? severity,
  }) {
    return HealthTimelineEvent(
      id: id ?? this.id,
      occurredAt: occurredAt ?? this.occurredAt,
      type: type ?? this.type,
      title: title ?? this.title,
      description: description ?? this.description,
      severity: severity ?? this.severity,
    );
  }
}
