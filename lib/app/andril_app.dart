import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_config.dart';
import '../core/network/api_client/andril_api_client.dart';
import '../core/security/session/session_controller.dart';
import '../shared_core/account/account_handoff_controller.dart';
import '../shared_core/authentication/domain/canonical_logout_service.dart';
import '../shared_core/authentication/data/repositories/native_google_auth_repository.dart';
import '../shared_core/authentication/data/repositories/supabase_auth_repository.dart';
import '../shared_core/authentication/data/repositories/supabase_onboarding_auth_repository.dart';
import '../shared_core/authentication/data/repositories/supabase_password_security_repository.dart';
import '../shared_core/authentication/domain/repositories/onboarding_auth_repository.dart';
import '../shared_core/module_activation/data/repositories/api_starter_module_repository.dart';
import '../shared_core/module_activation/domain/repositories/starter_module_repository.dart';
import '../shared_core/module_profile_setup/data/repositories/api_module_profile_repository.dart';
import '../shared_core/module_profile_setup/domain/models/profile_setup_access.dart';
import '../shared_core/module_profile_setup/domain/services/module_preferences_navigator.dart';
import '../shared_core/module_profile_setup/domain/repositories/module_profile_repository.dart';
import '../shared_core/onboarding/domain/onboarding_status_repository.dart';
import '../shared_core/onboarding/presentation/screens/onboarding_flow_coordinator.dart';
import '../shared_core/privacy/data/repositories/api_eligibility_repository.dart';
import '../shared_core/privacy/domain/repositories/eligibility_repository.dart';
import '../shared_core/settings/navigation/settings_navigation.dart';
import 'bootstrap/authenticated_hobbies_boundary.dart';
import 'bootstrap/authenticated_learning_boundary.dart';
import 'bootstrap/authenticated_social_boundary.dart';
import 'bootstrap/social_onboarding_preferences.dart';
import 'bootstrap/scaffold_home.dart';
import 'dependencies/supabase_bootstrap.dart';
import 'themes/learning/learning_theme.dart';

/// Hosts the onboarding flow, starter scaffold, or a caller-supplied router after auth startup.
class AndrilApp extends StatefulWidget {
  const AndrilApp({
    super.key,
    this.routerConfig,
    this.initialize = initializeAuthFoundation,
    this.createHandoff = _createAccountHandoff,
    this.unauthenticatedHome = const OnboardingFlowCoordinator(),
    this.composeAuthenticatedLearning = true,
  });

  /// Starter shell constructor preserving access to [ScaffoldHome] for technical scaffolding verification.
  const AndrilApp.starterShell({
    super.key,
    this.routerConfig,
    this.initialize = initializeAuthFoundation,
    this.createHandoff = _createAccountHandoff,
    this.unauthenticatedHome = const ScaffoldHome(),
  }) : composeAuthenticatedLearning = false;

  final RouterConfig<Object>? routerConfig;
  final Future<SessionController> Function() initialize;
  final AccountHandoffController? Function(SessionController) createHandoff;
  final Widget unauthenticatedHome;
  final bool composeAuthenticatedLearning;

  @override
  State<AndrilApp> createState() => _AndrilAppState();
}

