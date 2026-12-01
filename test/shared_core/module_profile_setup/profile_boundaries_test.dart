import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:andril_mobile/shared_core/module_profile_setup/domain/models/display_name_availability_state.dart';
import 'package:andril_mobile/shared_core/module_profile_setup/domain/models/module_profile_draft.dart';
import 'package:andril_mobile/shared_core/module_profile_setup/domain/models/profile_creation_config.dart';
import 'package:andril_mobile/shared_core/module_profile_setup/domain/models/profile_setup_access.dart';
import 'package:andril_mobile/shared_core/module_profile_setup/domain/models/profile_submission_result.dart';
import 'package:andril_mobile/shared_core/module_profile_setup/domain/repositories/module_profile_repository.dart';
import 'package:andril_mobile/shared_core/module_profile_setup/domain/services/module_preferences_navigator.dart';
import 'package:andril_mobile/shared_core/module_profile_setup/presentation/viewmodels/module_profile_viewmodel.dart';
import 'package:andril_mobile/shared_core/module_profile_setup/presentation/screens/learning_profile_screen.dart';
import 'package:andril_mobile/shared_core/module_profile_setup/presentation/screens/module_profile_screen.dart';
import 'package:andril_mobile/shared_core/onboarding/presentation/localization/onboarding_localizations.dart';
import 'package:andril_mobile/shared_core/language_selection/domain/models/app_language.dart';
import 'test_doubles/mock_module_profile_repository.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/shared_core/onboarding/presentation/screens/onboarding_flow_coordinator.dart';

class SetupSessionSource implements SessionSource {
  final controller = StreamController<SessionEvent>.broadcast();
  @override
  Stream<SessionEvent> get events => controller.stream;
  @override
  Future<SessionEvent> restore() async =>
      const SessionEvent(SessionEventKind.signedIn, subject: 'subject-a');
  @override
  Future<SessionResolution> resolve(SessionEvent event,
          {bool? recovery}) async =>
      SessionResolution(event.subject,
          recovery: event.kind == SessionEventKind.recovery);
}

class ControlledRepository extends MockModuleProfileRepository
    implements ProfileSubmissionRepository {
  Completer<bool>? availability;
  Completer<ProfileSubmissionResult>? submission;
  ProfileSubmissionResult? result;
  @override
  Future<bool> checkDisplayNameAvailability(String module, String name) =>
      availability?.future ?? super.checkDisplayNameAvailability(module, name);
  @override
  Future<ProfileSubmissionResult> submitProfile(
      ModuleProfileDraft draft) async {
    saveCount++;
    return submission?.future ??
        result ??
        ProfileSubmissionResult.success(
          moduleId: draft.moduleId,
          nextRoute:
              ModulePreferencesNavigator.getPreferencesRoute(draft.moduleId)!,
        );
  }
}

