import '../../../core/network/api_client/andril_api_client.dart';
import '../../../core/security/session/session_controller.dart';

/// Server-authoritative module Home admission decision bound to a verified
/// [BackendSession], canonical [accountId], [module], and [profileId].
class ModuleHomeAdmission {
  const ModuleHomeAdmission._({
    required this.module,
    required this.admitted,
    required this.onboardingComplete,
    required this.moduleHomeAuthorized,
    required this.nextStep,
    required this.blockingDependency,
    required this.owner,
    required this.accountId,
    required this.profileId,
  });

  final String module;
  final bool admitted;
  final bool onboardingComplete;
  final bool moduleHomeAuthorized;
  final String nextStep;
  final String? blockingDependency;
  final BackendSession owner;
  final String accountId;
  final String profileId;

  bool get isAuthorized =>
      admitted && onboardingComplete && moduleHomeAuthorized;

  bool isValidFor({
    required SessionController session,
    required String expectedModule,
    required String expectedAccountId,
    required String expectedProfileId,
  }) =>
      session.backendSession == owner &&
      module == expectedModule &&
      accountId == expectedAccountId &&
      profileId == expectedProfileId;

  factory ModuleHomeAdmission.fromJson(
    Map<String, Object?> json, {
    required String expectedModule,
    required BackendSession owner,
    required String accountId,
    required String profileId,
  }) {
    const invalid = HandoffFailure(HandoffIssue.invalidResponse);
    final mod = json['module'];
    final admitted = json['admitted'];
    final complete = json['onboardingComplete'];
    final authorized = json['moduleHomeAuthorized'];
    final nextStep = json['nextStep'];
    final blocker = json['blockingDependency'];

    if (mod is! String ||
        mod != expectedModule ||
        admitted is! bool ||
        complete is! bool ||
        authorized is! bool ||
        nextStep is! String ||
        nextStep.isEmpty ||
        !json.containsKey('blockingDependency') ||
        (blocker != null && blocker is! String)) {
      throw invalid;
    }

    // Fail closed on inconsistent admission flags.
    if (authorized && (!admitted || !complete)) {
      throw invalid;
    }

    return ModuleHomeAdmission._(
      module: mod,
      admitted: admitted,
      onboardingComplete: complete,
      moduleHomeAuthorized: authorized,
      nextStep: nextStep,
      blockingDependency: blocker as String?,
      owner: owner,
      accountId: accountId,
      profileId: profileId,
    );
  }
}

/// Canonical repository for `GET /api/v1/onboarding/modules/{module}/admission`.
class ModuleAdmissionRepository {
  const ModuleAdmissionRepository(this._api, this._session);

  final AndrilApiClient _api;
  final SessionController _session;

  Future<ModuleHomeAdmission> checkAdmission({
    required String module,
    required BackendSession owner,
    required String accountId,
    required String profileId,
  }) async {
    final normModule = module.trim().toLowerCase();
    if (!const {'learning', 'hobbies', 'social'}.contains(normModule)) {
      throw ArgumentError('Unsupported module: $module');
    }
    if (_session.backendSession != owner) {
      throw const HandoffFailure(HandoffIssue.sessionChanged);
    }
    final json = await _api.requestModuleAdmission(normModule, owner);
    if (_session.backendSession != owner) {
      throw const HandoffFailure(HandoffIssue.sessionChanged);
    }
    return ModuleHomeAdmission.fromJson(
      json,
      expectedModule: normModule,
      owner: owner,
      accountId: accountId,
      profileId: profileId,
    );
  }
}