class _AndrilAppState extends State<AndrilApp> {
  SessionController? _session;
  AccountHandoffController? _handoff;
  OnboardingAuthRepository? _authRepository;
  EligibilityRepository? _eligibilityRepository;
  StarterModuleRepository? _starterModuleRepository;
  ModuleProfileRepository? _moduleProfileRepository;
  AppConfig? _runtimeConfig;
  CanonicalLogoutService? _logoutService;
  String? _error;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      final controller = await widget.initialize();
      if (!mounted) {
        controller.dispose();
        return;
      }
      final AccountHandoffController? handoff;
      try {
        handoff = widget.createHandoff(controller);
      } catch (_) {
        controller.dispose();
        rethrow;
      }
      final runtime = supabaseRuntimeClientsFor(controller);
      OnboardingAuthRepository? authRepo;
      EligibilityRepository? eligibilityRepo;
      StarterModuleRepository? starterRepo;
      ModuleProfileRepository? moduleProfileRepo;
      AppConfig? runtimeConfig;
      if (runtime != null) {
        final api = handoff?.api ?? AndrilApiClient(runtime.config, controller);
        runtimeConfig = runtime.config;
        authRepo = SupabaseOnboardingAuthRepository.fromSession(
          sessionController: controller,
          authRepository: SupabaseAuthRepository(runtime.auth),
          googleAuthRepository: NativeGoogleAuthRepository(
            GoogleSignIn.instance,
            runtime.auth,
            serverClientId: runtime.config.googleServerClientId,
          ),
          passwordSecurityRepository: SupabasePasswordSecurityRepository(
            runtime.auth,
            controller,
            recoveryRedirect: runtime.config.authRedirectUrl,
          ),
          interactiveAdmission: runtime.admission,
          onSignOut: runtime.sessionSource.signOutInteractive,
        );
        eligibilityRepo = ApiEligibilityRepository(api, controller);
        starterRepo = ApiStarterModuleRepository(api, controller);
        moduleProfileRepo = ApiModuleProfileRepository(api, controller);
      } else if (handoff != null) {
        eligibilityRepo = ApiEligibilityRepository(handoff.api, controller);
        starterRepo = ApiStarterModuleRepository(handoff.api, controller);
        moduleProfileRepo = ApiModuleProfileRepository(handoff.api, controller);
      }
      setState(() {
        _session = controller;
        _handoff = handoff;
        _authRepository = authRepo;
        _eligibilityRepository = eligibilityRepo;
        _starterModuleRepository = starterRepo;
        _moduleProfileRepository = moduleProfileRepo;
        _runtimeConfig = runtimeConfig;
        _logoutService = CanonicalLogoutService(
          session: controller,
          api:
              handoff?.api ??
              (runtime != null
                  ? AndrilApiClient(runtime.config, controller)
                  : null),
          onProviderSignOut: runtime?.sessionSource.signOutInteractive,
        );
      });
    } catch (error) {
      if (!mounted) return;
      setState(
        () => _error = error is ConfigurationException
            ? 'Authentication configuration required.'
            : 'Authentication setup unavailable.',
      );
    }
  }

  @override
  void dispose() {
    _handoff?.dispose();
    _session?.dispose();
    super.dispose();
  }

  bool get _hasCustomUnauthenticatedHome =>
      widget.unauthenticatedHome.runtimeType != OnboardingFlowCoordinator;

  Widget _buildOnboarding({
    required BuildContext context,
    required SessionController session,
    required AccountHandoffController? handoff,
    OnboardingStatus? initialStatus,
  }) {
    if (_hasCustomUnauthenticatedHome) {
      return widget.unauthenticatedHome;
    }
    final account = handoff?.account;
    final status = initialStatus ?? handoff?.status;
    final activeModule = handoff?.activeModule ?? status?.selectedModule;
    final ProfileSetupAccess? setupAccess;
    if (account != null &&
        status != null &&
        activeModule != null &&
        status.progress.currentPoliciesAccepted) {
      setupAccess = ProfileSetupAccess(
        accountId: account.accountId,
        eligibleModules: {activeModule},
        currentPoliciesAccepted: status.progress.currentPoliciesAccepted,
        socialOptIn: activeModule == 'social',
        sessionSubject: session.subject,
      );
    } else {
      setupAccess = null;
    }

    return OnboardingFlowCoordinator(
      sessionController: session,
      authRepository: _authRepository,
      eligibilityRepository: _eligibilityRepository,
      starterModuleRepository: _starterModuleRepository,
      moduleProfileRepository: _moduleProfileRepository,
      profileSetupAccess: setupAccess,
      initialStatus: status,
      isSocialAuthorizedByServer:
          handoff?.socialAdultEligible == true &&
          handoff?.socialOptedIn == true,
      onAuthSuccess: (_) => handoff?.retry(),
      onOnboardingCompleted: (_) => handoff?.retry(),
      onProfileCreationCompleted: (_) => handoff?.retry(),
      openModulePreferences: (module, route) => _openModulePreferences(
        context,
        session,
        handoff,
        setupAccess,
        module,
        route,
      ),
    );
  }

  Future<bool> _openModulePreferences(
    BuildContext context,
    SessionController session,
    AccountHandoffController? handoff,
    ProfileSetupAccess? access,
    String module,
    String route,
  ) async {
    if (!mounted ||
        !context.mounted ||
        module != 'social' ||
        route != ModulePreferencesNavigator.socialPreferencesRoute ||
        session.phase != SessionPhase.signedIn ||
        handoff == null ||
        access == null ||
        !access.eligibleModules.contains('social') ||
        handoff.account?.accountId != access.accountId ||
        !handoff.socialAdultEligible ||
        !handoff.socialOptedIn) {
      return false;
    }
    final owner = session.backendSession;
    if (owner == null || access.sessionSubject != session.subject) return false;
    final completed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        settings: const RouteSettings(
          name: ModulePreferencesNavigator.socialPreferencesRoute,
        ),
        builder: (_) => SocialOnboardingPreferences(
          session: session,
          handoff: handoff,
          appConfig: _runtimeConfig,
        ),
      ),
    );
    return completed == true &&
        mounted &&
        session.backendSession == owner &&
        handoff.account?.accountId == access.accountId &&
        handoff.socialAdultEligible &&
        handoff.socialOptedIn;
  }

  Widget _buildAuthenticatedHome(
    BuildContext context,
    SessionController session,
    AccountHandoffController handoff,
  ) {
    if (handoff.loading ||
        (handoff.account == null && handoff.failure == null)) {
      return const _BootstrapMessage(null);
    }
    if (handoff.failure != null) {
      return _HandoffErrorScaffold(onRetry: handoff.retry);
    }
    final status = handoff.status;
    if (status == null) {
      return _HandoffErrorScaffold(onRetry: handoff.retry);
    }
    final activeModule = handoff.activeModule;
    final canEnterModule =
        status.nextStep == 'profile_setup' ||
        status.nextStep == 'onboarding_complete' ||
        (activeModule != null && activeModule != status.selectedModule);
    if (activeModule == 'learning' &&
        canEnterModule &&
        handoff.learningHome != null) {
      return AuthenticatedLearningBoundary(
        session: session,
        handoff: handoff,
        onboardingHome: _buildOnboarding(
          context: context,
          session: session,
          handoff: handoff,
          initialStatus: status,
        ),
      );
    }
    if (activeModule == 'hobbies' &&
        canEnterModule &&
        handoff.hobbiesProfile != null) {
      return AuthenticatedHobbiesBoundary(
        session: session,
        handoff: handoff,
        onboardingHome: _buildOnboarding(
          context: context,
          session: session,
          handoff: handoff,
          initialStatus: status,
        ),
      );
    }
    if (activeModule == 'social' &&
        canEnterModule &&
        handoff.socialProfile != null &&
        handoff.socialAdultEligible &&
        handoff.socialOptedIn) {
      return AuthenticatedSocialBoundary(
        session: session,
        handoff: handoff,
        appConfig: _runtimeConfig,
        onboardingHome: _buildOnboarding(
          context: context,
          session: session,
          handoff: handoff,
          initialStatus: status,
        ),
      );
    }
    return _buildOnboarding(
      context: context,
      session: session,
      handoff: handoff,
      initialStatus: status,
    );
  }

  bool get _hasApprovedRecoveryFlow {
    final session = _session;
    if (session == null || _authRepository == null) return false;
    final runtime = supabaseRuntimeClientsFor(session);
    return runtime?.config.authRedirectUrl != null;
  }

  Widget _gate(BuildContext context, Widget? child) {
    if (_error case final error?) return _BootstrapMessage(error);
    final session = context.watch<SessionController?>();
    return switch (session?.phase) {
      null || SessionPhase.restoring => const _BootstrapMessage(null),
      SessionPhase.unavailable => const _BootstrapMessage(
        'Authentication session unavailable.',
      ),
      SessionPhase.recovery =>
        widget.routerConfig == null &&
                widget.composeAuthenticatedLearning &&
                _hasApprovedRecoveryFlow
            ? OnboardingFlowCoordinator(
                sessionController: session,
                authRepository: _authRepository,
                isRecoveryOnlySession: true,
              )
            : const _BootstrapMessage(
                'Password recovery requires the approved recovery flow.',
              ),
      SessionPhase.signedIn || SessionPhase.signedOut =>
        child ?? const _BootstrapMessage('Navigation unavailable.'),
    };
  }

  @override
  Widget build(BuildContext context) {
    final routerConfig = widget.routerConfig;
    final Widget app;
    if (routerConfig == null) {
      app = MaterialApp(
        title: 'ANDRIL',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF364B66)),
          useMaterial3: true,
        ),
        home: !widget.composeAuthenticatedLearning
            ? widget.unauthenticatedHome
            : Builder(
                builder: (context) {
                  final session = context.watch<SessionController?>();
                  final handoff = context.watch<AccountHandoffController?>();
                  if (session == null) {
                    return widget.unauthenticatedHome;
                  }
                  if (session.phase == SessionPhase.signedIn &&
                      handoff != null) {
                    return _buildAuthenticatedHome(context, session, handoff);
                  }
                  return _buildOnboarding(
                    context: context,
                    session: session,
                    handoff: handoff,
                  );
                },
              ),
        onGenerateRoute: SettingsRoutes.onGenerateRoute,
        builder: _gate,
      );
    } else {
      app = MaterialApp.router(
        title: 'ANDRIL',
        debugShowCheckedModeBanner: false,
        theme: LearningTheme.theme,
        routerConfig: routerConfig,
        builder: _gate,
      );
    }
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<SessionController?>.value(value: _session),
        ChangeNotifierProvider<AccountHandoffController?>.value(
          value: _handoff,
        ),
        Provider<CanonicalLogoutService?>.value(value: _logoutService),
      ],
      child: app,
    );
  }
}

AccountHandoffController? _createAccountHandoff(SessionController session) {
  if (!session.supportsBackend) return null;
  return AccountHandoffController(
    session,
    AndrilApiClient(AppConfig.fromEnvironment(), session),
    loadExtendedModuleBindings: true,
    synchronizeTrustedSession: true,
  );
}

class _HandoffErrorScaffold extends StatelessWidget {
  const _HandoffErrorScaffold({required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('ANDRIL')),
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Account verification unavailable. Please try again.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    ),
  );
}

class _BootstrapMessage extends StatelessWidget {
  const _BootstrapMessage(this.message);
  final String? message;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('ANDRIL')),
    body: Center(
      child: message == null
          ? const CircularProgressIndicator(
              semanticsLabel: 'Restoring authentication',
            )
          : Padding(
              padding: const EdgeInsets.all(24),
              child: Text(message!, textAlign: TextAlign.center),
            ),
    ),
  );
}
