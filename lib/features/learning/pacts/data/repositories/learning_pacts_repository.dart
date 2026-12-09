import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/features/learning/shared/learning_activity_client.dart';
import 'package:andril_mobile/shared_core/account/data/learning_profile_binding.dart';
import '../../domain/entities/learning_pact.dart';
import '../../domain/repositories/i_learning_pacts_repository.dart';

/// Concrete repository implementation for Learning Pacts (LRN-03).
///
/// Connects to `/api/learning/activities/Pact` via [AndrilApiClient] when
/// [isBackendActivated] is true and an authenticated Learning session is supplied.
class LearningPactsRepository implements ILearningPactsRepository {
  final bool isBackendActivated;
  final AndrilApiClient? _api;
  final SessionController? _sessionController;
  final LearningProfileBinding? _profileBinding;

  const LearningPactsRepository({
    this.isBackendActivated = false,
    AndrilApiClient? api,
    SessionController? sessionController,
    LearningProfileBinding? profileBinding,
  })  : _api = api,
        _sessionController = sessionController,
        _profileBinding = profileBinding;

  LearningActivityHttpClient? get _client {
    if (!isBackendActivated || _api == null || _sessionController == null) {
      return null;
    }
    return LearningActivityHttpClient(
      api: _api,
      session: _sessionController,
      binding: _profileBinding,
    );
  }

  LearningPactsResult<T> _mapFailure<T>(Object error) {
    if (error is HandoffFailure) {
      return switch (error.issue) {
        HandoffIssue.reauthenticationRequired ||
        HandoffIssue.verificationRequired ||
        HandoffIssue.sessionChanged ||
        HandoffIssue.forbidden =>
          const LearningPactsResult.failure(
            errorMessage: 'Learning Pacts access is denied.',
            failureType: LearningPactsFailureType.accessDenied,
          ),
        HandoffIssue.badRequest => const LearningPactsResult.failure(
            errorMessage: 'Invalid Learning Pact request.',
            failureType: LearningPactsFailureType.validationError,
          ),
        HandoffIssue.invalidResponse when error.statusCode == 404 =>
          const LearningPactsResult.failure(
            errorMessage: 'Learning Pact was not found.',
            failureType: LearningPactsFailureType.notFound,
          ),
        _ => const LearningPactsResult.failure(
            errorMessage: LearningPact.disconnectedNotice,
            failureType: LearningPactsFailureType.serviceUnavailable,
          ),
      };
    }
    return const LearningPactsResult.failure(
      errorMessage: 'Learning Pacts request failed.',
      failureType: LearningPactsFailureType.unknown,
    );
  }

  LearningPact _toPact(
    LearningActivitySnapshot snap, {
    String? title,
    String? sharedGoal,
    String? partnerProfileId,
    String? partnerDisplayName,
    String? duration,
    String? studyPlan,
  }) {
    final selfId = _client?.currentProfileId.isNotEmpty == true
        ? _client!.currentProfileId
        : 'proposer-${snap.id}';
    final partnerId = (partnerProfileId != null && partnerProfileId != selfId)
        ? partnerProfileId
        : 'partner-${snap.id}';
    final status = LearningPactStatus.parse(snap.status);
    final commitments = snap.commitments
        .map((c) => PactCommitment(
              id: c.id,
              pactId: snap.id,
              text: c.text,
            ))
        .toList();
    return LearningPact.create(
      id: snap.id,
      title: (title != null && title.trim().isNotEmpty)
          ? title.trim()
          : (snap.commitments.isNotEmpty
              ? snap.commitments.first.text
              : 'Learning Pact'),
      sharedGoal: (sharedGoal != null && sharedGoal.trim().isNotEmpty)
          ? sharedGoal.trim()
          : (snap.status ?? 'Shared learning goal'),
      duration: duration,
      studyPlan: studyPlan,
      proposerProfileId: selfId,
      proposerDisplayName: 'Learner',
      status: status,
      participants: [
        PactParticipation(
          participantProfileId: selfId,
          participantDisplayName: 'Learner',
          decision: PactInvitationDecision.accepted,
        ),
        PactParticipation(
          participantProfileId: partnerId,
          participantDisplayName: (partnerDisplayName != null &&
                  partnerDisplayName.trim().isNotEmpty)
              ? partnerDisplayName.trim()
              : 'Partner',
          decision: status.isActive || status.isCompleted
              ? PactInvitationDecision.accepted
              : PactInvitationDecision.pending,
        ),
      ],
      commitments: commitments,
    );
  }

  @override
  Future<LearningPactsResult<List<LearningPact>>> getPacts() async {
    final client = _client;
    if (client == null) {
      return const LearningPactsResult.failure(
        errorMessage: LearningPact.disconnectedNotice,
        failureType: LearningPactsFailureType.serviceUnavailable,
      );
    }
    try {
      final items = await client.list(LearningActivityKind.pact);
      return LearningPactsResult.success(
        List<LearningPact>.unmodifiable(items.map((s) => _toPact(s))),
      );
    } catch (error) {
      return _mapFailure<List<LearningPact>>(error);
    }
  }

