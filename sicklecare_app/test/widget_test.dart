import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sicklecare_app/data/care_ui_repository.dart';
import 'package:sicklecare_app/login.dart';
import 'package:sicklecare_app/signup.dart';
import 'package:sicklecare_app/l10n/strings.dart';
import 'package:sicklecare_app/models/doctor_profile.dart';
import 'package:sicklecare_app/models/health_tracking.dart';
import 'package:sicklecare_app/models/healthcare_facility.dart';
import 'package:sicklecare_app/providers/care_ui_provider.dart';
import 'package:sicklecare_app/screens/auth/role_selection_screen.dart';
import 'package:sicklecare_app/screens/care/appointment_request_screen.dart';
import 'package:sicklecare_app/screens/care/care_conversation_planner_screen.dart';
import 'package:sicklecare_app/screens/care/care_hub_screen.dart';
import 'package:sicklecare_app/screens/care/crisis_tracking_screen.dart';
import 'package:sicklecare_app/screens/care/education_library_screen.dart';
import 'package:sicklecare_app/screens/care/emergency_information_screen.dart';
import 'package:sicklecare_app/screens/care/health_timeline_screen.dart';
import 'package:sicklecare_app/screens/care/medication_hydration_screen.dart';
import 'package:sicklecare_app/screens/care/warrior_health_profile_screen.dart';
import 'package:sicklecare_app/screens/doctor/credential_submission_screen.dart';
import 'package:sicklecare_app/screens/doctor/doctor_dashboard_screen.dart';
import 'package:sicklecare_app/screens/doctor/doctor_profile_screen.dart';
import 'package:sicklecare_app/screens/doctor/doctor_registration_screen.dart';
import 'package:sicklecare_app/screens/doctor/doctor_schedule_screen.dart';
import 'package:sicklecare_app/screens/doctor/doctor_verification_status_screen.dart';
import 'package:sicklecare_app/screens/facilities/facilities_screen.dart';
import 'package:sicklecare_app/screens/facilities/facility_detail_screen.dart';
import 'package:sicklecare_app/theme/app_theme.dart';
import 'package:sicklecare_app/utils/auth_error_message.dart';
import 'package:firebase_auth/firebase_auth.dart';

Widget previewApp(
  Widget child, {
  CareUiProvider? provider,
  TextScaler? textScaler,
  Locale? locale,
}) {
  return ChangeNotifierProvider<CareUiProvider>.value(
    value: provider ?? CareUiProvider(),
    child: MaterialApp(
      theme: AppTheme.light(),
      locale: locale,
      supportedLocales: L10n.supportedLocales,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, routedChild) {
        final resolvedChild = routedChild ?? const SizedBox.shrink();
        if (textScaler == null) return resolvedChild;
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: textScaler),
          child: resolvedChild,
        );
      },
      home: child,
    ),
  );
}

class _ControlledCareUiRepository implements CareUiRepository {
  final requests = <Completer<CareUiData>>[];

  @override
  Future<CareUiData> load() {
    final request = Completer<CareUiData>();
    requests.add(request);
    return request.future;
  }
}

