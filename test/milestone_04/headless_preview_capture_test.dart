import 'dart:io';

import 'package:andril_mobile/features/learning/home/screens/learning_home_screen.dart';
import 'package:andril_mobile/features/learning/home/widgets/learning_home_action_grid.dart';
import 'package:andril_mobile/shared_core/authentication/login/screens/login_screen.dart';
import 'package:andril_mobile/shared_core/authentication/registration/screens/registration_screen.dart';
import 'package:andril_mobile/shared_core/authentication/verification/screens/account_verification_screen.dart';
import 'package:andril_mobile/shared_core/language_selection/data/repositories/shared_prefs_language_preference_repository.dart';
import 'package:andril_mobile/shared_core/language_selection/screens/choose_language_screen.dart';
import 'package:andril_mobile/shared_core/language_selection/viewmodels/language_selection_viewmodel.dart';
import 'package:andril_mobile/shared_core/module_activation/domain/entities/starter_module.dart';
import 'package:andril_mobile/shared_core/module_activation/domain/entities/starter_selection_result.dart';
import 'package:andril_mobile/shared_core/module_activation/domain/repositories/starter_module_repository.dart';
import 'package:andril_mobile/shared_core/module_activation/presentation/screens/starter_module_selection_screen.dart';
import 'package:andril_mobile/shared_core/module_profile_setup/presentation/screens/hobbies_profile_screen.dart';
import 'package:andril_mobile/shared_core/module_profile_setup/presentation/screens/hobbies_welcome_screen.dart';
import 'package:andril_mobile/shared_core/module_profile_setup/presentation/screens/learning_profile_screen.dart';
import 'package:andril_mobile/shared_core/module_profile_setup/presentation/screens/learning_welcome_screen.dart';
import 'package:andril_mobile/shared_core/module_profile_setup/presentation/screens/social_profile_screen.dart';
import 'package:andril_mobile/shared_core/module_profile_setup/presentation/screens/social_welcome_screen.dart';
import 'package:andril_mobile/shared_core/module_profile_setup/domain/models/profile_creation_config.dart';
import 'package:andril_mobile/shared_core/module_profile_setup/presentation/viewmodels/module_profile_viewmodel.dart';
import 'package:andril_mobile/shared_core/onboarding/presentation/screens/splash_screen.dart';
import 'package:andril_mobile/shared_core/onboarding/presentation/screens/welcome_screen.dart';
import 'package:andril_mobile/shared_core/onboarding/presentation/viewmodels/splash_viewmodel.dart';
import 'package:andril_mobile/shared_core/privacy/screens/eligibility_policies_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../shared_core/authentication/test_doubles/mock_auth_repository.dart';
import '../shared_core/module_profile_setup/test_doubles/mock_module_profile_repository.dart';
import '../shared_core/onboarding/visual_test_font.dart';
import '../shared_core/privacy/fixtures/synthetic_policy_fixtures.dart';
import '../shared_core/privacy/test_doubles/mock_eligibility_repository.dart';
import 'preview_capture.dart';

class _StaticStarterModules implements StarterModuleRepository {
  @override
  Future<List<StarterModule>> getAvailableModules() async =>
      StarterModule.defaults;

  @override
  Future<StarterSelectionResult> selectStarterModule({
    required String moduleId,
    bool socialConsentConfirmed = false,
  }) async =>
      StarterSelectionResult(
        selectedModuleId: moduleId,
        isSuccess: false,
        errorMessage: 'preview-only',
      );
}

