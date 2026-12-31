import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/care_ui_repository.dart';
import '../models/app_role.dart';
import '../models/doctor_profile.dart';
import '../models/health_tracking.dart';
import '../models/healthcare_facility.dart';
import '../models/warrior_health_profile.dart';

/// In-memory state for the new care presentation flows.
///
/// This provider intentionally has no Firebase, Hive, HTTP, or location
/// dependencies. Screens can use it today with [MockCareUiRepository] and a
/// real repository can be supplied after the app's data contracts are agreed.
/// Changes made in a preview session remain available when fixture data is
/// refreshed, but leave the device as soon as this provider is recreated.
class CareUiProvider extends ChangeNotifier {
  CareUiProvider({CareUiRepository? repository, bool autoLoad = true})
      : _repository = repository ?? const MockCareUiRepository() {
    if (autoLoad) {
      unawaited(load());
    }
  }

  final CareUiRepository _repository;

  bool _isLoading = false;
  bool _hasLoaded = false;
  String? _errorMessage;
  AppRole _activeRole = AppRole.warrior;

  DoctorProfile? _doctorProfile;
  List<DoctorProfile> _doctorDirectory = [];
  List<DoctorProfile>? _sessionDoctorDirectory;
  bool _hasCustomDoctorProfile = false;
  WarriorHealthProfile? _warriorProfile;
  WarriorHealthProfile? _sessionWarriorProfile;
  List<HealthcareFacility> _facilities = [];
  List<HealthcareFacility>? _sessionFacilities;
  List<MedicationPlan> _medications = [];
  List<MedicationPlan>? _sessionMedications;
  List<PainCrisis> _painCrises = [];
  List<PainCrisis>? _sessionPainCrises;
  List<AppointmentRequestPreview> _appointmentRequests = [];
  List<CareConversationQuestion> _careConversationQuestions = [];
  List<HealthTimelineEvent> _timeline = [];
  List<HealthTimelineEvent> _sessionTimelineEvents = [];
  int _hydrationTodayMl = 0;
  int? _sessionHydrationTodayMl;
  bool _hydrationReminderEnabled = true;
  int _hydrationReminderIntervalHours = 2;

  String _facilitySearchQuery = '';
  FacilityType? _facilityTypeFilter;
  bool _emergencyFacilitiesOnly = false;
  HealthcareFacility? _selectedFacility;

  bool get isLoading => _isLoading;
  bool get hasLoaded => _hasLoaded;
  String? get errorMessage => _errorMessage;
  AppRole get activeRole => _activeRole;

  DoctorProfile? get doctorProfile => _doctorProfile;
  List<DoctorProfile> get doctorDirectory =>
      List.unmodifiable(_doctorDirectory);
  WarriorHealthProfile? get warriorProfile => _warriorProfile;
  List<HealthcareFacility> get facilities => List.unmodifiable(_facilities);
  List<MedicationPlan> get medications => List.unmodifiable(_medications);
  List<PainCrisis> get painCrises => List.unmodifiable(_painCrises);
  List<AppointmentRequestPreview> get appointmentRequests =>
      List.unmodifiable(_appointmentRequests);
  List<CareConversationQuestion> get careConversationQuestions =>
      List.unmodifiable(_careConversationQuestions);
  List<HealthTimelineEvent> get timeline => List.unmodifiable(_timeline);
  HealthcareFacility? get selectedFacility => _selectedFacility;

  String get facilitySearchQuery => _facilitySearchQuery;
  FacilityType? get facilityTypeFilter => _facilityTypeFilter;
  bool get emergencyFacilitiesOnly => _emergencyFacilitiesOnly;
  int get hydrationTodayMl => _hydrationTodayMl;
  int get hydrationGoalMl => _warriorProfile?.hydrationGoalMl ?? 2500;
  bool get hydrationReminderEnabled => _hydrationReminderEnabled;
  int get hydrationReminderIntervalHours => _hydrationReminderIntervalHours;

  double get hydrationProgress {
    if (hydrationGoalMl <= 0) {
      return 0;
    }
    return _hydrationTodayMl / hydrationGoalMl;
  }

  List<MedicationPlan> get activeMedications {
    return List.unmodifiable(
      _medications.where((medication) => medication.isActive),
    );
  }

