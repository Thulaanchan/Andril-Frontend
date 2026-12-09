import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:andril_mobile/shared_core/authentication/login/screens/login_screen.dart';
import 'package:andril_mobile/shared_core/authentication/domain/entities/auth_result.dart';
import 'package:andril_mobile/shared_core/authentication/domain/entities/auth_user.dart';
import 'package:andril_mobile/shared_core/authentication/domain/repositories/onboarding_auth_repository.dart';
import 'package:andril_mobile/shared_core/authentication/password_recovery/screens/password_recovery_screen.dart';
import 'package:andril_mobile/shared_core/authentication/password_recovery/screens/password_reset_screen.dart';
import 'package:andril_mobile/shared_core/authentication/registration/screens/registration_screen.dart';
import 'package:andril_mobile/shared_core/authentication/verification/screens/account_verification_screen.dart';
import 'package:andril_mobile/shared_core/language_selection/data/repositories/shared_prefs_language_preference_repository.dart';
import 'package:andril_mobile/shared_core/language_selection/viewmodels/language_selection_viewmodel.dart';
import 'package:andril_mobile/shared_core/language_selection/screens/choose_language_screen.dart';
import 'package:andril_mobile/shared_core/module_activation/presentation/screens/starter_module_selection_screen.dart';
import 'package:andril_mobile/shared_core/module_activation/domain/entities/starter_module.dart';
import 'package:andril_mobile/shared_core/module_activation/domain/entities/starter_selection_result.dart';
import 'package:andril_mobile/shared_core/module_activation/domain/repositories/starter_module_repository.dart';
import 'package:andril_mobile/shared_core/onboarding/presentation/screens/splash_screen.dart';
import 'package:andril_mobile/shared_core/onboarding/presentation/screens/welcome_screen.dart';
import 'package:andril_mobile/shared_core/onboarding/presentation/viewmodels/splash_viewmodel.dart';
import 'package:andril_mobile/shared_core/privacy/screens/eligibility_policies_screen.dart';
import 'package:andril_mobile/shared_core/privacy/domain/entities/eligibility_result.dart';
import 'package:andril_mobile/shared_core/privacy/domain/entities/gender_type.dart';
import 'package:andril_mobile/shared_core/privacy/domain/entities/policy_document.dart';
import 'package:andril_mobile/shared_core/privacy/domain/repositories/eligibility_repository.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('captures all ten onboarding screens on Android', (tester) async {
    await binding.convertFlutterSurfaceToImage();

    Future<void> capture(String id, Widget screen) async {
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          home: screen,
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));
      await binding.takeScreenshot('screen_${id.padLeft(2, '0')}');
    }

    final splashViewModel =
        SplashViewModel(splashDuration: const Duration(hours: 1));
    await capture(
      '01',
      SplashScreen(viewModel: splashViewModel),
    );
    splashViewModel.dispose();

    final languageViewModel = LanguageSelectionViewModel(
      repository: SharedPrefsLanguagePreferenceRepository(),
    );
    await languageViewModel.loadSavedLanguage();
    await capture(
      '02',
      ChooseLanguageScreen(viewModel: languageViewModel),
    );
    languageViewModel.dispose();

    await capture('03', const WelcomeScreen());
    await capture(
      '04',
      RegistrationScreen(authRepository: _VisualAuthRepository()),
    );
    await capture(
      '05',
      AccountVerificationScreen(
        email: 'member@example.com',
        authRepository: _VisualAuthRepository(),
      ),
    );
    await capture(
      '06',
      LoginScreen(authRepository: _VisualAuthRepository()),
    );
    await capture(
      '07',
      PasswordRecoveryScreen(authRepository: _VisualAuthRepository()),
    );
    await capture(
      '08',
      PasswordResetScreen(
        authRepository: _VisualAuthRepository(),
        recoveryToken: 'visual-test-recovery-token',
      ),
    );
    await capture(
      '09',
      EligibilityPoliciesScreen(repository: _VisualEligibilityRepository()),
    );
    await capture(
      '10',
      StarterModuleSelectionScreen(
        repository: _VisualStarterModuleRepository(),
      ),
    );
  });
}

/// Isolated visual fixture: actions fail closed and never authenticate a user.
class _VisualAuthRepository implements OnboardingAuthRepository {
  AuthResult _rejected() => const AuthResult.failure(
        AuthFailure(
          type: AuthFailureType.serviceUnavailable,
          message: 'Visual preview only; authentication is unavailable.',
        ),
      );

  @override
  Future<bool> hasValidRecoveryContext({String? recoveryToken}) async => true;

  @override
  Future<AuthResult> registerWithEmail({
    required String email,
    required String password,
  }) async =>
      _rejected();

  @override
  Future<AuthResult> verifyEmailOtp({
    required String email,
    required String token,
  }) async =>
      _rejected();

  @override
  Future<AuthResult> resendVerificationOtp({required String email}) async =>
      _rejected();

  @override
  Future<AuthResult> logInWithEmail({
    required String email,
    required String password,
  }) async =>
      _rejected();

  @override
  Future<AuthResult> logInWithGoogle() async => _rejected();

  @override
  Future<AuthResult> sendPasswordResetEmail({required String email}) async =>
      _rejected();

  @override
  Future<AuthResult> resetPasswordWithRecovery({
    required String newPassword,
    String? recoveryToken,
  }) async =>
      _rejected();

  @override
  Future<AuthUser?> getCurrentUser() async => null;

  @override
  Future<void> logOut() async {}
}

/// Synthetic policy metadata is confined to this visual capture test.
class _VisualEligibilityRepository implements EligibilityRepository {
  static const _documents = <PolicyDocument>[
    PolicyDocument(
      id: 'terms_of_service',
      title: 'Terms of Service',
      version: 'test-only',
      languageCode: 'en',
      url: 'https://andril.app/policies/terms',
      isSynthetic: true,
    ),
    PolicyDocument(
      id: 'privacy_policy',
      title: 'Privacy Policy',
      version: 'test-only',
      languageCode: 'en',
      url: 'https://andril.app/policies/privacy',
      isSynthetic: true,
    ),
    PolicyDocument(
      id: 'community_guidelines',
      title: 'Community Guidelines',
      version: 'test-only',
      languageCode: 'en',
      url: 'https://andril.app/policies/community-guidelines',
      isSynthetic: true,
    ),
  ];

  @override
  Future<bool> checkPolicyAvailability() async => true;

  @override
  Future<List<PolicyDocument>> getPolicyDocuments() async => _documents;

  @override
  Future<EligibilityResult> submitEligibility({
    required DateTime dateOfBirth,
    required GenderType gender,
    required bool termsAccepted,
    required bool privacyAccepted,
  }) async =>
      EligibilityResult.serviceUnavailable;
}

/// Test-only module data; any attempted selection fails closed.
class _VisualStarterModuleRepository implements StarterModuleRepository {
  @override
  Future<List<StarterModule>> getAvailableModules() async =>
      StarterModule.defaults;

  @override
  Future<StarterSelectionResult> selectStarterModule({
    required String moduleId,
    bool socialConsentConfirmed = false,
  }) async =>
      StarterSelectionResult.serviceUnavailable;
}