void main() {
  test('authentication errors use safe localized guidance', () {
    final french = L10n(true);
    final english = L10n(false);

    expect(
      userFriendlyAuthError(
        FirebaseAuthException(code: 'wrong-password'),
        french,
        fallback: french.loginFailed,
      ),
      french.invalidSignInCredentials,
    );
    expect(
      userFriendlyAuthError(
        FirebaseAuthException(code: 'email-already-in-use'),
        french,
        fallback: french.accountCreationFailed,
      ),
      french.accountAlreadyExists,
    );
    expect(
      userFriendlyAuthError(
        Exception('network unavailable'),
        english,
        fallback: english.loginFailed,
      ),
      english.networkError,
    );
    expect(
      userFriendlyAuthError(
        Exception('unexpected provider message'),
        french,
        fallback: french.passwordResetFailed,
      ),
      french.passwordResetFailed,
    );
  });

  testWidgets('role selection separates warrior and clinician paths',
      (tester) async {
    await tester.pumpWidget(previewApp(const RoleSelectionScreen()));

    expect(
      find.text('I am a sickle-cell warrior', skipOffstage: false),
      findsOneWidget,
    );
    expect(
      find.text('I am a healthcare professional', skipOffstage: false),
      findsOneWidget,
    );
    expect(
      find.text('Clinician onboarding is a UI preview', skipOffstage: false),
      findsNothing,
    );
  });

  testWidgets('role selection stays readable in French on a narrow phone',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      previewApp(
        const RoleSelectionScreen(),
        locale: const Locale('fr'),
        textScaler: const TextScaler.linear(1.3),
      ),
    );

    expect(find.text('Choisis ton parcours SickleCare'), findsOneWidget);
    expect(find.text('Je vis avec la drépanocytose'), findsOneWidget);
    expect(find.text('Créer mon compte'), findsOneWidget);
    expect(tester.takeException(), isNull);

    final scrollable = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.text('Créer mon profil professionnel'),
      300,
      scrollable: scrollable,
    );
    await tester.pumpAndSettle();
    expect(find.text('Créer mon profil professionnel'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Se connecter'),
      300,
      scrollable: scrollable,
    );
    await tester.pumpAndSettle();
    expect(find.text('Se connecter'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('back from role selection returns to sign in', (tester) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light(), home: const LoginScreen()),
    );

    expect(find.text('Welcome back'), findsOneWidget);
    await tester.tap(find.text('Sign up'));
    await tester.pumpAndSettle();
    expect(find.text('Choose your SickleCare path'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('role selection provides an explicit return to sign in',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light(), home: const LoginScreen()),
    );

    await tester.tap(find.text('Sign up'));
    await tester.pumpAndSettle();
    expect(find.text('Choose your SickleCare path'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Sign in'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.widgetWithText(TextButton, 'Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets(
      'warrior registration is role-specific and returns directly to sign in',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(previewApp(const LoginScreen()));

    await tester.tap(find.text('Sign up'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create warrior account'));
    await tester.pumpAndSettle();

    expect(find.byType(SignupScreen), findsOneWidget);
    expect(find.text('Warrior account'), findsOneWidget);
    expect(find.text('Genotype (optional)'), findsOneWidget);

    final scrollable = find.byType(Scrollable).first;
    final returnToSignIn = find.text('Already have an account? Sign in');
    await tester.scrollUntilVisible(
      returnToSignIn,
      300,
      scrollable: scrollable,
    );
    await tester.tap(returnToSignIn);
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('warrior registration stays usable with larger text',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      previewApp(
        const SignupScreen(),
        textScaler: TextScaler.linear(1.3),
      ),
    );
    await tester.pumpAndSettle();

    final genotype = find.byKey(const Key('warrior-signup-genotype'));
    await tester.scrollUntilVisible(
      genotype,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(genotype, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('doctor registration presents its professional form',
      (tester) async {
    await tester.pumpWidget(previewApp(const DoctorRegistrationScreen()));

    expect(find.text('Create clinician profile'), findsOneWidget);
    expect(
      find.text('Professional details', skipOffstage: false),
      findsOneWidget,
    );
  });

  testWidgets('clinician onboarding clears the setup routes on completion',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      previewApp(
        DoctorRegistrationScreen(onSubmitted: (_) async {}),
      ),
    );

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Dr. Jordan M.');
    await tester.enterText(fields.at(1), 'jordan@example.test');
    await tester.enterText(fields.at(2), '+237 600 000 000');
    await tester.enterText(fields.at(3), 'MD');
    await tester.enterText(fields.at(4), 'CM-12345');
    await tester.enterText(fields.at(5), 'Preview Hospital');
    await tester.enterText(fields.at(6), '5');

    await tester.tap(find.byType(Checkbox).first);
    await tester.tap(find.text('Create professional profile'));
    await tester.pumpAndSettle();

    expect(find.byType(DoctorDashboardScreen), findsOneWidget);
    expect(
      Navigator.of(tester.element(find.byType(DoctorDashboardScreen))).canPop(),
      isFalse,
    );
  });

  testWidgets('doctor workspace renders its initial dashboard state',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(375, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final provider = CareUiProvider(autoLoad: false)
      ..updateDoctorProfile(
        const DoctorProfile(
          id: 'test-doctor',
          fullName: 'Dr. Jordan M.',
          specialty: 'Haematology',
          qualifications: ['MD'],
          facilityName: 'Preview Hospital',
          email: 'doctor@example.test',
          phoneNumber: '+237 600 000 000',
          availabilitySummary: 'Mon–Fri',
          isAvailable: true,
          verificationStatus: DoctorVerificationStatus.pending,
          credentials: [],
        ),
      );

    await tester.pumpWidget(
      previewApp(const DoctorDashboardScreen(), provider: provider),
    );

    expect(find.text('Care workspace'), findsOneWidget);
    expect(find.textContaining('Dr. Jordan'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('2 remaining'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('2 remaining'), findsOneWidget);
    expect(find.text('Due this week'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'doctor workspace stays usable with larger text on a narrow phone',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final provider = CareUiProvider(autoLoad: false)
      ..updateDoctorProfile(
        const DoctorProfile(
          id: 'large-text-doctor',
          fullName: 'Dr. Jordan M.',
          specialty: 'Haematology',
          qualifications: ['MD'],
          facilityName: 'Preview Hospital',
          email: 'doctor@example.test',
          phoneNumber: '+237 600 000 000',
          availabilitySummary: 'Mon–Fri',
          isAvailable: true,
          verificationStatus: DoctorVerificationStatus.pending,
          credentials: [],
        ),
      );

    await tester.pumpWidget(
      previewApp(
        const DoctorDashboardScreen(),
        provider: provider,
        textScaler: TextScaler.linear(1.3),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Today’s sessions'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Today’s sessions'));
    await tester.pumpAndSettle();
    expect(find.text('Today’s sessions'), findsOneWidget);
    expect(find.text('Care-plan reviews'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('doctor workspace stays usable in French on a narrow phone',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final provider = CareUiProvider(autoLoad: false);
    await provider.load();

    await tester.pumpWidget(
      previewApp(
        const DoctorDashboardScreen(),
        provider: provider,
        locale: const Locale('fr'),
        textScaler: TextScaler.linear(1.3),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Espace de soins'), findsOneWidget);
    expect(find.text('Espace professionnel'), findsOneWidget);
    final scrollable = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.text('Ton profil professionnel est vérifié'),
      300,
      scrollable: scrollable,
    );
    expect(find.text('Ton profil professionnel est vérifié'), findsOneWidget);
    expect(find.text('Vérifié'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Accepte les consultations'),
      300,
      scrollable: scrollable,
    );
    expect(find.text('Accepte les consultations'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('En un coup d’œil'),
      300,
      scrollable: scrollable,
    );
    expect(find.text('En un coup d’œil'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Planning d’aujourd’hui'),
      300,
      scrollable: scrollable,
    );
    expect(find.text('Consultations du jour'), findsOneWidget);
    expect(find.text('Planning d’aujourd’hui'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Répertoire de soins'),
      300,
      scrollable: scrollable,
    );
    expect(find.text('Répertoire de soins'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('doctor workspace opens the care directory', (tester) async {
    final provider = CareUiProvider(autoLoad: false);
    await provider.load();

    await tester.pumpWidget(
      previewApp(const DoctorDashboardScreen(), provider: provider),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Browse care facilities'),
      350,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Browse care facilities'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Find care'), findsOneWidget);
    expect(find.text('SickleCare General Hospital'), findsOneWidget);
    await tester.tap(find.text('SickleCare General Hospital').first);
    await tester.pumpAndSettle();

    expect(find.byType(FacilityDetailScreen), findsOneWidget);
    final callFacility = find.text('Call facility');
    await tester.scrollUntilVisible(
      callFacility,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(callFacility, findsOneWidget);
    expect(find.text('Get directions'), findsOneWidget);
    expect(
      find.byKey(const Key('facility-request-appointment')),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('doctor dashboard opens an interactive schedule', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final provider = CareUiProvider(autoLoad: false);

    await tester.pumpWidget(
      previewApp(
        const DoctorDashboardScreen(),
        provider: provider,
        textScaler: TextScaler.linear(1.3),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Today’s sessions'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Today’s sessions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Today’s sessions'));
    await tester.pumpAndSettle();

    expect(find.byType(DoctorScheduleScreen), findsOneWidget);
    await tester.tap(find.text('Thu'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('No sessions on this day'),
      300,
      scrollable: find
          .descendant(
            of: find.byKey(const Key('doctor-schedule-list')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.text('No sessions on this day'), findsOneWidget);

    await tester.fling(
      find.byKey(const Key('doctor-schedule-list')),
      const Offset(0, 1000),
      1000,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mon'));
    await tester.pumpAndSettle();
    final newConsultation = find.text('New consultation');
    await tester.fling(
      find.byKey(const Key('doctor-schedule-list')),
      const Offset(0, -320),
      1000,
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(newConsultation);
    expect(newConsultation, findsOneWidget);
    await tester.tap(newConsultation);
    await tester.pumpAndSettle();
    expect(find.text('Mark session complete'), findsOneWidget);
    await tester.tap(find.text('Mark session complete'));
    await tester.pumpAndSettle();

    expect(find.text('Complete'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('doctor schedule stays usable in French on a narrow phone',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      previewApp(
        const DoctorScheduleScreen(),
        locale: const Locale('fr'),
        textScaler: const TextScaler.linear(1.3),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Planning'), findsOneWidget);
    final scheduleScrollable = find.descendant(
      of: find.byKey(const Key('doctor-schedule-list')),
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(
      find.text('Nouvelle consultation'),
      300,
      scrollable: scheduleScrollable.first,
    );
    expect(find.text('Nouvelle consultation'), findsOneWidget);
    await tester.fling(
      find.byKey(const Key('doctor-schedule-list')),
      const Offset(0, 1000),
      1000,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Jeu'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Aucune session ce jour-là'),
      300,
      scrollable: scheduleScrollable.first,
    );
    expect(find.text('Aucune session ce jour-là'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('care directory updates from loading and retry states',
      (tester) async {
    final repository = _ControlledCareUiRepository();
    final provider = CareUiProvider(repository: repository, autoLoad: false);
    final firstLoad = provider.load();
    await tester.pump();

    await tester.pumpWidget(
      previewApp(const DoctorDashboardScreen(), provider: provider),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Browse care facilities'),
      350,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Browse care facilities'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Finding care near you…'), findsOneWidget);
    expect(repository.requests, hasLength(1));

    repository.requests.first.completeError(StateError('Preview failure'));
    await firstLoad;
    await tester.pumpAndSettle();
    expect(find.text('Facilities are unavailable'), findsOneWidget);

    await tester.tap(find.text('Try again'));
    await tester.pump();
    expect(find.text('Finding care near you…'), findsOneWidget);
    expect(repository.requests, hasLength(2));

    repository.requests[1].complete(await const MockCareUiRepository().load());
    await tester.pumpAndSettle();
    expect(find.text('SickleCare General Hospital'), findsOneWidget);
  });

  testWidgets('care hub exposes the new warrior health tools', (tester) async {
    await tester.pumpWidget(previewApp(const CareHubScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Health profile', skipOffstage: false), findsOneWidget);
    expect(
      find.text('Pain & symptom tracker', skipOffstage: false),
      findsOneWidget,
    );
    expect(
      find.text('Medicines & hydration', skipOffstage: false),
      findsOneWidget,
    );
    final scrollable = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.text('Appointments'),
      300,
      scrollable: scrollable,
    );
    expect(find.text('Appointments'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Learning & support'),
      300,
      scrollable: scrollable,
    );
    expect(find.text('Learning & support'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Emergency information'),
      300,
      scrollable: scrollable,
    );
    expect(
      find.text('Emergency information'),
      findsOneWidget,
    );
  });

  testWidgets('care hub presents its core warrior navigation in French',
      (tester) async {
    final provider = CareUiProvider(autoLoad: false);
    await provider.load();
    await tester.pumpWidget(
      previewApp(
        const CareHubScreen(),
        provider: provider,
        locale: const Locale('fr'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Mes soins'), findsOneWidget);
    expect(find.text('Profil de santé', skipOffstage: false), findsOneWidget);
    final scrollable = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.text('Rendez-vous'),
      300,
      scrollable: scrollable,
    );
    expect(find.text('Rendez-vous'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Urgence et soutien'),
      300,
      scrollable: scrollable,
    );
    expect(find.text('Urgence et soutien'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('learning library keeps topics local and ready for review',
      (tester) async {
    await tester.pumpWidget(previewApp(const EducationLibraryScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Learning library'), findsOneWidget);
    expect(find.text('Prepare for a visit'), findsOneWidget);

    await tester.tap(find.byKey(const Key('learning-category-visit')));
    await tester.pumpAndSettle();
    expect(find.text('Everyday check-ins', skipOffstage: false), findsNothing);

    final visitTopic = find.byKey(const Key('learning-topic-visit-prep'));
    await tester.scrollUntilVisible(
      visitTopic,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(visitTopic);
    await tester.pumpAndSettle();
    await tester.tap(visitTopic);
    await tester.pumpAndSettle();
    expect(find.text('What you can prepare'), findsOneWidget);
    expect(find.text('Editorial review required'), findsOneWidget);
    expect(
      find.byKey(const Key('learning-open-question-planner')),
      findsOneWidget,
    );

    final markRead = find.byKey(const Key('learning-topic-read-visit-prep'));
    await tester.ensureVisible(markRead);
    await tester.pumpAndSettle();
    await tester.tap(markRead);
    await tester.pumpAndSettle();
    expect(
      find.text('Marked as reviewed.'),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.text('Sources & review'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Sources & review'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('appointment preparation opens the private visit planner',
      (tester) async {
    final provider = CareUiProvider(autoLoad: false);
    await provider.load();
    await tester.pumpWidget(
      previewApp(const AppointmentRequestScreen(), provider: provider),
    );
    await tester.pumpAndSettle();

    final openPlanner =
        find.byKey(const Key('appointment-open-question-planner'));
    await tester.scrollUntilVisible(
      openPlanner,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(openPlanner);
    await tester.pumpAndSettle();

    expect(find.byType(CareConversationPlannerScreen), findsOneWidget);
    expect(find.text('Visit planner'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'visit planner manages private questions without care side effects',
      (tester) async {
    final provider = CareUiProvider(autoLoad: false);
    await provider.load();
    final timelineCountBefore = provider.timeline.length;
    await tester.pumpWidget(
      previewApp(
        const CareConversationPlannerScreen(),
        provider: provider,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No questions saved yet'), findsOneWidget);
    final emptyAdd = find.byKey(const Key('care-question-empty-add'));
    await tester.ensureVisible(emptyAdd);
    await tester.pumpAndSettle();
    await tester.tap(emptyAdd);
    await tester.pumpAndSettle();
    final submit = find.byKey(const Key('care-question-submit'));
    expect(submit, findsOneWidget);
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pump();
    expect(find.text('Add a question before saving.'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('care-question-field')),
      'Which changes should I discuss at my next visit?',
    );
    await tester.enterText(
      find.byKey(const Key('care-question-context')),
      'Keep this on my personal list.',
    );
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(provider.careConversationQuestions, hasLength(1));
    expect(provider.appointmentRequests, isEmpty);
    expect(provider.timeline, hasLength(timelineCountBefore));
    expect(
      find.text('Which changes should I discuss at my next visit?'),
      findsOneWidget,
    );
    final questionId = provider.careConversationQuestions.single.id;

    await tester.tap(find.byKey(Key('care-question-actions-$questionId')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key('care-question-edit-$questionId')));
    await tester.pumpAndSettle();
    expect(find.text('Edit question'), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('care-question-field')),
      'What should I ask at my next visit?',
    );
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('What should I ask at my next visit?'), findsOneWidget);

    await tester.tap(find.byKey(Key('care-question-actions-$questionId')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key('care-question-remove-$questionId')));
    await tester.pumpAndSettle();
    expect(find.text('Remove this question?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('care-question-remove-confirm')));
    await tester.pumpAndSettle();

    expect(provider.careConversationQuestions, isEmpty);
    expect(provider.appointmentRequests, isEmpty);
    expect(provider.timeline, hasLength(timelineCountBefore));
    expect(find.text('No questions saved yet'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('appointment requests can be edited and removed locally',
      (tester) async {
    final provider = CareUiProvider(autoLoad: false);
    await provider.load();
    await tester.pumpWidget(
      previewApp(const AppointmentRequestScreen(), provider: provider),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('No appointment requests yet'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('No appointment requests yet'), findsOneWidget);

    await tester.tap(find.byKey(const Key('appointment-request-cta')));
    await tester.pumpAndSettle();
    final submit = find.byKey(const Key('appointment-request-submit'));
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('Choose a facility.'), findsOneWidget);
    expect(find.text('Choose a care team.'), findsOneWidget);
    expect(find.text('Choose a preferred timing.'), findsOneWidget);

    final facility = find.byKey(const Key('appointment-facility-select'));
    await tester.ensureVisible(facility);
    await tester.tap(facility);
    await tester.pumpAndSettle();
    await tester.tap(find.text('SickleCare General Hospital').last);
    await tester.pumpAndSettle();

    final team = find.byKey(const Key('appointment-team-select'));
    await tester.ensureVisible(team);
    await tester.tap(team);
    await tester.pumpAndSettle();
    await tester.tap(
      find.text('Care team · next available').last,
    );
    await tester.pumpAndSettle();

    final timing = find.byKey(const Key('appointment-timing-next-available'));
    await tester.ensureVisible(timing);
    await tester.tap(timing);
    await tester.pumpAndSettle();
    final note = find.byKey(const Key('appointment-note-field'));
    await tester.ensureVisible(note);
    await tester.enterText(note, 'Discuss next care visit');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(find.text('Saved'), findsOneWidget);
    expect(find.text('Discuss next care visit'), findsOneWidget);
    expect(
      find.text('Appointment request saved for this session.'),
      findsOneWidget,
    );
    expect(
      provider.timeline.any(
        (event) => event.type == HealthTimelineEventType.appointment,
      ),
      isTrue,
    );
    expect(provider.appointmentRequests, hasLength(1));
    final requestId = provider.appointmentRequests.single.id;

    final editRequest = find.byKey(Key('appointment-edit-$requestId'));
    await tester.ensureVisible(editRequest);
    await tester.tap(editRequest);
    await tester.pumpAndSettle();
    expect(find.text('Edit saved request'), findsOneWidget);

    await tester.tap(find.byKey(const Key('appointment-facility-select')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('SickleCare Community Clinic').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('appointment-team-select')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Haematology team').last);
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const Key('appointment-timing-next-week')),
    );
    final editedNote = find.byKey(const Key('appointment-note-field'));
    await tester.ensureVisible(editedNote);
    await tester.enterText(editedNote, 'Bring recent pain notes');
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();

    expect(find.text('SickleCare Community Clinic'), findsOneWidget);
    expect(find.text('Haematology team'), findsOneWidget);
    expect(find.text('Next week'), findsOneWidget);
    expect(find.text('Bring recent pain notes'), findsOneWidget);
    expect(
      provider.timeline.where((event) => event.id == requestId),
      hasLength(1),
    );

    // Rebuilding the route simulates returning to Appointments from another
    // warrior tool. The saved request belongs to the active session, not the
    // particular page instance.
    await tester.pumpWidget(
      previewApp(const AppointmentRequestScreen(), provider: provider),
    );
    await tester.pumpAndSettle();
    expect(find.text('Bring recent pain notes'), findsOneWidget);
    expect(provider.appointmentRequests, hasLength(1));

    final removeRequest = find.byKey(Key('appointment-remove-$requestId'));
    await tester.ensureVisible(removeRequest);
    await tester.tap(removeRequest);
    await tester.pumpAndSettle();
    expect(find.text('Remove saved request?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('appointment-remove-confirm')));
    await tester.pumpAndSettle();
    expect(provider.appointmentRequests, isEmpty);
    expect(provider.timeline.where((event) => event.id == requestId), isEmpty);
    expect(find.text('No appointment requests yet'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'appointment request stays usable with larger text on a narrow phone',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final provider = CareUiProvider(autoLoad: false);
    await provider.load();
    await tester.pumpWidget(
      previewApp(
        const AppointmentRequestScreen(),
        provider: provider,
        textScaler: TextScaler.linear(1.3),
      ),
    );
    await tester.pumpAndSettle();

    final request = find.byKey(const Key('appointment-request-cta'));
    await tester.scrollUntilVisible(
      request,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(request);
    await tester.pumpAndSettle();
    expect(request, findsOneWidget);
    await tester.tap(request);
    await tester.pumpAndSettle();
    expect(find.text('Preferred facility'), findsOneWidget);
    final submit = find.byKey(const Key('appointment-request-submit'));
    await tester.ensureVisible(submit);
    expect(submit, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'saved appointment actions stay usable in French on a narrow phone',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final provider = CareUiProvider(autoLoad: false);
    await provider.load();
    const requestId = 'appointment-french-actions';
    provider.addAppointmentRequest(
      AppointmentRequestPreview(
        id: requestId,
        facilityName: 'Hôpital général SickleCare',
        careTeamName: 'Équipe d’hématologie',
        preferredTiming: 'Dès que possible',
        note: 'Préparer des questions pour la consultation.',
        createdAt: DateTime(2026, 12, 4, 9),
      ),
    );

    await tester.pumpWidget(
      previewApp(
        const AppointmentRequestScreen(),
        provider: provider,
        locale: const Locale('fr'),
        textScaler: TextScaler.linear(1.3),
      ),
    );
    await tester.pumpAndSettle();

    final edit = find.byKey(Key('appointment-edit-$requestId'));
    await tester.fling(
      find.byKey(const Key('appointment-request-list')),
      const Offset(0, -1000),
      1000,
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(edit);
    await tester.tap(edit);
    await tester.pumpAndSettle();
    expect(find.text('Modifier la demande enregistrée'), findsOneWidget);
    final save = find.text('Enregistrer les modifications');
    await tester.ensureVisible(save);
    expect(save, findsOneWidget);

    await tester.tap(save);
    await tester.pumpAndSettle();
    final remove = find.byKey(Key('appointment-remove-$requestId'));
    await tester.ensureVisible(remove);
    await tester.tap(remove);
    await tester.pumpAndSettle();
    expect(find.text('Retirer la demande enregistrée ?'), findsOneWidget);
    expect(
      find.textContaining('n’annule pas de rendez-vous'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('visit planner stays usable in French on a narrow phone',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final provider = CareUiProvider(autoLoad: false);
    await provider.load();
    await tester.pumpWidget(
      previewApp(
        const CareConversationPlannerScreen(),
        provider: provider,
        locale: const Locale('fr'),
        textScaler: TextScaler.linear(1.3),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Préparer une visite'), findsOneWidget);
    final emptyAdd = find.byKey(const Key('care-question-empty-add'));
    await tester.scrollUntilVisible(
      emptyAdd,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    final emptyState = find.text('Aucune question enregistrée');
    expect(emptyState, findsOneWidget);
    await tester.ensureVisible(emptyAdd);
    await tester.pumpAndSettle();
    await tester.tap(emptyAdd);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('care-question-submit')), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('care-question-field')),
      'Que dois-je préparer pour ma prochaine visite ?',
    );
    final submit = find.byKey(const Key('care-question-submit'));
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(find.text('Liste personnelle · non envoyée'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'learning library stays usable with larger text on a narrow phone',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      previewApp(
        const EducationLibraryScreen(),
        textScaler: TextScaler.linear(1.3),
      ),
    );
    await tester.pumpAndSettle();

    final sources = find.text('Sources & review');
    await tester.scrollUntilVisible(
      sources,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(sources, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'warrior health profile stays usable with larger text on a narrow phone',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final provider = CareUiProvider(autoLoad: false);
    await provider.load();

    await tester.pumpWidget(
      previewApp(
        WarriorHealthProfileScreen(profile: provider.warriorProfile!),
        provider: provider,
        textScaler: TextScaler.linear(1.3),
      ),
    );
    await tester.pumpAndSettle();

    final scrollable = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.text('Safety notes'),
      300,
      scrollable: scrollable,
    );
    expect(find.text('Known triggers (comma-separated)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('warrior health profile stays usable in French on a narrow phone',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final provider = CareUiProvider(autoLoad: false);
    await provider.load();

    await tester.pumpWidget(
      previewApp(
        WarriorHealthProfileScreen(profile: provider.warriorProfile!),
        provider: provider,
        locale: const Locale('fr'),
        textScaler: TextScaler.linear(1.3),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Profil de santé'), findsOneWidget);
    expect(
      find.text('Informations essentielles', skipOffstage: false),
      findsOneWidget,
    );

    final safetyNotes = find.text('Notes de sécurité');
    await tester.scrollUntilVisible(
      safetyNotes,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.text('Facteurs déclenchants connus (séparés par des virgules)'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'medication and hydration stays usable with larger text on a narrow phone',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final provider = CareUiProvider(autoLoad: false);
    await provider.load();

    await tester.pumpWidget(
      previewApp(
        const MedicationHydrationScreen(),
        provider: provider,
        textScaler: TextScaler.linear(1.3),
      ),
    );
    await tester.pumpAndSettle();

    final hydrationInterval =
        find.byKey(const Key('hydration-reminder-interval'));
    await tester.scrollUntilVisible(
      hydrationInterval,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(hydrationInterval, findsOneWidget);

    final medicationName = provider.activeMedications.first.name;
    final medicationCard = find.text(medicationName);
    await tester.scrollUntilVisible(
      medicationCard,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(medicationCard, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('medication dose statuses appear in medication history',
      (tester) async {
    final provider = CareUiProvider(autoLoad: false);
    await provider.load();
    final medicationName = provider.activeMedications.first.name;

    await tester.pumpWidget(
      previewApp(
        const MedicationHydrationScreen(),
        provider: provider,
      ),
    );
    await tester.pumpAndSettle();

    final skippedButton = find.byKey(
      Key('medication-dose-${provider.activeMedications.first.id}-skipped'),
    );
    await tester.scrollUntilVisible(
      skippedButton,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(skippedButton);
    await tester.pump();

    expect(
      provider.timeline.any(
        (event) => event.title == '$medicationName marked as skipped',
      ),
      isTrue,
    );
    expect(find.text('Skipped recorded.'), findsOneWidget);

    final historyButton = find.byKey(
      Key('medication-history-${provider.activeMedications.first.id}'),
    );
    await tester.scrollUntilVisible(
      historyButton,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(historyButton);
    await tester.pumpAndSettle();

    expect(find.byType(HealthTimelineScreen), findsOneWidget);
    expect(find.text('$medicationName marked as skipped'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('hydration reminder can be paused and reconfigured locally',
      (tester) async {
    final provider = CareUiProvider(autoLoad: false);
    await provider.load();

    await tester.pumpWidget(
      previewApp(
        const MedicationHydrationScreen(),
        provider: provider,
      ),
    );
    await tester.pumpAndSettle();

    final reminderSwitch = find.byKey(const Key('hydration-reminder-switch'));
    expect(find.text('Every 2 hours for this session'), findsOneWidget);
    await tester.tap(reminderSwitch);
    await tester.pumpAndSettle();

    expect(provider.hydrationReminderEnabled, isFalse);
    expect(find.text('Reminders paused'), findsOneWidget);

    await tester.tap(reminderSwitch);
    await tester.pumpAndSettle();
    final intervalButton = find.byKey(const Key('hydration-reminder-interval'));
    await tester.ensureVisible(intervalButton);
    await tester.pumpAndSettle();
    await tester.tap(intervalButton);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('hydration-reminder-3h')));
    await tester.pumpAndSettle();

    expect(provider.hydrationReminderIntervalHours, 3);
    expect(find.text('Every 3 hours for this session'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'medication and hydration stay usable in French on a narrow phone',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final provider = CareUiProvider(autoLoad: false);
    await provider.load();

    await tester.pumpWidget(
      previewApp(
        const MedicationHydrationScreen(),
        provider: provider,
        locale: const Locale('fr'),
        textScaler: TextScaler.linear(1.3),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Médicaments et hydratation'), findsOneWidget);
    expect(find.text('Hydratation du jour'), findsOneWidget);

    final reminderSwitch = find.byKey(const Key('hydration-reminder-switch'));
    await tester.dragUntilVisible(
      reminderSwitch,
      find.byType(Scrollable).first,
      const Offset(0, -300),
    );
    await tester.ensureVisible(reminderSwitch);
    await tester.pumpAndSettle();
    expect(
      find.text('Toutes les 2 heures pour cette session'),
      findsOneWidget,
    );
    await tester.tap(reminderSwitch);
    await tester.pumpAndSettle();
    expect(find.text('Rappels en pause'), findsOneWidget);

    await tester.tap(reminderSwitch);
    await tester.pumpAndSettle();
    final intervalButton = find.byKey(const Key('hydration-reminder-interval'));
    await tester.ensureVisible(intervalButton);
    await tester.tap(intervalButton);
    await tester.pumpAndSettle();
    expect(
      find.text('Programmation du rappel d’hydratation'),
      findsOneWidget,
    );
    final threeHours = find.byKey(const Key('hydration-reminder-3h'));
    await tester.ensureVisible(threeHours);
    await tester.pumpAndSettle();
    await tester.tap(threeHours);
    await tester.pumpAndSettle();
    expect(
      find.text('Toutes les 3 heures pour cette session'),
      findsOneWidget,
    );

    final skippedButton = find.byKey(
      Key('medication-dose-${provider.activeMedications.first.id}-skipped'),
    );
    await tester.dragUntilVisible(
      skippedButton,
      find.byType(Scrollable).first,
      const Offset(0, -300),
    );
    await tester.ensureVisible(skippedButton);
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: skippedButton, matching: find.text('Ignorée')),
      findsOneWidget,
    );
    await tester.tap(skippedButton);
    await tester.pump(const Duration(milliseconds: 250));
    expect(
      provider.timeline.any(
        (event) =>
            event.title ==
            '${provider.activeMedications.first.name} marked as skipped',
      ),
      isTrue,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'professional profile stays usable with larger text on a narrow phone',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final provider = CareUiProvider(autoLoad: false);
    await provider.load();
    final profile = provider.doctorProfile!;

    await tester.pumpWidget(
      previewApp(
        DoctorProfessionalProfileScreen(
          fullName: profile.fullName,
          specialty: profile.specialty,
          facilityName: profile.facilityName,
          verificationStatus: profile.verificationStatus,
          profile: profile,
        ),
        provider: provider,
        textScaler: TextScaler.linear(1.3),
      ),
    );
    await tester.pumpAndSettle();

    final scrollable = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.text('Qualifications (comma-separated)'),
      300,
      scrollable: scrollable,
    );
    expect(find.text('Qualifications (comma-separated)'), findsOneWidget);
    expect(
      find.text('MD, Clinical Haematology Fellowship'),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.text('Availability & contact'),
      300,
      scrollable: scrollable,
    );
    expect(find.text('Professional email'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('professional profile saves preview qualifications',
      (tester) async {
    final provider = CareUiProvider(autoLoad: false);
    await provider.load();
    final profile = provider.doctorProfile!;

    await tester.pumpWidget(
      previewApp(
        DoctorProfessionalProfileScreen(
          fullName: profile.fullName,
          specialty: profile.specialty,
          facilityName: profile.facilityName,
          verificationStatus: profile.verificationStatus,
          profile: profile,
        ),
        provider: provider,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(TextButton, 'Edit'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextButton, 'Save'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(2), 'MD, MPH');
    await tester.tap(find.widgetWithText(TextButton, 'Save'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    expect(provider.doctorProfile!.qualifications, ['MD', 'MPH']);
    expect(find.text('MD, MPH'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('facility discovery renders mock facility records',
      (tester) async {
    final data = await const MockCareUiRepository().load();

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: FacilitiesScreen(facilities: data.facilities),
      ),
    );

    expect(
      find.text('SickleCare General Hospital', skipOffstage: false),
      findsOneWidget,
    );
    expect(
      find.text('SickleCare Community Clinic', skipOffstage: false),
      findsOneWidget,
    );
    expect(
      find.text('Not verified in SickleCare', skipOffstage: false),
      findsWidgets,
    );
  });

  testWidgets(
      'facility map preview follows filters and opens a selected facility',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final data = await const MockCareUiRepository().load();

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(1.3)),
          child: child ?? const SizedBox.shrink(),
        ),
        home: FacilitiesScreen(facilities: data.facilities),
      ),
    );
    await tester.pumpAndSettle();

    final openMap = find.byKey(const Key('open-facility-map-preview'));
    await tester.scrollUntilVisible(
      openMap,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(openMap);
    await tester.pumpAndSettle();

    expect(find.text('Facility map'), findsOneWidget);
    expect(find.text('3 places from the current results'), findsOneWidget);
    final clinicPin =
        find.byKey(const Key('facility-map-pin-mock-facility-bonaberi-clinic'));
    await tester.ensureVisible(clinicPin);
    await tester.tap(clinicPin);
    await tester.pumpAndSettle();
    final openDetails = find.byKey(const Key('map-preview-open-details'));
    await tester.ensureVisible(openDetails);
    expect(find.text('SickleCare Community Clinic'), findsWidgets);
    await tester.tap(openDetails);
    await tester.pumpAndSettle();
    expect(find.byType(FacilityDetailScreen), findsOneWidget);
    expect(find.text('SickleCare Community Clinic'), findsWidgets);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.fling(
      find.byKey(const Key('facilities-list')),
      const Offset(0, 1000),
      1000,
    );
    await tester.pumpAndSettle();
    final emergencyFilter = find.widgetWithText(FilterChip, 'Emergency care');
    await tester.tap(emergencyFilter);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      openMap,
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(openMap);
    await tester.pumpAndSettle();

    expect(find.text('1 place from the current results'), findsOneWidget);
    expect(
      find.byKey(
          const Key('facility-map-pin-mock-facility-community-hospital')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('facility-map-pin-mock-facility-bonaberi-clinic')),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'facility directory and map preview stay usable in French on a narrow phone',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final data = await const MockCareUiRepository().load();

    await tester.pumpWidget(
      previewApp(
        FacilitiesScreen(facilities: data.facilities),
        provider: CareUiProvider(autoLoad: false),
        locale: const Locale('fr'),
        textScaler: TextScaler.linear(1.3),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Trouver des soins'), findsOneWidget);
    expect(find.text('Établissements proches'), findsOneWidget);
    expect(find.text('Ouvert signalé'), findsWidgets);
    expect(find.text('Non vérifiée dans SickleCare'), findsWidgets);

    final openMap = find.byKey(const Key('open-facility-map-preview'));
    await tester.scrollUntilVisible(
      openMap,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(openMap);
    await tester.pumpAndSettle();

    expect(
      find.text('Carte des établissements'),
      findsOneWidget,
    );
    expect(
      find.text('3 établissements parmi les résultats actuels'),
      findsOneWidget,
    );
    expect(
      find.textContaining('carte abstraite'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('facility detail stays usable on a narrow screen',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final data = await const MockCareUiRepository().load();

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('fr'),
        supportedLocales: L10n.supportedLocales,
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(1.3)),
          child: child ?? const SizedBox.shrink(),
        ),
        home: FacilityDetailScreen(facility: data.facilities.first),
      ),
    );

    expect(find.text('SickleCare General Hospital'), findsWidgets);
    expect(
      find.text('Services signalés', skipOffstage: false),
      findsOneWidget,
    );
    expect(
      find.text('Contact et horaires', skipOffstage: false),
      findsOneWidget,
    );

    final prepareRequest =
        find.byKey(const Key('facility-request-appointment'));
    await tester.scrollUntilVisible(
      prepareRequest,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(prepareRequest, findsOneWidget);
    expect(find.text('Préparer une demande'), findsOneWidget);

    final reportInformation =
        find.byKey(const Key('facility-report-information'));
    await tester.ensureVisible(reportInformation);
    await tester.pumpAndSettle();
    expect(reportInformation, findsOneWidget);
    expect(find.text('Non vérifiée dans SickleCare'), findsOneWidget);
    expect(find.textContaining('Date indisponible'), findsOneWidget);
    await tester.tap(reportInformation);
    await tester.pumpAndSettle();
    expect(
      find.text('Signaler un problème avec cette fiche'),
      findsOneWidget,
    );

    final addressCategory = find.byKey(const Key('facility-report-address'));
    await tester.ensureVisible(addressCategory);
    await tester.pumpAndSettle();
    await tester.tap(addressCategory);
    final saveReport = find.byKey(const Key('facility-report-submit'));
    await tester.scrollUntilVisible(
      saveReport,
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(saveReport);
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Ton signalement a été enregistré dans cette session de l’application et n’a pas été envoyé à l’équipe de l’annuaire.',
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('facility detail validates and saves a local directory report',
      (tester) async {
    final provider = CareUiProvider(autoLoad: false);
    await provider.load();
    final facility = provider.facilities.first;
    await tester.pumpWidget(
      previewApp(
        FacilityDetailScreen(facility: facility),
        provider: provider,
      ),
    );
    await tester.pumpAndSettle();

    final reportInformation =
        find.byKey(const Key('facility-report-information'));
    await tester.ensureVisible(reportInformation);
    await tester.pumpAndSettle();
    await tester.tap(reportInformation);
    await tester.pumpAndSettle();

    expect(
      find.text('Report an issue with this listing'),
      findsOneWidget,
    );
    final saveReport = find.byKey(const Key('facility-report-submit'));
    await tester.scrollUntilVisible(
      saveReport,
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(saveReport);
    await tester.pump();
    expect(find.text('Choose what needs correction.'), findsOneWidget);

    await tester.tap(find.byKey(const Key('facility-report-address')));
    await tester.enterText(
      find.byKey(const Key('facility-report-note')),
      'The phone number is out of date.',
    );
    await tester.tap(saveReport);
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Your report was saved in this app session and was not sent to the directory team.',
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('facility detail preselects a local appointment request',
      (tester) async {
    final provider = CareUiProvider(autoLoad: false);
    await provider.load();
    final facility = provider.facilities.first;
    await tester.pumpWidget(
      previewApp(
        FacilityDetailScreen(facility: facility),
        provider: provider,
      ),
    );
    await tester.pumpAndSettle();

    final prepareRequest =
        find.byKey(const Key('facility-request-appointment'));
    await tester.scrollUntilVisible(
      prepareRequest,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(prepareRequest);
    await tester.pumpAndSettle();
    await tester.tap(prepareRequest);
    await tester.pumpAndSettle();

    expect(find.byType(AppointmentRequestScreen), findsOneWidget);
    await tester.tap(find.byKey(const Key('appointment-request-cta')));
    await tester.pumpAndSettle();
    expect(find.text('Preferred facility'), findsOneWidget);
    expect(find.text(facility.name), findsOneWidget);

    final submit = find.byKey(const Key('appointment-request-submit'));
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('Choose a facility.'), findsNothing);
    expect(find.text('Choose a care team.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('verification and emergency states present safety guidance',
      (tester) async {
    await tester.pumpWidget(
      previewApp(
        const DoctorVerificationStatusScreen(
          status: DoctorVerificationStatus.pending,
        ),
        provider: CareUiProvider(autoLoad: false),
      ),
    );
    expect(find.text('Professional verification'), findsOneWidget);
    expect(find.text('Awaiting review', skipOffstage: false), findsOneWidget);

    final provider = CareUiProvider(autoLoad: false);
    await provider.load();
    await tester.pumpWidget(
      previewApp(const EmergencyInformationScreen(), provider: provider),
    );
    expect(find.text('Emergency information'), findsOneWidget);
    expect(find.text('Emergency card', skipOffstage: false), findsOneWidget);
  });

  testWidgets(
      'emergency information and care directory stay usable in French on a narrow phone',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final provider = CareUiProvider(autoLoad: false);
    await provider.load();

    await tester.pumpWidget(
      previewApp(
        const EmergencyInformationScreen(),
        provider: provider,
        locale: const Locale('fr'),
        textScaler: TextScaler.linear(1.3),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Informations d’urgence'), findsOneWidget);
    expect(find.text('Carte d’urgence', skipOffstage: false), findsOneWidget);

    final directoryButton = find.widgetWithText(
      OutlinedButton,
      'Trouver des soins pouvant gérer une urgence',
    );
    await tester.dragUntilVisible(
      directoryButton,
      find.byKey(const Key('emergency-information-list')),
      const Offset(0, -300),
    );
    await tester.ensureVisible(directoryButton);
    await tester.pumpAndSettle();
    await tester.tap(directoryButton);
    await tester.pumpAndSettle();

    expect(find.byType(FacilitiesScreen), findsOneWidget);
    expect(find.text('Trouver des soins'), findsOneWidget);
    expect(find.text('Soins à proximité de'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'credential submission stays usable with larger text on a narrow phone',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final provider = CareUiProvider(autoLoad: false);
    await provider.load();

    await tester.pumpWidget(
      previewApp(
        const CredentialSubmissionScreen(
          verificationStatus: DoctorVerificationStatus.pending,
        ),
        provider: provider,
        textScaler: TextScaler.linear(1.3),
      ),
    );
    await tester.pumpAndSettle();

    final attachDocument =
        find.widgetWithText(OutlinedButton, 'Attach a document');
    await tester.dragUntilVisible(
      attachDocument,
      find.byType(Scrollable).first,
      const Offset(0, -300),
    );
    await tester.ensureVisible(attachDocument);
    await tester.pumpAndSettle();
    expect(find.text('Reference number (optional)'), findsOneWidget);
    await tester.tap(attachDocument);
    await tester.pumpAndSettle();
    expect(find.text('Choose a document'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('credential submission stays usable in French on a narrow phone',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final provider = CareUiProvider(autoLoad: false);
    await provider.load();

    await tester.pumpWidget(
      previewApp(
        const CredentialSubmissionScreen(
          verificationStatus: DoctorVerificationStatus.pending,
        ),
        provider: provider,
        locale: const Locale('fr'),
        textScaler: const TextScaler.linear(1.3),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Envoyer des justificatifs'), findsOneWidget);
    final attachDocument =
        find.widgetWithText(OutlinedButton, 'Joindre un document');
    await tester.dragUntilVisible(
      attachDocument,
      find.byType(Scrollable).first,
      const Offset(0, -300),
    );
    await tester.ensureVisible(attachDocument);
    await tester.pumpAndSettle();
    expect(find.text('Numéro de référence (facultatif)'), findsOneWidget);
    await tester.tap(attachDocument);
    await tester.pumpAndSettle();
    expect(find.text('Choisir un document'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('verification opens the local credential submission flow',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final provider = CareUiProvider(autoLoad: false);
    await provider.load();
    provider.updateDoctorProfile(
      provider.doctorProfile!.copyWith(
        verificationStatus: DoctorVerificationStatus.pending,
        credentials: const [],
      ),
    );

    await tester.pumpWidget(
      previewApp(
        const DoctorVerificationStatusScreen(
          status: DoctorVerificationStatus.pending,
        ),
        provider: provider,
      ),
    );
    await tester.pumpAndSettle();

    final addCredentials = find.widgetWithText(FilledButton, 'Add credentials');
    await tester.scrollUntilVisible(
      addCredentials,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(addCredentials);
    await tester.pumpAndSettle();
    expect(find.text('Submit credentials'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Issuing organisation'),
      'Preview Medical Council',
    );
    final attachDocument =
        find.widgetWithText(OutlinedButton, 'Attach a document');
    await tester.ensureVisible(attachDocument);
    await tester.tap(attachDocument);
    await tester.pumpAndSettle();
    await tester.tap(find.text('medical_licence.pdf'));
    await tester.pumpAndSettle();
    await tester
        .ensureVisible(find.widgetWithText(FilledButton, 'Add for review'));
    await tester.tap(find.widgetWithText(FilledButton, 'Add for review'));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();

    expect(provider.doctorProfile!.credentials, hasLength(1));
    expect(find.text('Professional verification'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('emergency information opens prefiltered emergency care',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final provider = CareUiProvider(autoLoad: false);
    await provider.load();

    await tester.pumpWidget(
      previewApp(
        const EmergencyInformationScreen(),
        provider: provider,
        textScaler: TextScaler.linear(1.3),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.drag(
      find.byKey(const Key('emergency-information-list')),
      const Offset(0, -700),
    );
    await tester.pumpAndSettle();
    final findEmergencyCareButton = find.widgetWithText(
      OutlinedButton,
      'Find emergency-capable care',
    );
    await tester.ensureVisible(findEmergencyCareButton);
    await tester.pumpAndSettle();
    await tester.tap(findEmergencyCareButton);
    await tester.pumpAndSettle();

    expect(find.text('Find care'), findsOneWidget);
    expect(find.text('Emergency care'), findsWidgets);
    expect(find.text('SickleCare General Hospital'), findsOneWidget);
    expect(find.text('SickleCare Community Clinic'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('emergency care directory handles loading, error and retry',
      (tester) async {
    final fixture = await const MockCareUiRepository().load();
    final repository = _ControlledCareUiRepository();
    final provider = CareUiProvider(repository: repository, autoLoad: false)
      ..updateWarriorProfile(fixture.warriorProfile);
    final firstLoad = provider.load();

    await tester.pumpWidget(
      previewApp(const EmergencyInformationScreen(), provider: provider),
    );
    await tester.pumpAndSettle();
    await tester.drag(
      find.byKey(const Key('emergency-information-list')),
      const Offset(0, -400),
    );
    await tester.pumpAndSettle();
    final findEmergencyCareButton = find.widgetWithText(
      OutlinedButton,
      'Find emergency-capable care',
    );
    await tester.ensureVisible(findEmergencyCareButton);
    await tester.pumpAndSettle();
    await tester.tap(findEmergencyCareButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Finding care near you…'), findsOneWidget);
    expect(repository.requests, hasLength(1));

    repository.requests.single.completeError(StateError('Preview failure'));
    await firstLoad;
    await tester.pumpAndSettle();
    expect(find.text('Facilities are unavailable'), findsOneWidget);

    await tester.tap(find.text('Try again'));
    await tester.pump();
    expect(find.text('Finding care near you…'), findsOneWidget);
    expect(repository.requests, hasLength(2));

    repository.requests.last.complete(fixture);
    await tester.pumpAndSettle();
    expect(find.text('SickleCare General Hospital'), findsOneWidget);
    expect(find.text('SickleCare Community Clinic'), findsNothing);
  });

  testWidgets('emergency hotline remains available when preview data fails',
      (tester) async {
    final repository = _ControlledCareUiRepository();
    final provider = CareUiProvider(repository: repository, autoLoad: false);
    final load = provider.load();

    await tester.pumpWidget(
      previewApp(const EmergencyInformationScreen(), provider: provider),
    );
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    repository.requests.single.completeError(StateError('Preview failure'));
    await load;
    await tester.pumpAndSettle();

    expect(find.text('Emergency information unavailable'), findsOneWidget);
    expect(find.text('Call emergency services (112)'), findsOneWidget);
  });

  testWidgets(
      'a flagged crisis links to emergency information on a narrow screen',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final provider = CareUiProvider(autoLoad: false);
    await provider.load();
    provider.addPainCrisis(
      PainCrisis(
        id: 'needs-attention',
        startedAt: DateTime.now(),
        intensity: 8,
        symptoms: const ['Severe pain'],
        affectedAreas: const ['Chest'],
        notes: 'Preview-only safety-flow test.',
        requiresMedicalAttention: true,
      ),
    );

    await tester.pumpWidget(
      previewApp(
        const CrisisTrackingScreen(),
        provider: provider,
        textScaler: TextScaler.linear(1.3),
      ),
    );
    await tester.pumpAndSettle();
    final emergencyButton = find.widgetWithText(
      OutlinedButton,
      'View emergency information',
    );
    await tester.dragUntilVisible(
      emergencyButton,
      find.byKey(const Key('crisis-tracker-list')),
      const Offset(0, -300),
    );
    await tester.ensureVisible(emergencyButton);
    await tester.pumpAndSettle();
    await tester.tap(emergencyButton);
    await tester.pumpAndSettle();

    expect(find.text('Emergency information'), findsOneWidget);
    expect(find.text('Call emergency services (112)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'symptom check-in validates and adds a local timeline event on a narrow screen',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final provider = CareUiProvider(autoLoad: false);
    await provider.load();

    await tester.pumpWidget(
      previewApp(
        const CrisisTrackingScreen(),
        provider: provider,
        textScaler: TextScaler.linear(1.3),
      ),
    );
    await tester.pumpAndSettle();

    final logSymptoms = find.widgetWithText(OutlinedButton, 'Log symptoms');
    await tester.dragUntilVisible(
      logSymptoms,
      find.byKey(const Key('crisis-tracker-list')),
      const Offset(0, -300),
    );
    await tester.ensureVisible(logSymptoms);
    await tester.pumpAndSettle();
    await tester.tap(logSymptoms);
    await tester.pumpAndSettle();

    final saveButton = find.byKey(const Key('save-symptoms-button'));
    await tester.ensureVisible(saveButton);
    await tester.tap(saveButton);
    await tester.pump();
    expect(find.text('Add at least one symptom to continue.'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('symptom-input')),
      'fatigue, joint pain',
    );
    await tester.ensureVisible(saveButton);
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    final event = provider.timeline.firstWhere(
      (item) => item.id.startsWith('symptom-'),
    );
    expect(event.type, HealthTimelineEventType.symptom);
    expect(event.severity, 4);
    expect(event.description, contains('fatigue · joint pain'));
    expect(find.text('Symptoms saved for this session.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'pain tracking and symptom check-in stay usable in French on a narrow phone',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final provider = CareUiProvider(autoLoad: false);
    await provider.load();

    await tester.pumpWidget(
      previewApp(
        const CrisisTrackingScreen(),
        provider: provider,
        locale: const Locale('fr'),
        textScaler: TextScaler.linear(1.3),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Suivi des crises douloureuses'), findsOneWidget);
    final logSymptoms = find.widgetWithText(
      OutlinedButton,
      'Noter les symptômes',
    );
    await tester.fling(
      find.byKey(const Key('crisis-tracker-list')),
      const Offset(0, -900),
      1000,
    );
    await tester.pumpAndSettle();
    await tester.tap(logSymptoms);
    await tester.pumpAndSettle();

    expect(find.text('Noter les symptômes'), findsWidgets);
    final saveButton = find.byKey(const Key('save-symptoms-button'));
    await tester.ensureVisible(saveButton);
    await tester.tap(saveButton);
    await tester.pump();
    expect(
      find.text('Ajoute au moins un symptôme pour continuer.'),
      findsOneWidget,
    );

    await tester.enterText(
      find.byKey(const Key('symptom-input')),
      'fatigue, douleur articulaire',
    );
    await tester.ensureVisible(saveButton);
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    final event = provider.timeline.firstWhere(
      (item) => item.id.startsWith('symptom-'),
    );
    expect(event.title, 'Suivi des symptômes');
    expect(
        find.text('Symptômes enregistrés pour cette session.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ending a crisis adds a local health timeline event',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final provider = CareUiProvider(autoLoad: false);
    final startedAt = DateTime.now().subtract(const Duration(hours: 2));
    provider.addPainCrisis(
      PainCrisis(
        id: 'ongoing-crisis',
        startedAt: startedAt,
        intensity: 7,
        symptoms: const ['Joint pain'],
        affectedAreas: const ['Lower back'],
      ),
    );

    await tester.pumpWidget(
      previewApp(
        const CrisisTrackingScreen(),
        provider: provider,
        textScaler: TextScaler.linear(1.3),
      ),
    );
    await tester.pumpAndSettle();

    final endCrisis = find.widgetWithText(OutlinedButton, 'Mark as ended');
    await tester.dragUntilVisible(
      endCrisis,
      find.byKey(const Key('crisis-tracker-list')),
      const Offset(0, -300),
    );
    await tester.ensureVisible(endCrisis);
    await tester.pumpAndSettle();
    await tester.tap(endCrisis);
    await tester.pumpAndSettle();

    final crisis = provider.painCrises.firstWhere(
      (item) => item.id == 'ongoing-crisis',
    );
    expect(crisis.endedAt, isNotNull);
    final completedEvent = provider.timeline.firstWhere(
      (item) => item.id == 'crisis-ended-ongoing-crisis',
    );
    expect(completedEvent.title, 'Pain crisis marked as ended');
    expect(completedEvent.severity, 7);
    expect(find.text('Ended'), findsOneWidget);

    final timelineButton =
        find.widgetWithText(TextButton, 'View health timeline');
    await tester.ensureVisible(timelineButton);
    await tester.tap(timelineButton);
    await tester.pumpAndSettle();
    expect(find.text('Pain crisis marked as ended'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('health timeline stays usable in French on a narrow phone',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final provider = CareUiProvider(autoLoad: false);
    await provider.load();

    await tester.pumpWidget(
      previewApp(
        const HealthTimelineScreen(),
        provider: provider,
        locale: const Locale('fr'),
        textScaler: TextScaler.linear(1.3),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Chronologie de santé'), findsOneWidget);
    expect(find.text('Filtrer les événements'), findsOneWidget);

    final hydrationFilter = find.widgetWithText(ChoiceChip, 'Hydratation');
    await tester.ensureVisible(hydrationFilter);
    await tester.tap(hydrationFilter);
    await tester.pumpAndSettle();

    expect(find.text('Hydratation enregistrée'), findsOneWidget);
    expect(
      find.text('400 ml ajoutés à l’objectif du jour.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  test('mock care provider filters facilities and updates hydration', () async {
    final provider = CareUiProvider(autoLoad: false);
    await provider.load();

    expect(provider.visibleFacilities.length, 3);
    provider.setFacilityTypeFilter(FacilityType.clinic);
    expect(provider.visibleFacilities, hasLength(1));
    expect(
        provider.visibleFacilities.single.name, 'SickleCare Community Clinic');

    final before = provider.hydrationTodayMl;
    expect(provider.logHydration(250), isTrue);
    expect(provider.hydrationTodayMl, before + 250);

    const appointmentId = 'session-only-appointment';
    provider.addAppointmentRequest(
      AppointmentRequestPreview(
        id: appointmentId,
        facilityName: 'Preview facility',
        careTeamName: 'Preview care team',
        preferredTiming: 'Next available',
        createdAt: DateTime(2026, 12, 1, 9),
      ),
    );
    await provider.load(force: true);
    expect(provider.appointmentRequests.single.id, appointmentId);
    expect(
      provider.timeline.any((event) => event.id == appointmentId),
      isTrue,
    );
  });

  test('warrior preview drafts survive a fixture refresh', () async {
    final provider = CareUiProvider(autoLoad: false);
    await provider.load();

    final profile = provider.warriorProfile!;
    provider.updateWarriorProfile(
      profile.copyWith(careNotes: 'Keep this local preview note.'),
    );
    const medication = MedicationPlan(
      id: 'session-medication',
      name: 'Preview medicine',
      dosage: '5 mg',
      scheduleLabel: 'Morning',
    );
    expect(provider.addMedication(medication), isTrue);
    provider.toggleMedicationReminder(medication.id);

    final startedAt = DateTime(2026, 12, 1, 8);
    final endedAt = DateTime(2026, 12, 1, 9);
    expect(
      provider.addPainCrisis(
        PainCrisis(
          id: 'session-crisis',
          startedAt: startedAt,
          intensity: 6,
          symptoms: const ['Fatigue'],
          affectedAreas: const ['Legs'],
        ),
      ),
      isTrue,
    );
    provider.endPainCrisis('session-crisis', endedAt);

    final hydrationBefore = provider.hydrationTodayMl;
    expect(provider.logHydration(300, occurredAt: endedAt), isTrue);
    provider.addTimelineEvent(
      HealthTimelineEvent(
        id: 'session-note',
        occurredAt: endedAt,
        type: HealthTimelineEventType.note,
        title: 'Preview note',
      ),
    );

    await provider.load(force: true);

    expect(
      provider.warriorProfile?.careNotes,
      'Keep this local preview note.',
    );
    final refreshedMedication = provider.medications.firstWhere(
      (item) => item.id == medication.id,
    );
    expect(refreshedMedication.reminderEnabled, isFalse);
    final refreshedCrisis = provider.painCrises.firstWhere(
      (item) => item.id == 'session-crisis',
    );
    expect(refreshedCrisis.endedAt, endedAt);
    expect(provider.hydrationTodayMl, hydrationBefore + 300);
    expect(
      provider.timeline.map((event) => event.id),
      containsAll(<String>[
        'crisis-session-crisis',
        'crisis-ended-session-crisis',
        'hydration-${endedAt.millisecondsSinceEpoch}',
        'session-note',
      ]),
    );
  });

  test('clinician preview state survives a fixture load', () async {
    const profile = DoctorProfile(
      id: 'new-clinician',
      fullName: 'Dr. Taylor N.',
      specialty: 'Paediatrics',
      qualifications: ['MD'],
      facilityName: 'Preview Clinic',
      email: 'taylor@example.test',
      phoneNumber: '+237 600 000 001',
      availabilitySummary: 'Tue–Sat',
      isAvailable: true,
      verificationStatus: DoctorVerificationStatus.pending,
      credentials: [],
    );
    final provider = CareUiProvider(autoLoad: false)
      ..updateDoctorProfile(profile);

    await provider.load();

    expect(provider.doctorProfile?.fullName, 'Dr. Taylor N.');
    expect(provider.doctorProfile?.credentials, isEmpty);
    expect(provider.hasLoaded, isTrue);
  });
}
