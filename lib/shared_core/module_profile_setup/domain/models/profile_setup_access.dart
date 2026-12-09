/// Trusted setup evidence supplied by the authenticated onboarding boundary.
/// This permits profile setup only and grants no module-home or lifecycle access.
class ProfileSetupAccess {
  const ProfileSetupAccess({
    required this.accountId,
    required this.eligibleModules,
    required this.currentPoliciesAccepted,
    this.socialOptIn = false,
    this.sessionSubject,
  });

  final String accountId;
  final Set<String> eligibleModules;
  final bool currentPoliciesAccepted;
  final bool socialOptIn;
  final String? sessionSubject;

  bool permits(String moduleId) =>
      accountId.trim().isNotEmpty &&
      currentPoliciesAccepted &&
      eligibleModules.contains(moduleId) &&
      (moduleId != 'social' || socialOptIn);
}