  @override
  Future<LearningPactsResult<LearningPact>> getPactById(String pactId) async {
    final cleanId = pactId.trim();
    if (cleanId.isEmpty) {
      return const LearningPactsResult.failure(
        errorMessage: 'A pact identifier is required.',
        failureType: LearningPactsFailureType.validationError,
      );
    }
    final client = _client;
    if (client == null) {
      return const LearningPactsResult.failure(
        errorMessage: LearningPact.disconnectedNotice,
        failureType: LearningPactsFailureType.serviceUnavailable,
      );
    }
    try {
      final snap = await client.read(LearningActivityKind.pact, cleanId);
      return LearningPactsResult.success(_toPact(snap));
    } catch (error) {
      return _mapFailure<LearningPact>(error);
    }
  }

  @override
  Future<LearningPactsResult<LearningPact>> proposePact({
    required String title,
    required String sharedGoal,
    required String partnerProfileId,
    required String partnerDisplayName,
    String? partnerAvatarUrl,
    String? duration,
    String? studyPlan,
    Iterable<String>? commitmentTexts,
  }) async {
    final cleanTitle = title.trim();
    final cleanGoal = sharedGoal.trim();
    final cleanPartnerId = partnerProfileId.trim();
    final cleanPartnerName = partnerDisplayName.trim();
    if (cleanTitle.isEmpty ||
        cleanGoal.isEmpty ||
        cleanPartnerId.isEmpty ||
        cleanPartnerName.isEmpty) {
      return const LearningPactsResult.failure(
        errorMessage:
            'Pact title, shared goal, and valid partner profile ID are required.',
        failureType: LearningPactsFailureType.validationError,
      );
    }
    final client = _client;
    if (client == null) {
      return const LearningPactsResult.failure(
        errorMessage: LearningPact.disconnectedNotice,
        failureType: LearningPactsFailureType.serviceUnavailable,
      );
    }
    if (!LearningActivityHttpClient.isUuid(cleanPartnerId)) {
      return const LearningPactsResult.failure(
        errorMessage: 'Valid partner profile ID is required.',
        failureType: LearningPactsFailureType.validationError,
      );
    }
    try {
      final commitments = <String>[
        cleanTitle,
        if (commitmentTexts != null)
          ...commitmentTexts
              .map((t) => t.trim())
              .where((t) => t.isNotEmpty),
      ];
      final snap = await client.create(LearningActivityKind.pact, {
        'targetProfiles': [cleanPartnerId],
        'commitments': commitments,
      });
      return LearningPactsResult.success(_toPact(
        snap,
        title: cleanTitle,
        sharedGoal: cleanGoal,
        partnerProfileId: cleanPartnerId,
        partnerDisplayName: cleanPartnerName,
        duration: duration,
        studyPlan: studyPlan,
      ));
    } catch (error) {
      return _mapFailure<LearningPact>(error);
    }
  }

  Future<LearningPactsResult<LearningPact>> _transition(
    String pactId,
    LearningActivityAction action, {
    String? goalId,
    int? progressPercent,
  }) async {
    final cleanId = pactId.trim();
    if (cleanId.isEmpty) {
      return const LearningPactsResult.failure(
        errorMessage: 'A pact identifier is required.',
        failureType: LearningPactsFailureType.validationError,
      );
    }
    final client = _client;
    if (client == null) {
      return const LearningPactsResult.failure(
        errorMessage: LearningPact.disconnectedNotice,
        failureType: LearningPactsFailureType.serviceUnavailable,
      );
    }
    try {
      final snap = await client.command(
        LearningActivityKind.pact,
        cleanId,
        action,
        goalId: goalId,
        progressPercent: progressPercent,
      );
      return LearningPactsResult.success(_toPact(snap));
    } catch (error) {
      return _mapFailure<LearningPact>(error);
    }
  }

  @override
  Future<LearningPactsResult<LearningPact>> acceptPact(String pactId) =>
      _transition(pactId, LearningActivityAction.accept);

  @override
  Future<LearningPactsResult<LearningPact>> declinePact(String pactId) =>
      _transition(pactId, LearningActivityAction.decline);

  @override
  Future<LearningPactsResult<LearningPact>> cancelPact(String pactId) =>
      _transition(pactId, LearningActivityAction.cancel);

  @override
  Future<LearningPactsResult<LearningPact>> withdrawPact(String pactId) =>
      _transition(pactId, LearningActivityAction.withdraw);

  @override
  Future<LearningPactsResult<LearningPact>> confirmCompletion(String pactId) =>
      _transition(pactId, LearningActivityAction.confirmCompletion);

  @override
  Future<LearningPactsResult<LearningPact>> updateCommitmentProgress({
    required String pactId,
    required String commitmentId,
    required bool isCompleted,
  }) =>
      _transition(
        pactId,
        LearningActivityAction.updateGoalProgress,
        goalId: commitmentId.trim(),
        progressPercent: isCompleted ? 100 : 0,
      );
}