  List<HealthcareFacility> get visibleFacilities {
    final query = _facilitySearchQuery.trim().toLowerCase();
    final matchingFacilities = _facilities.where((facility) {
      final matchesType =
          _facilityTypeFilter == null || facility.type == _facilityTypeFilter;
      final matchesEmergency =
          !_emergencyFacilitiesOnly || facility.hasEmergencyCare;
      final matchesQuery = query.isEmpty ||
          facility.name.toLowerCase().contains(query) ||
          facility.address.toLowerCase().contains(query) ||
          facility.city.toLowerCase().contains(query) ||
          facility.type.label.toLowerCase().contains(query) ||
          facility.services.any(
            (service) => service.name.toLowerCase().contains(query),
          );
      return matchesType && matchesEmergency && matchesQuery;
    }).toList()
      ..sort((a, b) => a.distanceKm.compareTo(b.distanceKm));

    return List.unmodifiable(matchingFacilities);
  }

  Future<void> load({bool force = false}) async {
    if (_isLoading || (_hasLoaded && !force)) {
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final data = await _repository.load();
      // A clinician can complete the mock onboarding while this asynchronous
      // fixture is loading. Keep that session-only profile instead of
      // replacing it with the fixture when the load finishes.
      if (!_hasCustomDoctorProfile) {
        _doctorProfile = data.doctorProfile;
      }
      _doctorDirectory = List.of(
        _sessionDoctorDirectory ?? data.doctorDirectory,
      );
      _warriorProfile = _sessionWarriorProfile ?? data.warriorProfile;
      _facilities = List.of(_sessionFacilities ?? data.facilities);
      _medications = List.of(_sessionMedications ?? data.medications);
      _painCrises = List.of(_sessionPainCrises ?? data.painCrises)
        ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
      _timeline = List.of(data.timeline)
        ..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
      for (final event in _sessionTimelineEvents) {
        _addTimelineEvent(event);
      }
      for (final request in _appointmentRequests) {
        _addTimelineEvent(_timelineEventForAppointmentRequest(request));
      }
      _hydrationTodayMl = _sessionHydrationTodayMl ?? data.hydrationTodayMl;
      _selectedFacility = _facilityWithId(_selectedFacility?.id);
      _hasLoaded = true;
    } catch (_) {
      _errorMessage =
          'We could not load the care information. Please try again.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> retry() => load(force: true);

  void setHydrationReminderEnabled(bool enabled) {
    if (_hydrationReminderEnabled == enabled) {
      return;
    }
    _hydrationReminderEnabled = enabled;
    notifyListeners();
  }

  void setHydrationReminderIntervalHours(int hours) {
    if (hours < 1 || hours > 4 || _hydrationReminderIntervalHours == hours) {
      return;
    }
    _hydrationReminderIntervalHours = hours;
    notifyListeners();
  }

  void clearError() {
    if (_errorMessage == null) {
      return;
    }
    _errorMessage = null;
    notifyListeners();
  }

  void setActiveRole(AppRole role) {
    if (_activeRole == role) {
      return;
    }
    _activeRole = role;
    notifyListeners();
  }

  void updateDoctorProfile(DoctorProfile profile) {
    _doctorProfile = profile;
    _hasCustomDoctorProfile = true;
    notifyListeners();
  }

  void updateWarriorProfile(WarriorHealthProfile profile) {
    _warriorProfile = profile;
    _sessionWarriorProfile = profile;
    notifyListeners();
  }

  void updateEmergencyContact(EmergencyContact contact) {
    final profile = _warriorProfile;
    if (profile == null) {
      return;
    }
    _warriorProfile = profile.copyWith(emergencyContact: contact);
    _sessionWarriorProfile = _warriorProfile;
    notifyListeners();
  }

  void setDoctorAvailability(bool isAvailable) {
    final profile = _doctorProfile;
    if (profile == null || profile.isAvailable == isAvailable) {
      return;
    }
    _doctorProfile = profile.copyWith(isAvailable: isAvailable);
    _hasCustomDoctorProfile = true;
    notifyListeners();
  }

  bool submitDoctorCredential(DoctorCredential credential) {
    final profile = _doctorProfile;
    if (profile == null) {
      return _showValidationError('Doctor profile is not ready yet.');
    }
    if (credential.title.trim().isEmpty || credential.issuedBy.trim().isEmpty) {
      return _showValidationError(
        'Add the credential title and issuing organisation before submitting.',
      );
    }

    final credentials = [
      credential,
      ...profile.credentials.where((item) => item.id != credential.id),
    ];
    _doctorProfile = profile.copyWith(
      credentials: credentials,
      verificationStatus:
          profile.verificationStatus == DoctorVerificationStatus.rejected
              ? DoctorVerificationStatus.pending
              : profile.verificationStatus,
    );
    _hasCustomDoctorProfile = true;
    _errorMessage = null;
    notifyListeners();
    return true;
  }

  void updateDoctorVerificationStatus(DoctorVerificationStatus status) {
    final profile = _doctorProfile;
    if (profile == null || profile.verificationStatus == status) {
      return;
    }
    _doctorProfile = profile.copyWith(verificationStatus: status);
    _hasCustomDoctorProfile = true;
    notifyListeners();
  }

  void updateCredentialStatus(
    String credentialId,
    DoctorVerificationStatus status, {
    String? rejectionReason,
  }) {
    final profile = _doctorProfile;
    if (profile == null) {
      return;
    }
    final credentials = profile.credentials
        .map(
          (credential) => credential.id == credentialId
              ? credential.copyWith(
                  status: status,
                  rejectionReason: rejectionReason,
                  clearRejectionReason:
                      status != DoctorVerificationStatus.rejected &&
                          rejectionReason == null,
                )
              : credential,
        )
        .toList();
    _doctorProfile = profile.copyWith(credentials: credentials);
    _hasCustomDoctorProfile = true;
    notifyListeners();
  }

  /// Updates only the fictional clinician directory used by preview screens.
  void updateDirectoryDoctorVerificationStatus(
    String doctorId,
    DoctorVerificationStatus status,
  ) {
    var changed = false;
    _doctorDirectory = _doctorDirectory.map((doctor) {
      if (doctor.id != doctorId || doctor.verificationStatus == status) {
        return doctor;
      }
      changed = true;
      return doctor.copyWith(verificationStatus: status);
    }).toList();
    if (changed) {
      _sessionDoctorDirectory = List.of(_doctorDirectory);
      notifyListeners();
    }
  }

  /// Updates a sample clinician credential for the in-memory admin preview.
  void updateDirectoryCredentialStatus(
    String doctorId,
    String credentialId,
    DoctorVerificationStatus status, {
    String? rejectionReason,
  }) {
    var changed = false;
    _doctorDirectory = _doctorDirectory.map((doctor) {
      if (doctor.id != doctorId) return doctor;
      final credentials = doctor.credentials.map((credential) {
        if (credential.id != credentialId || credential.status == status) {
          return credential;
        }
        changed = true;
        return credential.copyWith(
          status: status,
          rejectionReason: rejectionReason,
          clearRejectionReason: status != DoctorVerificationStatus.rejected &&
              rejectionReason == null,
        );
      }).toList();
      return doctor.copyWith(credentials: credentials);
    }).toList();
    if (changed) {
      _sessionDoctorDirectory = List.of(_doctorDirectory);
      notifyListeners();
    }
  }

  /// Updates only the fictional facility directory used by preview screens.
  void updateFacilityListingVerificationStatus(
    String facilityId,
    FacilityListingVerificationStatus status,
  ) {
    var changed = false;
    _facilities = _facilities.map((facility) {
      if (facility.id != facilityId ||
          facility.listingVerificationStatus == status) {
        return facility;
      }
      changed = true;
      return facility.copyWith(listingVerificationStatus: status);
    }).toList();
    if (changed) {
      _sessionFacilities = List.of(_facilities);
      _selectedFacility = _facilityWithId(_selectedFacility?.id);
      notifyListeners();
    }
  }

  void setFacilitySearchQuery(String query) {
    if (_facilitySearchQuery == query) {
      return;
    }
    _facilitySearchQuery = query;
    notifyListeners();
  }

  void setFacilityTypeFilter(FacilityType? type) {
    if (_facilityTypeFilter == type) {
      return;
    }
    _facilityTypeFilter = type;
    notifyListeners();
  }

  void setEmergencyFacilitiesOnly(bool enabled) {
    if (_emergencyFacilitiesOnly == enabled) {
      return;
    }
    _emergencyFacilitiesOnly = enabled;
    notifyListeners();
  }

  void clearFacilityFilters() {
    if (_facilitySearchQuery.isEmpty &&
        _facilityTypeFilter == null &&
        !_emergencyFacilitiesOnly) {
      return;
    }
    _facilitySearchQuery = '';
    _facilityTypeFilter = null;
    _emergencyFacilitiesOnly = false;
    notifyListeners();
  }

  void selectFacility(HealthcareFacility? facility) {
    if (_selectedFacility?.id == facility?.id) {
      return;
    }
    _selectedFacility = facility;
    notifyListeners();
  }

  void selectFacilityById(String? facilityId) {
    selectFacility(_facilityWithId(facilityId));
  }

  bool addMedication(MedicationPlan medication) {
    if (medication.name.trim().isEmpty || medication.dosage.trim().isEmpty) {
      return _showValidationError('Add a medication name and dosage first.');
    }
    _medications = [
      medication,
      ..._medications.where((item) => item.id != medication.id),
    ];
    _sessionMedications = List.of(_medications);
    _errorMessage = null;
    notifyListeners();
    return true;
  }

  void toggleMedicationReminder(String medicationId) {
    _medications = _medications
        .map(
          (medication) => medication.id == medicationId
              ? medication.copyWith(
                  reminderEnabled: !medication.reminderEnabled,
                )
              : medication,
        )
        .toList();
    _sessionMedications = List.of(_medications);
    notifyListeners();
  }

  void setMedicationActive(String medicationId, bool isActive) {
    _medications = _medications
        .map(
          (medication) => medication.id == medicationId
              ? medication.copyWith(isActive: isActive)
              : medication,
        )
        .toList();
    _sessionMedications = List.of(_medications);
    notifyListeners();
  }

  void removeMedication(String medicationId) {
    final countBefore = _medications.length;
    _medications.removeWhere((medication) => medication.id == medicationId);
    if (_medications.length != countBefore) {
      _sessionMedications = List.of(_medications);
      notifyListeners();
    }
  }

  void markMedicationTaken(String medicationId, {DateTime? occurredAt}) {
    recordMedicationDose(
      medicationId,
      MedicationDoseStatus.taken,
      occurredAt: occurredAt,
    );
  }

  void recordMedicationDose(
    String medicationId,
    MedicationDoseStatus status, {
    DateTime? occurredAt,
  }) {
    final medication = _medications.cast<MedicationPlan?>().firstWhere(
          (item) => item?.id == medicationId,
          orElse: () => null,
        );
    if (medication == null) {
      return;
    }
    final timestamp = occurredAt ?? DateTime.now();
    _addSessionTimelineEvent(
      HealthTimelineEvent(
        id: 'medication-${status.name}-$medicationId-${timestamp.microsecondsSinceEpoch}',
        occurredAt: timestamp,
        type: HealthTimelineEventType.medication,
        title: '${medication.name} marked as ${status.timelineVerb}',
        description: '${medication.dosage} · ${medication.scheduleLabel}',
      ),
    );
    notifyListeners();
  }

  bool addPainCrisis(PainCrisis crisis) {
    if (crisis.intensity < 0 || crisis.intensity > 10) {
      return _showValidationError('Pain intensity must be between 0 and 10.');
    }
    if (crisis.symptoms.isEmpty && crisis.affectedAreas.isEmpty) {
      return _showValidationError(
        'Add at least one symptom or affected area to the crisis entry.',
      );
    }

    _painCrises = [
      crisis,
      ..._painCrises.where((item) => item.id != crisis.id),
    ]..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    _sessionPainCrises = List.of(_painCrises);
    _addSessionTimelineEvent(
      HealthTimelineEvent(
        id: 'crisis-${crisis.id}',
        occurredAt: crisis.startedAt,
        type: HealthTimelineEventType.crisis,
        title: crisis.isOngoing ? 'Pain crisis logged' : 'Pain crisis recorded',
        description: crisis.notes,
        severity: crisis.intensity,
      ),
    );
    _errorMessage = null;
    notifyListeners();
    return true;
  }

  void endPainCrisis(String crisisId, DateTime endedAt) {
    final crisis = _painCrises.cast<PainCrisis?>().firstWhere(
          (item) => item?.id == crisisId,
          orElse: () => null,
        );
    if (crisis == null ||
        !crisis.isOngoing ||
        endedAt.isBefore(crisis.startedAt)) {
      return;
    }

    _painCrises = _painCrises
        .map(
          (crisis) => crisis.id == crisisId
              ? crisis.copyWith(endedAt: endedAt)
              : crisis,
        )
        .toList();
    _sessionPainCrises = List.of(_painCrises);
    _addSessionTimelineEvent(
      HealthTimelineEvent(
        id: 'crisis-ended-${crisis.id}',
        occurredAt: endedAt,
        type: HealthTimelineEventType.crisis,
        title: 'Pain crisis marked as ended',
        description: 'Marked as ended for this session.',
        severity: crisis.intensity,
      ),
    );
    notifyListeners();
  }

  void addTimelineEvent(HealthTimelineEvent event) {
    _addSessionTimelineEvent(event);
    notifyListeners();
  }

  /// Adds a request only to the in-memory preview session.
  ///
  /// The call deliberately has no network, notification, or booking side
  /// effect. A later scheduling adapter can replace it after contracts are
  /// agreed with facilities and care teams.
  void addAppointmentRequest(AppointmentRequestPreview request) {
    _appointmentRequests = [
      request,
      ..._appointmentRequests.where((item) => item.id != request.id),
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    _addTimelineEvent(_timelineEventForAppointmentRequest(request));
    notifyListeners();
  }

  /// Updates only a request saved for the active app session. This has no
  /// scheduling, messaging, notification, or care-team side effect.
  void updateAppointmentRequest(AppointmentRequestPreview request) {
    final exists = _appointmentRequests.any((item) => item.id == request.id);
    if (!exists) {
      return;
    }
    _appointmentRequests = _appointmentRequests
        .map((item) => item.id == request.id ? request : item)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    _addTimelineEvent(_timelineEventForAppointmentRequest(request));
    notifyListeners();
  }

  /// Removes only a request saved for the active app session. It does not
  /// cancel a booking because this presentation layer never creates one.
  void removeAppointmentRequest(String requestId) {
    final exists = _appointmentRequests.any((item) => item.id == requestId);
    if (!exists) {
      return;
    }
    _appointmentRequests =
        _appointmentRequests.where((item) => item.id != requestId).toList();
    _timeline = _timeline.where((event) => event.id != requestId).toList();
    notifyListeners();
  }

  /// Adds a question only to the active app session. It deliberately does not
  /// create a clinical note or send a message to a care team.
  bool addCareConversationQuestion(CareConversationQuestion question) {
    if (question.question.trim().isEmpty) {
      return _showValidationError('Add a question before saving.');
    }
    _careConversationQuestions = [
      question,
      ..._careConversationQuestions.where((item) => item.id != question.id),
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    _errorMessage = null;
    notifyListeners();
    return true;
  }

  /// Updates a personal, session-only question. This has no messaging or
  /// clinical-record side effect.
  bool updateCareConversationQuestion(CareConversationQuestion question) {
    if (question.question.trim().isEmpty) {
      return _showValidationError('Add a question before saving.');
    }
    final exists =
        _careConversationQuestions.any((item) => item.id == question.id);
    if (!exists) {
      return false;
    }
    _careConversationQuestions = _careConversationQuestions
        .map((item) => item.id == question.id ? question : item)
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    _errorMessage = null;
    notifyListeners();
    return true;
  }

  /// Removes a locally prepared question from the active app session only.
  void removeCareConversationQuestion(String questionId) {
    final countBefore = _careConversationQuestions.length;
    _careConversationQuestions
        .removeWhere((question) => question.id == questionId);
    if (_careConversationQuestions.length != countBefore) {
      notifyListeners();
    }
  }

  bool logHydration(int millilitres, {DateTime? occurredAt}) {
    if (millilitres <= 0) {
      return _showValidationError('Enter an amount greater than zero.');
    }
    final time = occurredAt ?? DateTime.now();
    _hydrationTodayMl += millilitres;
    _sessionHydrationTodayMl = _hydrationTodayMl;
    _addSessionTimelineEvent(
      HealthTimelineEvent(
        id: 'hydration-${time.millisecondsSinceEpoch}',
        occurredAt: time,
        type: HealthTimelineEventType.hydration,
        title: 'Hydration logged',
        description: '$millilitres ml added to today\'s goal.',
      ),
    );
    _errorMessage = null;
    notifyListeners();
    return true;
  }

  void _addTimelineEvent(HealthTimelineEvent event) {
    _timeline = [event, ..._timeline.where((item) => item.id != event.id)]
      ..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
  }

  void _addSessionTimelineEvent(HealthTimelineEvent event) {
    _sessionTimelineEvents = [
      event,
      ..._sessionTimelineEvents.where((item) => item.id != event.id),
    ]..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));
    _addTimelineEvent(event);
  }

  HealthTimelineEvent _timelineEventForAppointmentRequest(
    AppointmentRequestPreview request,
  ) {
    return HealthTimelineEvent(
      id: request.id,
      occurredAt: request.createdAt,
      type: HealthTimelineEventType.appointment,
      title: 'Appointment request saved for this session',
      description:
          '${request.facilityName} · ${request.preferredTiming} · Saved for this session. Not sent to a care team.',
    );
  }

  HealthcareFacility? _facilityWithId(String? facilityId) {
    if (facilityId == null) {
      return null;
    }
    for (final facility in _facilities) {
      if (facility.id == facilityId) {
        return facility;
      }
    }
    return null;
  }

  bool _showValidationError(String message) {
    _errorMessage = message;
    notifyListeners();
    return false;
  }
}