void main() {
  setUpAll(loadVisualTestFont);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> capture(WidgetTester tester, String file, Widget child) async {
    await captureMilestone04Preview(tester: tester, fileName: file, child: child);
    expect(
      File('${milestone04PreviewDirectory().path}${Platform.pathSeparator}$file')
          .existsSync(),
      isTrue,
    );
  }

  testWidgets('splash', (tester) async {
    final vm = SplashViewModel(splashDuration: const Duration(hours: 10));
    await capture(tester, '01_splash.png', SplashScreen(viewModel: vm));
    vm.dispose();
  });

  testWidgets('choose language', (tester) async {
    final vm = LanguageSelectionViewModel(
      repository: SharedPrefsLanguagePreferenceRepository(),
    );
    await vm.loadSavedLanguage();
    await capture(
      tester,
      '02_choose_language.png',
      ChooseLanguageScreen(viewModel: vm),
    );
    vm.dispose();
  });

  testWidgets('welcome', (tester) async {
    await capture(tester, '03_welcome.png', const WelcomeScreen());
  });

  testWidgets('registration', (tester) async {
    await capture(
      tester,
      '04_registration.png',
      RegistrationScreen(authRepository: MockAuthRepository()),
    );
  });

  testWidgets('email verification', (tester) async {
    await capture(
      tester,
      '05_email_verification.png',
      AccountVerificationScreen(
        email: 'member@example.com',
        authRepository: MockAuthRepository(),
      ),
    );
  });

  testWidgets('login', (tester) async {
    await capture(
      tester,
      '06_login.png',
      LoginScreen(authRepository: MockAuthRepository()),
    );
  });

  testWidgets('eligibility policies', (tester) async {
    final eligRepo = MockEligibilityRepository(
      initialPolicies: SyntheticPolicyFixtures.defaultFixtures(),
    );
    await capture(
      tester,
      '09_eligibility_policies.png',
      EligibilityPoliciesScreen(repository: eligRepo),
    );
  });

  testWidgets('starter module selection', (tester) async {
    await capture(
      tester,
      '10_starter_module_selection.png',
      StarterModuleSelectionScreen(
        repository: _StaticStarterModules(),
        isSocialAuthorizedByServer: false,
      ),
    );
  });

  testWidgets('module welcome screens', (tester) async {
    await capture(
      tester,
      '11_learning_welcome.png',
      LearningWelcomeScreen(
        onGetStarted: () {},
        onBackToModuleSelection: () {},
      ),
    );
    await capture(
      tester,
      '13_hobbies_welcome.png',
      HobbiesWelcomeScreen(
        onGetStarted: () {},
        onBackToModuleSelection: () {},
      ),
    );
    await capture(
      tester,
      '15_social_welcome.png',
      SocialWelcomeScreen(
        onGetStarted: () {},
        onBackToModuleSelection: () {},
      ),
    );
  });

  testWidgets('module profile screens', (tester) async {
    final repo = MockModuleProfileRepository();
    await capture(
      tester,
      '12_learning_profile.png',
      LearningProfileScreen(
        viewModel: ModuleProfileViewModel(
          config: ProfileCreationConfig.learning(),
          repository: repo,
        ),
        onBack: () {},
        onContinue: () {},
      ),
    );
    await capture(
      tester,
      '14_hobbies_profile.png',
      HobbiesProfileScreen(
        viewModel: ModuleProfileViewModel(
          config: ProfileCreationConfig.hobbies(),
          repository: repo,
        ),
        onBack: () {},
        onContinue: () {},
      ),
    );
    await capture(
      tester,
      '16_social_profile_photo_required.png',
      SocialProfileScreen(
        viewModel: ModuleProfileViewModel(
          config: ProfileCreationConfig.social(),
          repository: repo,
          isSocialAuthorizedByServer: true,
        ),
        onBack: () {},
        onContinue: () {},
      ),
    );
  });

  testWidgets('learning home fixture', (tester) async {
    await capture(
      tester,
      'learning_home_fixture.png',
      const LearningHomeScreen(
        displayName: 'Preview Learner',
        statusText: 'TEST FIXTURE — simulated admission',
        goalTitle: 'Complete module setup',
        completionPercent: 40,
        weeklyCommitmentText: '3 hrs/week',
        actions: [
          LearningHomeActionItem(
            id: 'circles',
            title: 'Circles',
            icon: Icons.groups_outlined,
            unavailableReason: 'Preview only',
          ),
        ],
      ),
    );
  });

  testWidgets('module home placeholders', (tester) async {
    await capture(
      tester,
      'hobbies_home_fixture.png',
      const _FixtureModuleHome(label: 'Hobbies — TEST FIXTURE'),
    );
    await capture(
      tester,
      'social_home_fixture.png',
      const _FixtureModuleHome(label: 'Social — TEST FIXTURE'),
    );
  });
}

class _FixtureModuleHome extends StatelessWidget {
  const _FixtureModuleHome({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(label)),
        body: const Center(
          child: Text(
            'Simulated module home.\nNot live Backend admission.',
            textAlign: TextAlign.center,
          ),
        ),
      );
}