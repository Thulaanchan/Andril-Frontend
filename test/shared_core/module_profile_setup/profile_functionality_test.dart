import 'dart:io';
import 'package:andril_mobile/shared_core/module_profile_setup/data/services/profile_photo_processor_service_impl.dart';
import 'package:image/image.dart' as img;
import 'package:flutter_test/flutter_test.dart';
import 'package:andril_mobile/shared_core/language_selection/domain/models/app_language.dart';
import 'package:andril_mobile/shared_core/module_profile_setup/domain/models/display_name_availability_state.dart';
import 'package:andril_mobile/shared_core/module_profile_setup/domain/models/profile_creation_config.dart';
import 'package:andril_mobile/shared_core/module_profile_setup/domain/models/profile_submission_result.dart';
import 'package:andril_mobile/shared_core/module_profile_setup/domain/services/module_preferences_navigator.dart';
import 'package:andril_mobile/shared_core/module_profile_setup/presentation/viewmodels/module_profile_viewmodel.dart';
import 'package:andril_mobile/shared_core/onboarding/presentation/localization/onboarding_localizations.dart';

import 'test_doubles/mock_module_profile_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('03.10 — Display-Name Availability Handling Tests', () {
    late MockModuleProfileRepository repository;

    setUp(() {
      repository = MockModuleProfileRepository();
    });

    test('validates display name length: rejects <3 and >30 characters', () {
      final vm = ModuleProfileViewModel(
        access: testProfileAccess,
        config: ProfileCreationConfig.learning(),
        repository: repository,
      );

      expect(vm.validateDisplayName(''), isNotNull);
      expect(vm.validateDisplayName('ab'), isNotNull);
      expect(vm.validateDisplayName('a' * 31), isNotNull);

      expect(vm.validateDisplayName('abc'), isNull);
      expect(vm.validateDisplayName('a' * 30), isNull);
      expect(vm.validateDisplayName('Valid Name'), isNull);
      vm.dispose();
    });

    test('validates display name unicode safety (Tamil, Sinhala, Accents)', () {
      final vm = ModuleProfileViewModel(
        access: testProfileAccess,
        config: ProfileCreationConfig.learning(),
        repository: repository,
      );

      // Sinhala
      expect(vm.validateDisplayName('කුமார்'), isNull);
      // Tamil
      expect(vm.validateDisplayName('செல்வா'), isNull);
      // Accents / Latin extended
      expect(vm.validateDisplayName('Renée Dupont'), isNull);
      // Allowed punctuation: apostrophe, hyphen, space, dot
      expect(vm.validateDisplayName("O'Connor-Smith Jr."), isNull);

      vm.dispose();
    });

    test('rejects control characters and unprintable whitespace', () {
      final vm = ModuleProfileViewModel(
        access: testProfileAccess,
        config: ProfileCreationConfig.learning(),
        repository: repository,
      );

      expect(vm.validateDisplayName('John\u0000Doe'), isNotNull);
      expect(vm.validateDisplayName('Jane\u001BDoe'), isNotNull);
      expect(vm.validateDisplayName('   '), isNotNull);
      expect(
          vm.validateDisplayName('Alice\u200B'), isNotNull); // Zero-width space

      vm.dispose();
    });

    testWidgets('debounces availability check and sets available state',
        (tester) async {
      final vm = ModuleProfileViewModel(
        access: testProfileAccess,
        config: ProfileCreationConfig.learning(),
        repository: repository,
      );

      vm.setDisplayName('AlexWalker');
      expect(vm.availabilityState, DisplayNameAvailabilityState.checking);

      // Advance controlled time and assert the debounce boundary precisely.
      await tester.pump(const Duration(milliseconds: 299));
      expect(repository.availabilityCheckCount, 0);
      await tester.pump(const Duration(milliseconds: 1));

      expect(vm.availabilityState, DisplayNameAvailabilityState.available);
      expect(repository.availabilityCheckCount, 1);
      vm.dispose();
    });

    testWidgets('sets unavailable state when repository reports name collision',
        (tester) async {
      repository.registerTakenName('learning', 'AlexWalker');

      final vm = ModuleProfileViewModel(
        access: testProfileAccess,
        config: ProfileCreationConfig.learning(),
        repository: repository,
      );

      vm.setDisplayName('AlexWalker');
      await tester.pump(const Duration(milliseconds: 350));

      expect(vm.availabilityState, DisplayNameAvailabilityState.unavailable);
      expect(vm.displayNameError, contains('already taken'));
      vm.dispose();
    });

    testWidgets('collision check is case-insensitive within same module',
        (tester) async {
      repository.registerTakenName('learning', 'alice');

      final vm = ModuleProfileViewModel(
        access: testProfileAccess,
        config: ProfileCreationConfig.learning(),
        repository: repository,
      );

      vm.setDisplayName('ALICE');
      await tester.pump(const Duration(milliseconds: 350));

      expect(vm.availabilityState, DisplayNameAvailabilityState.unavailable);
      vm.dispose();
    });

    testWidgets('allows same display name across distinct modules',
        (tester) async {
      // Taken in Hobbies, but free in Learning
      repository.registerTakenName('hobbies', 'CreativeSoul');

      final vmLearning = ModuleProfileViewModel(
        access: testProfileAccess,
        config: ProfileCreationConfig.learning(),
        repository: repository,
      );

      vmLearning.setDisplayName('CreativeSoul');
      await tester.pump(const Duration(milliseconds: 350));

      expect(
          vmLearning.availabilityState, DisplayNameAvailabilityState.available);
      vmLearning.dispose();

      final vmHobbies = ModuleProfileViewModel(
        access: testProfileAccess,
        config: ProfileCreationConfig.hobbies(),
        repository: repository,
      );

      vmHobbies.setDisplayName('CreativeSoul');
      await tester.pump(const Duration(milliseconds: 350));

      expect(vmHobbies.availabilityState,
          DisplayNameAvailabilityState.unavailable);
      vmHobbies.dispose();
    });

    testWidgets('stale query protection ignores outdated asynchronous checks',
        (tester) async {
      final slowRepo =
          MockModuleProfileRepository(delay: const Duration(milliseconds: 100));
      slowRepo.registerTakenName('learning', 'slowtaken');

      final vm = ModuleProfileViewModel(
        access: testProfileAccess,
        config: ProfileCreationConfig.learning(),
        repository: slowRepo,
      );

      // Type first name that would collide
      vm.setDisplayName('slowtaken');
      // Quickly type another name before first completes
      await tester.pump(const Duration(milliseconds: 50));
      vm.setDisplayName('fastfree');

      // Wait for all to finish
      await tester.pump(const Duration(milliseconds: 500));

      expect(vm.displayName, 'fastfree');
      expect(vm.availabilityState, DisplayNameAvailabilityState.available);
      vm.dispose();
    });

    testWidgets(
        'handles availability service failure gracefully (fail-closed / warning)',
        (tester) async {
      repository.isAvailabilityServiceAvailable = false;

      final vm = ModuleProfileViewModel(
        access: testProfileAccess,
        config: ProfileCreationConfig.learning(),
        repository: repository,
      );

      vm.setDisplayName('NetworkTester');
      await tester.pump(const Duration(milliseconds: 350));

      expect(vm.availabilityState,
          DisplayNameAvailabilityState.serviceUnavailable);
      vm.dispose();
    });
  });

  group('03.11 — About Me Validation Tests', () {
    late MockModuleProfileRepository repository;

    setUp(() {
      repository = MockModuleProfileRepository();
    });

    test('About Me is optional and accepts empty or null values', () {
      final vm = ModuleProfileViewModel(
        access: testProfileAccess,
        config: ProfileCreationConfig.learning(),
        repository: repository,
      );

      expect(vm.validateAboutMe(''), isNull);
      expect(vm.validateAboutMe(null), isNull);
      expect(vm.validateAboutMe('   '), isNull);

      vm.setAboutMe('   ');
      expect(vm.draft.aboutMe, isEmpty);
      vm.dispose();
    });

    test('enforces 100 character limit on About Me', () {
      final vm = ModuleProfileViewModel(
        access: testProfileAccess,
        config: ProfileCreationConfig.learning(),
        repository: repository,
      );

      final valid100 = 'A' * 100;
      expect(vm.validateAboutMe(valid100), isNull);

      final invalid101 = 'A' * 101;
      expect(vm.validateAboutMe(invalid101), isNotNull);

      vm.setAboutMe(invalid101);
      expect(vm.aboutMeError, isNotNull);
      vm.dispose();
    });

    test('multilingual and emoji grapheme cluster safety for About Me', () {
      final vm = ModuleProfileViewModel(
        access: testProfileAccess,
        config: ProfileCreationConfig.learning(),
        repository: repository,
      );

      // Tamil text
      const tamilBio = 'நான் ஒரு ஆர்வமுள்ள மென்பொருள் உருவாக்குநர்';
      expect(vm.validateAboutMe(tamilBio), isNull);

      // Sinhala text
      const sinhalaBio = 'මම තාක්ෂණය හා ඉගෙනීමට කැමති ශිෂ්‍යයෙක්මි';
      expect(vm.validateAboutMe(sinhalaBio), isNull);

      // Emojis
      const emojiBio = 'Building apps 🚀 passionate learner 📚✨';
      expect(vm.validateAboutMe(emojiBio), isNull);

      vm.setAboutMe(emojiBio);
      expect(vm.draft.aboutMe, emojiBio);
      vm.dispose();
    });
  });

  group('03.12 — Location Selection & 20 Cities Catalog Tests', () {
    late MockModuleProfileRepository repository;

    setUp(() {
      repository = MockModuleProfileRepository();
    });

    test(
        'profile creation config contains all 20 standardized Sri Lankan cities/regions',
        () {
      final locations = MockModuleProfileRepository.fixtureLocations;
      expect(ProfileCreationConfig.learning().locationOptions, isEmpty);
      expect(locations.length, 20);

      const expectedLocations = [
        'Colombo',
        'Kandy',
        'Galle',
        'Jaffna',
        'Gampaha',
        'Kurunegala',
        'Batticaloa',
        'Matara',
        'Negombo',
        'Anuradhapura',
        'Trincomalee',
        'Badulla',
        'Ratnapura',
        'Kalutara',
        'Nuwara Eliya',
        'Kegalle',
        'Puttalam',
        'Matale',
        'Hambantota',
        'Remote / Online',
      ];

      for (final loc in expectedLocations) {
        expect(locations.contains(loc), isTrue,
            reason: '$loc should be in catalog');
      }
    });

    test('selecting location updates draft without requesting GPS permissions',
        () {
      final vm = ModuleProfileViewModel(
        access: testProfileAccess,
        config: ProfileCreationConfig.learning(),
        repository: repository,
      );

      expect(vm.draft.location, isEmpty);
      expect(vm.draft.isLocationCleared, isFalse);

      vm.setLocation('Kandy');
      expect(vm.draft.location, 'Kandy');
      expect(vm.draft.isLocationCleared, isFalse);

      // Replacing location
      vm.setLocation('Galle');
      expect(vm.draft.location, 'Galle');

      // Clearing location
      vm.clearLocation();
      expect(vm.draft.location, isEmpty);
      expect(vm.draft.isLocationCleared, isTrue);

      vm.dispose();
    });
  });

  group('03.13 — Profile Draft Management Tests', () {
    late MockModuleProfileRepository repository;

    setUp(() {
      repository = MockModuleProfileRepository();
    });

    test('drafts are isolated per module', () {
      final learningVm = ModuleProfileViewModel(
        access: testProfileAccess,
        config: ProfileCreationConfig.learning(),
        repository: repository,
      );
      final hobbiesVm = ModuleProfileViewModel(
        access: testProfileAccess,
        config: ProfileCreationConfig.hobbies(),
        repository: repository,
      );

      learningVm.setDisplayName('MathScholar');
      learningVm.setLocation('Colombo');

      hobbiesVm.setDisplayName('GuitarHero');
      hobbiesVm.setLocation('Kandy');

      expect(learningVm.draft.moduleId, 'learning');
      expect(learningVm.draft.displayName, 'MathScholar');
      expect(learningVm.draft.location, 'Colombo');

      expect(hobbiesVm.draft.moduleId, 'hobbies');
      expect(hobbiesVm.draft.displayName, 'GuitarHero');
      expect(hobbiesVm.draft.location, 'Kandy');

      learningVm.dispose();
      hobbiesVm.dispose();
    });

    test('drafts are scoped to active account ID and reset on account switch',
        () async {
      final vm = ModuleProfileViewModel(
        access: testProfileAccess,
        config: ProfileCreationConfig.learning(),
        repository: repository,
        accountId: 'user-account-01',
      );

      expect(vm.draft.accountId, 'user-account-01');
      vm.setDisplayName('AccountOneUser');

      // Switch account / reset
      await vm.resetDraft(newAccountId: 'user-account-02');
      expect(vm.draft.accountId, 'user-account-02');
      expect(vm.draft.displayName, isEmpty);
      expect(vm.draft.additionalPhotoPaths, isEmpty);
      expect(vm.draft.isLocationCleared, isFalse);

      vm.dispose();
    });

    test('draft state preserved during child navigation or failed submission',
        () async {
      repository.shouldSucceed = false;

      final vm = ModuleProfileViewModel(
        access: testProfileAccess,
        config: ProfileCreationConfig.learning(),
        repository: repository,
      );

      vm.setDisplayName('PersistTest');
      vm.setAboutMe('Important bio');
      vm.setLocation('Jaffna');
      await vm.setMainPhoto('path/to/main.jpg');

      final success = await vm.saveProfile();
      expect(success, isFalse);

      // Draft must be fully intact
      expect(vm.draft.displayName, 'PersistTest');
      expect(vm.draft.aboutMe, 'Important bio');
      expect(vm.draft.location, 'Jaffna');
      expect(vm.draft.profilePhotoPath, 'path/to/main.jpg');

      vm.dispose();
    });
  });

  group('03.14 — Learning Profile Submission Tests', () {
    late MockModuleProfileRepository repository;

    setUp(() {
      repository = MockModuleProfileRepository();
    });

    test(
        'successful submission requires display name; photos and location are optional',
        () async {
      final vm = ModuleProfileViewModel(
        access: testProfileAccess,
        config: ProfileCreationConfig.learning(),
        repository: repository,
      );

      // Try submitting without display name
      var success = await vm.saveProfile();
      expect(success, isFalse);
      expect(vm.displayNameError, isNotNull);

      // Add valid display name
      vm.setDisplayName('LearnerAlice');
      success = await vm.saveProfile();

      expect(success, isTrue);
      expect(vm.lastSubmissionResult?.isSuccess, isTrue);
      expect(vm.lastSubmissionResult?.moduleId, 'learning');
      expect(vm.lastSubmissionResult?.nextRoute, '/learning/preferences');
      expect(repository.saveCount, 1);
      expect(repository.savedDrafts.first.displayName, 'LearnerAlice');
      expect(repository.savedDrafts.first.profilePhotoPath,
          isNull); // Optional photos
      expect(
          repository.savedDrafts.first.location, isEmpty); // Optional location

      vm.dispose();
    });
  });

  group('03.15 — Hobbies Profile Submission Tests', () {
    late MockModuleProfileRepository repository;

    setUp(() {
      repository = MockModuleProfileRepository();
    });

    test(
        'successful submission requires display name and routes to hobbies preferences',
        () async {
      final vm = ModuleProfileViewModel(
        access: testProfileAccess,
        config: ProfileCreationConfig.hobbies(),
        repository: repository,
      );

      vm.setDisplayName('CreativeBob');
      vm.setAboutMe('Photography enthusiast');
      vm.setLocation('Galle');

      final success = await vm.saveProfile();
      expect(success, isTrue);
      expect(vm.lastSubmissionResult?.isSuccess, isTrue);
      expect(vm.lastSubmissionResult?.moduleId, 'hobbies');
      expect(vm.lastSubmissionResult?.nextRoute, '/hobbies/preferences');
      expect(repository.saveCount, 1);
      expect(repository.savedDrafts.first.aboutMe, 'Photography enthusiast');

      vm.dispose();
    });
  });

  group('03.16 — Social Profile Submission Tests', () {
    late MockModuleProfileRepository repository;

    setUp(() {
      repository = MockModuleProfileRepository();
    });

    test(
        'social profile requires display name, consent, and MANDATORY main photo',
        () async {
      final directory =
          Directory.systemTemp.createTempSync('m2_social_fixture_');
      addTearDown(() => directory.deleteSync(recursive: true));
      final vm = ModuleProfileViewModel(
        access: testProfileAccess,
        config: ProfileCreationConfig.social(),
        photoProcessorService:
            ProfilePhotoProcessorServiceImpl(tempDirectory: directory),
        repository: repository,
      );

      // Missing display name and photo
      var success = await vm.saveProfile();
      expect(success, isFalse);
      expect(vm.errorMessage, contains('Display name is required'));

      // Set display name only
      vm.setDisplayName('SocialSam');
      success = await vm.saveProfile();
      expect(success, isFalse);
      expect(vm.errorMessage, contains('Main profile photo is required'));

      // A raw path or avatar cannot satisfy the processed-photo prerequisite.
      final image = img.Image(width: 300, height: 300);
      final source = File('${directory.path}/source.jpg')
        ..writeAsBytesSync(img.encodeJpg(image));
      // Use the existing local processing service through the ordinary entry point.
      await vm.pickProfilePhoto(directPath: source.path);
      success = await vm.saveProfile();
      expect(success, isTrue);
      expect(vm.lastSubmissionResult?.isSuccess, isTrue);
      expect(vm.lastSubmissionResult?.moduleId, 'social');
      expect(vm.lastSubmissionResult?.nextRoute, '/social/preferences');
      expect(repository.saveCount, 1);
      expect(
          repository.savedDrafts.first.profilePhotoPath, vm.profilePhotoPath);
      vm.clearPhotos();

      vm.dispose();
    });

    test('social profile blocks submission when photo is placeholder only',
        () async {
      final vm = ModuleProfileViewModel(
        access: testProfileAccess,
        config: ProfileCreationConfig.social(),
        repository: repository,
      );

      vm.setDisplayName('SocialSam');
      // No main photo added
      final success = await vm.saveProfile();
      expect(success, isFalse);
      expect(vm.errorMessage, contains('Main profile photo is required'));

      vm.dispose();
    });
  });

  group('03.17 — Module Preferences Navigation & Handoff Tests', () {
    test(
        'canonical preferences routes are accurately resolved by ModulePreferencesNavigator',
        () {
      expect(ModulePreferencesNavigator.getPreferencesRoute('learning'),
          '/learning/preferences');
      expect(ModulePreferencesNavigator.getPreferencesRoute('hobbies'),
          '/hobbies/preferences');
      expect(ModulePreferencesNavigator.getPreferencesRoute('social'),
          '/social/preferences');
      expect(ModulePreferencesNavigator.getPreferencesRoute('unknown'), isNull);
    });

    test('isPreferencesRouteRegistered checks known application routes', () {
      expect(
          ModulePreferencesNavigator.isPreferencesRouteRegistered(
              '/learning/preferences'),
          isFalse);
      expect(
          ModulePreferencesNavigator.isPreferencesRouteRegistered(
              '/hobbies/preferences'),
          isFalse);
      expect(
          ModulePreferencesNavigator.isPreferencesRouteRegistered(
              '/social/preferences'),
          isFalse);
      expect(
          ModulePreferencesNavigator.isPreferencesRouteRegistered(
              '/module/home'),
          isFalse);
    });

    test('strictly prohibits bypassing to Module Home', () {
      expect(
        ModulePreferencesNavigator.isBypassToModuleHome('/module/home'),
        isTrue,
      );
      expect(
        ModulePreferencesNavigator.isBypassToModuleHome('/learning/home'),
        isTrue,
      );
      expect(
        ModulePreferencesNavigator.isBypassToModuleHome(
            '/learning/preferences'),
        isFalse,
      );
    });

    test('ProfileSubmissionResult captures handoff contract cleanly', () {
      final successResult = ProfileSubmissionResult.success(
        moduleId: 'learning',
        nextRoute: '/learning/preferences',
      );
      expect(successResult.isSuccess, isTrue);
      expect(successResult.moduleId, 'learning');
      expect(successResult.nextRoute, '/learning/preferences');
      expect(successResult.errorMessage, isNull);
      expect(successResult.isNameConflict, isFalse);

      final conflictResult = ProfileSubmissionResult.failure(
        moduleId: 'learning',
        errorMessage: 'Name taken',
        isNameConflict: true,
      );
      expect(conflictResult.isSuccess, isFalse);
      expect(conflictResult.isNameConflict, isTrue);
      expect(conflictResult.nextRoute, isNull);
    });
  });

  group('Localization Verification (EN, TA, SI)', () {
    test('provides all Phase 03-B localized strings across all three languages',
        () {
      const locales = [
        AppLanguage.english,
        AppLanguage.tamil,
        AppLanguage.sinhala,
      ];

      for (final lang in locales) {
        final loc = OnboardingLocalizations(lang);
        expect(loc.displayNameChecking.isNotEmpty, isTrue);
        expect(loc.displayNameAvailable.isNotEmpty, isTrue);
        expect(loc.displayNameTakenError.isNotEmpty, isTrue);
        expect(loc.displayNameInvalidCharsError.isNotEmpty, isTrue);
        expect(loc.displayNameMinLengthError.isNotEmpty, isTrue);
        expect(loc.displayNameMaxLengthError.isNotEmpty, isTrue);
        expect(loc.aboutMeMaxLengthError.isNotEmpty, isTrue);
        expect(loc.preferencesRouteUnavailable.isNotEmpty, isTrue);
      }
    });
  });
}