ModuleProfileViewModel candidate(
  ControlledRepository repository, {
  ProfileCreationConfig? config,
  ProfileSetupAccess? access = testProfileAccess,
}) =>
    ModuleProfileViewModel(
      config: config ?? ProfileCreationConfig.learning(),
      repository: repository,
      access: access,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('invalid edit cancels an already in-flight availability response',
      () async {
    final repo = ControlledRepository()..availability = Completer<bool>();
    final vm = candidate(repo);
    addTearDown(vm.dispose);
    vm.setDisplayName('First Name', debounce: false);
    vm.setDisplayName('  ');
    repo.availability!.complete(true);
    await Future<void>.delayed(Duration.zero);
    expect(vm.availabilityState, DisplayNameAvailabilityState.none);
  });

  test('account switch invalidates an already in-flight check', () async {
    final repo = ControlledRepository()..availability = Completer<bool>();
    final vm = candidate(repo);
    addTearDown(vm.dispose);
    vm.setDisplayName('Private Name', debounce: false);
    vm.setAccountId('different-account');
    repo.availability!.complete(true);
    await Future<void>.delayed(Duration.zero);
    expect(vm.displayName, isEmpty);
    expect(vm.availabilityState, DisplayNameAvailabilityState.none);
    vm.setDisplayName('New Name');
    expect(await vm.saveProfile(), isFalse);
    expect(repo.saveCount, 0);
  });

  test('disposed check results cannot notify or become available', () async {
    final repo = ControlledRepository()..availability = Completer<bool>();
    final vm = candidate(repo);
    vm.setDisplayName('Private Name', debounce: false);
    vm.dispose();
    repo.availability!.complete(true);
    await Future<void>.delayed(Duration.zero);
    expect(vm.availabilityState, isNot(DisplayNameAvailabilityState.available));
  });

  test('availability outage prevents repository writes and supports retry',
      () async {
    final repo = ControlledRepository()..isAvailabilityServiceAvailable = false;
    final vm = candidate(repo);
    addTearDown(vm.dispose);
    vm.setDisplayName('Available Name');
    expect(await vm.saveProfile(), isFalse);
    expect(repo.saveCount, 0);
    expect(vm.isLoading, isFalse);
    repo.isAvailabilityServiceAvailable = true;
    expect(await vm.saveProfile(), isTrue);
    expect(repo.saveCount, 1);
  });

  test('unconfigured repository reports unavailable rather than a collision',
      () async {
    final vm = ModuleProfileViewModel(config: ProfileCreationConfig.learning());
    addTearDown(vm.dispose);
    vm.setDisplayName('Available Name');
    await vm.checkDisplayNameAvailability();
    expect(
        vm.availabilityState, DisplayNameAvailabilityState.serviceUnavailable);
  });

  test('names use grapheme limits for combining characters', () {
    final vm = candidate(ControlledRepository());
    addTearDown(vm.dispose);
    expect(vm.validateDisplayName('e\u0301' * 30), isNull);
    expect(vm.validateDisplayName('e\u0301' * 31), isNotNull);
    expect(vm.validateDisplayName('a\u200Bb'), isNotNull);
  });

  test(
      'About Me retains all input and separately validates UTF-16 payload length',
      () {
    final vm = candidate(ControlledRepository());
    addTearDown(vm.dispose);
    final text = '🚀' * 51;
    vm.setAboutMe(text);
    expect(vm.aboutMe, text);
    expect(vm.aboutMeCharCount, 51);
    expect(vm.aboutMeError, contains('UTF-16'));
    final combining = 'e\u0301' * 51;
    vm.setAboutMe(combining);
    expect(vm.aboutMe, combining);
    expect(vm.aboutMeCharCount, 51);
    expect(vm.aboutMeError, contains('UTF-16'));
  });

  test('invalid About Me cannot be submitted', () async {
    final repo = ControlledRepository();
    final vm = candidate(repo);
    addTearDown(vm.dispose);
    vm.setDisplayName('Valid Name');
    vm.setAboutMe('A' * 101);
    expect(await vm.saveProfile(), isFalse);
    expect(repo.saveCount, 0);
  });

  test('catalog distinguishes empty and unavailable and supports retry',
      () async {
    final repo = ControlledRepository()..locationServiceAvailable = false;
    final vm = candidate(repo);
    addTearDown(vm.dispose);
    await vm.loadLocations();
    expect(vm.locationServiceUnavailable, isTrue);
    repo.locationServiceAvailable = true;
    repo.locations = [];
    await vm.loadLocations();
    expect(vm.locationServiceUnavailable, isFalse);
    expect(vm.locationOptions, isEmpty);
    repo.locations = ['Kandy'];
    await vm.loadLocations();
    expect(vm.locationOptions, ['Kandy']);
    vm.setLocation('Kandy');
    vm.clearLocation();
    expect(vm.draft.locationOperation, ProfileLocationOperation.clear);
    vm.setLocation('Kandy');
    expect(vm.draft.locationOperation, ProfileLocationOperation.replace);
  });

  test('draft copy preserves account, clearing intent and photo references',
      () {
    const draft = ModuleProfileDraft(
      moduleId: 'learning',
      accountId: 'account-a',
      isLocationCleared: true,
      profilePhotoPath: 'owned.jpg',
      additionalPhotoPaths: ['slot.jpg'],
    );
    final copied = draft.copyWith(displayName: 'Updated');
    expect(copied.accountId, 'account-a');
    expect(copied.locationOperation, ProfileLocationOperation.clear);
    expect(copied.profilePhotoPath, 'owned.jpg');
    expect(copied.additionalPhotoPaths, ['slot.jpg']);
    expect(draft == draft.copyWith(accountId: 'account-b'), isFalse);
  });

  test('missing authorization prevents all persistence', () async {
    final repo = ControlledRepository();
    final vm = candidate(repo, access: null);
    addTearDown(vm.dispose);
    vm.setDisplayName('Valid Name');
    expect(await vm.saveProfile(), isFalse);
    expect(repo.saveCount, 0);
  });

  test('missing policies or module eligibility prevents persistence', () async {
    for (final access in [
      const ProfileSetupAccess(
          accountId: 'fixture-account',
          eligibleModules: {'learning'},
          currentPoliciesAccepted: false),
      const ProfileSetupAccess(
          accountId: 'fixture-account',
          eligibleModules: {},
          currentPoliciesAccepted: true),
    ]) {
      final repo = ControlledRepository();
      final vm = candidate(repo, access: access);
      vm.setDisplayName('Valid Name');
      expect(await vm.saveProfile(), isFalse);
      expect(repo.saveCount, 0);
      vm.dispose();
    }
  });

  test('Social eligibility requires explicit opt-in evidence', () {
    const access = ProfileSetupAccess(
      accountId: 'a',
      eligibleModules: {'social'},
      currentPoliciesAccepted: true,
      socialOptIn: false,
    );
    expect(access.permits('social'), isFalse);
  });

  test('raw Social photo path is rejected before persistence', () async {
    final repo = ControlledRepository();
    final vm = candidate(repo, config: ProfileCreationConfig.social());
    addTearDown(vm.dispose);
    vm.setDisplayName('Social Name');
    await vm.setProfilePhoto('avatar.jpg');
    expect(await vm.saveProfile(), isFalse);
    expect(repo.saveCount, 0);
    expect(vm.photoError, contains('process'));
  });

  test('typed conflict preserves draft and resets loading', () async {
    final repo = ControlledRepository()
      ..result = ProfileSubmissionResult.failure(
          moduleId: 'learning', errorMessage: 'Conflict', isNameConflict: true);
    final vm = candidate(repo);
    addTearDown(vm.dispose);
    vm.setDisplayName('My Name');
    vm.setAboutMe('My bio');
    expect(await vm.saveProfile(), isFalse);
    expect(vm.lastSubmissionResult!.isNameConflict, isTrue);
    expect(vm.availabilityState, DisplayNameAvailabilityState.unavailable);
    expect(vm.aboutMe, 'My bio');
    expect(vm.isLoading, isFalse);
  });

  test('wrong-module success never creates a handoff', () async {
    final repo = ControlledRepository()
      ..result = ProfileSubmissionResult.success(
          moduleId: 'hobbies', nextRoute: '/hobbies/preferences');
    final vm = candidate(repo);
    addTearDown(vm.dispose);
    vm.setDisplayName('My Name');
    expect(await vm.saveProfile(), isFalse);
    expect(await vm.openPreferences((_) => true), isFalse);
  });

  test('logout invalidates an in-flight submission result', () async {
    final repo = ControlledRepository()
      ..submission = Completer<ProfileSubmissionResult>();
    final vm = candidate(repo);
    addTearDown(vm.dispose);
    vm.setDisplayName('Private Name');
    final save = vm.saveProfile();
    await Future<void>.delayed(Duration.zero);
    vm.setAccountId(null);
    repo.submission!.complete(ProfileSubmissionResult.success(
        moduleId: 'learning', nextRoute: '/learning/preferences'));
    expect(await save, isFalse);
    expect(vm.lastSubmissionResult, isNull);
    expect(vm.displayName, isEmpty);
    expect(vm.isLoading, isFalse);
  });

  for (final config in [
    ProfileCreationConfig.learning(),
    ProfileCreationConfig.hobbies()
  ]) {
    test(
        '${config.moduleId} name-only save and navigation retry avoid resubmission',
        () async {
      final repo = ControlledRepository();
      final vm = candidate(repo, config: config);
      addTearDown(vm.dispose);
      vm.setDisplayName('Valid Name');
      expect(await vm.saveProfile(), isTrue);
      expect(await vm.openPreferences((_) => false), isFalse);
      expect(await vm.saveProfile(), isTrue);
      var calls = 0;
      expect(
          await vm.openPreferences((result) {
            calls++;
            expect(result.nextRoute, config.preferencesRoute);
            return true;
          }),
          isTrue);
      expect(
          await vm.openPreferences((_) {
            calls++;
            return true;
          }),
          isFalse);
      expect(calls, 1);
      expect(repo.saveCount, 1);
    });
  }

  test('registration check requires actual route inventory', () {
    expect(
        ModulePreferencesNavigator.isPreferencesRouteRegistered(
            '/learning/preferences'),
        isFalse);
    expect(
        ModulePreferencesNavigator.isPreferencesRouteRegistered(
            '/social/preferences',
            registeredRoutes: {'/social/preferences'}),
        isTrue);
    expect(
        ModulePreferencesNavigator.isPreferencesRouteRegistered(
            '/learning/home',
            registeredRoutes: {'/learning/home'}),
        isFalse);
  });

  for (final language in AppLanguage.values) {
    test('new status and payload messages are translated for ${language.name}',
        () {
      final strings = OnboardingLocalizations(language);
      expect(strings.profileMessage('permission_denied'),
          strings.permissionDeniedError);
      expect(strings.profileCatalogLoading, isNotEmpty);
      expect(strings.profileCatalogUnavailable, isNotEmpty);
      expect(strings.profileAvailabilityUnavailable, isNotEmpty);
      if (language != AppLanguage.english) {
        expect(strings.profileMessage('Display name is required.'),
            isNot('Display name is required.'));
      }
    });
  }

  testWidgets(
      'About Me counter uses visible characters without truncating input',
      (tester) async {
    final vm = candidate(ControlledRepository());
    addTearDown(vm.dispose);
    await tester.pumpWidget(MaterialApp(
        home: LearningProfileScreen(
            viewModel: vm, onBack: () {}, onContinue: () {})));
    await tester.pumpAndSettle();
    final about = find.byType(TextFormField).at(1);
    await tester.ensureVisible(about);
    await tester.enterText(about, '🚀' * 51);
    await tester.pump();
    expect(find.text('51/100'), findsOneWidget);
    expect(vm.aboutMe, '🚀' * 51);
    expect(find.textContaining('UTF-16'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  test('registered session boundary clears draft on logout and recovery',
      () async {
    final source = SetupSessionSource();
    final session = SessionController(source);
    await session.start();
    final vm = ModuleProfileViewModel(
      config: ProfileCreationConfig.learning(),
      repository: ControlledRepository(),
      sessionController: session,
      access: const ProfileSetupAccess(
        accountId: 'account-a',
        sessionSubject: 'subject-a',
        eligibleModules: {'learning'},
        currentPoliciesAccepted: true,
      ),
    );
    vm.setDisplayName('Private Name');
    source.controller.add(
        const SessionEvent(SessionEventKind.recovery, subject: 'subject-a'));
    await Future<void>.delayed(Duration.zero);
    expect(vm.displayName, isEmpty);
    expect(vm.accountId, isNull);
    expect(await vm.saveProfile(), isFalse);
    vm.dispose();
    session.dispose();
    await source.controller.close();
  });

  test('partial submission failure preserves draft and blocks navigation',
      () async {
    final repo = ControlledRepository()
      ..result = ProfileSubmissionResult.failure(
          moduleId: 'learning',
          errorMessage: 'Location operation failed',
          isPartialFailure: true);
    final vm = candidate(repo);
    vm.setDisplayName('My Name');
    vm.setLocation('Kandy');
    expect(await vm.saveProfile(), isFalse);
    expect(vm.lastSubmissionResult!.isPartialFailure, isTrue);
    expect(vm.location, 'Kandy');
    expect(vm.isLoading, isFalse);
    expect(await vm.openPreferences((_) => true), isFalse);
    vm.dispose();
  });

  testWidgets('account switch clears rendered draft text and counter',
      (tester) async {
    final vm = candidate(ControlledRepository());
    await tester.pumpWidget(MaterialApp(
        home: LearningProfileScreen(
            viewModel: vm, onBack: () {}, onContinue: () {})));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Account A');
    await tester.enterText(find.byType(TextFormField).at(1), 'Private bio');
    vm.setAccountId('account-b');
    await tester.pumpAndSettle();
    expect(find.text('Account A'), findsNothing);
    expect(find.text('Private bio'), findsNothing);
    expect(find.text('0/100'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    vm.dispose();
  });

  testWidgets(
      'missing Preferences handler holds the profile without completing onboarding',
      (tester) async {
    var completed = false;
    await tester.pumpWidget(MaterialApp(
        home: OnboardingFlowCoordinator(
      initialStep: 13,
      profileSetupAccess: testProfileAccess,
      moduleProfileRepository: ControlledRepository(),
      onOnboardingCompleted: (_) => completed = true,
    )));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Valid Name');
    final button = find.text('Continue to Preferences');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(
        find.text(
            'Preferences flow is currently unavailable. Please check back later.'),
        findsOneWidget);
    expect(completed, isFalse);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  for (final module in ['learning', 'hobbies', 'social']) {
    for (final language in AppLanguage.values) {
      testWidgets(
          'Screen $module propagates ${language.code} validation at compact width',
          (tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final config = switch (module) {
          'hobbies' => ProfileCreationConfig.hobbies(),
          'social' => ProfileCreationConfig.social(),
          _ => ProfileCreationConfig.learning(),
        };
        final vm = candidate(ControlledRepository(), config: config);
        await tester.pumpWidget(MaterialApp(home: Builder(builder: (context) {
          return Localizations.override(
            context: context,
            locale: Locale(language.code),
            delegates: GlobalMaterialLocalizations.delegates,
            child: ModuleProfileScreen.fromModuleId(
                moduleId: module,
                viewModel: vm,
                onBack: () {},
                onContinue: () {}),
          );
        })));
        await tester.pumpAndSettle();
        await vm.saveProfile();
        await tester.pumpAndSettle();
        final expected = OnboardingLocalizations(language)
            .profileMessage('Display name is required.');
        final error = find.text(expected!);
        await tester.ensureVisible(error);
        expect(error, findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        vm.dispose();
      });
    }
  }
}
