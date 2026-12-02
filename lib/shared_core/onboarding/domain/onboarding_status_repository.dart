import '../../../core/network/api_client/andril_api_client.dart';
import '../../../core/security/session/session_controller.dart';

enum StarterModule { learning, hobbies, social }

enum SetupEvidence { incomplete, completeEntryUnavailable, unknown }

class OnboardingProgress {
  const OnboardingProgress._({
    required this.identityVerified,
    required this.accountInitialized,
    required this.demographicsComplete,
    required this.currentPoliciesAccepted,
    required this.starterModuleSelected,
    required this.privateProfileComplete,
  });

  final bool identityVerified;
  final bool accountInitialized;
  final bool demographicsComplete;
  final bool currentPoliciesAccepted;
  final bool starterModuleSelected;
  final bool privateProfileComplete;
}

class OnboardingStatus {
  const OnboardingStatus._(
    this.nextStep,
    this.progress,
    this.selectedModule,
    this.blockingDependency,
    this.onboardingComplete,
    this.moduleHomeAuthorized,
  );

  final String nextStep;
  final OnboardingProgress progress;
  final String? selectedModule;
  final String? blockingDependency;
  final bool onboardingComplete;
  final bool moduleHomeAuthorized;

  static const Set<String> knownNextSteps = {
    'initialize_account',
    'complete_demographics',
    'age_ineligible',
    'review_policies',
    'select_starter',
    'profile_setup',
    'activate_module',
    'reactivate_module',
    'create_private_profile',
    'complete_module_setup',
    'onboarding_complete',
    'account_restricted',
  };

  static const Set<String?> knownBlockingDependencies = {
    null,
    'private_profile_infrastructure',
    'private_profile_missing',
    'social_display_name',
    'social_profile_visibility',
    'hobbies_display_name',
    'hobbies_profile_bio',
    'hobbies_profile_visibility',
    'learning_display_name',
    'learning_profile_bio',
    'learning_profile_visibility',
    'learning_setup_incomplete',
    'learning_setup_unavailable',
    'account_standing_restricted',
    'module_lifecycle_inactive',
    'module_not_active',
    'approved_profile_contract',
  };

  StarterModule? get starterModule => switch (selectedModule) {
    'learning' => StarterModule.learning,
    'hobbies' => StarterModule.hobbies,
    'social' => StarterModule.social,
    _ => null,
  };

  SetupEvidence get setupEvidence {
    if (!knownNextSteps.contains(nextStep) ||
        (selectedModule != null && starterModule == null) ||
        !knownBlockingDependencies.contains(blockingDependency)) {
      return SetupEvidence.unknown;
    }
    if (!onboardingComplete) return SetupEvidence.incomplete;
    return starterModule == StarterModule.social &&
            (nextStep == 'profile_setup' ||
                nextStep == 'onboarding_complete') &&
            blockingDependency == null &&
            progress.identityVerified &&
            progress.accountInitialized &&
            progress.demographicsComplete &&
            progress.currentPoliciesAccepted &&
            progress.starterModuleSelected &&
            progress.privateProfileComplete
        ? SetupEvidence.completeEntryUnavailable
        : SetupEvidence.unknown;
  }

  factory OnboardingStatus.fromJson(Map<String, Object?> json) {
    const invalid = HandoffFailure(HandoffIssue.invalidResponse);
    final next = json['nextStep'];
    final evidence = json['progress'];
    final module = json['selectedModule'];
    final blocker = json['blockingDependency'];
    final complete = json['onboardingComplete'];
    final authorized = json['moduleHomeAuthorized'];
    if (next is! String ||
        next.isEmpty ||
        evidence is! Map<String, Object?> ||
        !json.containsKey('selectedModule') ||
        !json.containsKey('blockingDependency') ||
        (module != null && module is! String) ||
        (blocker != null && blocker is! String) ||
        complete is! bool ||
        authorized is! bool ||
        (authorized && (!complete || module == null)) ||
        evidence['identityVerified'] != true) {
      throw invalid;
    }
    bool flag(String key) {
      final value = evidence[key];
      if (value is! bool) throw invalid;
      return value;
    }

    return OnboardingStatus._(
      next,
      OnboardingProgress._(
        identityVerified: flag('identityVerified'),
        accountInitialized: flag('accountInitialized'),
        demographicsComplete: flag('demographicsComplete'),
        currentPoliciesAccepted: flag('currentPoliciesAccepted'),
        starterModuleSelected: flag('starterModuleSelected'),
        privateProfileComplete: flag('privateProfileComplete'),
      ),
      module as String?,
      blocker as String?,
      complete,
      authorized,
    );
  }
}

class OnboardingStatusRepository {
  const OnboardingStatusRepository(this._api);
  final AndrilApiClient _api;

  Future<OnboardingStatus> read(BackendSession session) async =>
      OnboardingStatus.fromJson(
        await _api.request(AccountEndpoint.onboarding, session),
      );
}
