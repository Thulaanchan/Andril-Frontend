import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/features/learning/shared/learning_activity_client.dart';
import 'package:andril_mobile/shared_core/account/data/learning_profile_binding.dart';
import '../../domain/entities/learning_growth_evidence.dart';
import '../../domain/entities/learning_mentorship.dart';
import '../../domain/entities/learning_topic_gap.dart';
import '../../domain/repositories/i_learning_growth_repository.dart';

/// Concrete implementation of [ILearningGrowthRepository] (LRN-04).
///
/// Connects GrowthSelfReport, MentorshipOffer, and MentorshipRequest to
/// `/api/learning/activities/{kind}` when [isBackendActivated] is true;
/// topic gaps remain fail-closed as no dedicated endpoint is exposed.
class LearningGrowthRepository implements ILearningGrowthRepository {
  final bool isBackendActivated;
  final AndrilApiClient? _api;
  final SessionController? _sessionController;
  final LearningProfileBinding? _profileBinding;

  const LearningGrowthRepository({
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

  LearningGrowthResult<T> _mapFailure<T>(Object error) {
    if (error is HandoffFailure) {
      return switch (error.issue) {
        HandoffIssue.reauthenticationRequired ||
        HandoffIssue.verificationRequired ||
        HandoffIssue.sessionChanged ||
        HandoffIssue.forbidden =>
          const LearningGrowthResult.failure(
            errorMessage: 'Learning Growth access is denied.',
            failureType: LearningGrowthFailureType.accessDenied,
          ),
        HandoffIssue.badRequest => const LearningGrowthResult.failure(
            errorMessage: 'Invalid Learning Growth request.',
            failureType: LearningGrowthFailureType.validationError,
          ),
        HandoffIssue.invalidResponse when error.statusCode == 404 =>
          const LearningGrowthResult.failure(
            errorMessage: 'Learning Growth record was not found.',
            failureType: LearningGrowthFailureType.notFound,
          ),
        _ => const LearningGrowthResult.failure(
            errorMessage: LearningGrowthEvidence.disconnectedNotice,
            failureType: LearningGrowthFailureType.serviceUnavailable,
          ),
      };
    }
    return const LearningGrowthResult.failure(
      errorMessage: 'Learning Growth request failed.',
      failureType: LearningGrowthFailureType.unknown,
    );
  }

  LearningGrowthEvidence _toEvidence(
    LearningActivitySnapshot snap, {
    String? title,
    String? description,
  }) {
    final profileId = _client?.currentProfileId.isNotEmpty == true
        ? _client!.currentProfileId
        : snap.id;
    final accountId = _profileBinding?.accountId.isNotEmpty == true
        ? _profileBinding!.accountId
        : profileId;
    return LearningGrowthEvidence(
      id: snap.id,
      accountId: accountId,
      learningProfileId: profileId,
      kind: LearningEvidenceKind.selfReported,
      title: (title != null && title.trim().isNotEmpty)
          ? title.trim()
          : (snap.commitments.isNotEmpty
              ? snap.commitments.first.text
              : 'Self-reported evidence'),
      description: (description != null && description.trim().isNotEmpty)
          ? description.trim()
          : (snap.status ?? 'Recorded learning evidence'),
      skillIds: snap.skillIds,
    );
  }

  LearningMentorshipOffer _toOffer(LearningActivitySnapshot snap) {
    return LearningMentorshipOffer(
      id: snap.id,
      mentor: LearningMentorshipParticipant(
        accountId: snap.id,
        learningProfileId: snap.id,
        displayName: 'Mentor',
      ),
      specialtyTopics: snap.skillIds,
      isAvailable: snap.status?.toLowerCase() != 'closed',
    );
  }

  LearningMentorship _toMentorship(
    LearningActivitySnapshot snap, {
    String? goal,
    String? message,
  }) {
    final profileId = _client?.currentProfileId.isNotEmpty == true
        ? _client!.currentProfileId
        : 'learner-${snap.id}';
    final mentorId = 'mentor-${snap.id}';
    final learner = LearningMentorshipParticipant(
      accountId: profileId,
      learningProfileId: profileId,
      displayName: 'Learner',
    );
    final mentor = LearningMentorshipParticipant(
      accountId: mentorId,
      learningProfileId: mentorId,
      displayName: 'Mentor',
    );
    return LearningMentorship(
      id: snap.id,
      learner: learner,
      offer: LearningMentorshipOffer(
        id: snap.id,
        mentor: mentor,
        specialtyTopics: snap.skillIds,
      ),
      learningGoal: (goal != null && goal.trim().isNotEmpty)
          ? goal.trim()
          : (snap.commitments.isNotEmpty
              ? snap.commitments.first.text
              : 'Mentorship goal'),
      message: (message != null && message.trim().isNotEmpty)
          ? message.trim()
          : 'Mentorship request',
      status: LearningMentorshipStatus.parse(snap.status),
    );
  }

  @override
  Future<LearningGrowthResult<LearningGrowthSummary>> getGrowthSummary() async {
    final evidence = await getEvidenceList();
    if (evidence.isFailure) {
      return LearningGrowthResult.failure(
        errorMessage: evidence.errorMessage,
        failureType: evidence.failureType,
      );
    }
    return LearningGrowthResult.success(
      LearningGrowthSummary.fromData(
        evidence: evidence.data ?? const <LearningGrowthEvidence>[],
        skills: const <LearningTrackedSkill>[],
      ),
    );
  }

  @override
  Future<LearningGrowthResult<List<LearningGrowthEvidence>>> getEvidenceList({
    LearningEvidenceKind? kindFilter,
    String? skillId,
  }) async {
    final client = _client;
    if (client == null) {
      return const LearningGrowthResult.failure(
        errorMessage: LearningGrowthEvidence.disconnectedNotice,
        failureType: LearningGrowthFailureType.serviceUnavailable,
      );
    }
    try {
      final items = await client.list(LearningActivityKind.growthSelfReport);
      var evidence = items.map((s) => _toEvidence(s)).toList();
      if (kindFilter != null) {
        evidence = evidence.where((e) => e.kind == kindFilter).toList();
      }
      if (skillId != null && skillId.trim().isNotEmpty) {
        evidence =
            evidence.where((e) => e.skillIds.contains(skillId.trim())).toList();
      }
      return LearningGrowthResult.success(
          List<LearningGrowthEvidence>.unmodifiable(evidence));
    } catch (error) {
      return _mapFailure<List<LearningGrowthEvidence>>(error);
    }
  }

  @override
  Future<LearningGrowthResult<LearningGrowthEvidence>> getEvidenceById(
    String evidenceId,
  ) async {
    final cleanId = evidenceId.trim();
    if (cleanId.isEmpty) {
      return const LearningGrowthResult.failure(
        errorMessage: 'Evidence ID cannot be empty.',
        failureType: LearningGrowthFailureType.validationError,
      );
    }
    final client = _client;
    if (client == null) {
      return const LearningGrowthResult.failure(
        errorMessage: LearningGrowthEvidence.disconnectedNotice,
        failureType: LearningGrowthFailureType.serviceUnavailable,
      );
    }
    try {
      final snap =
          await client.read(LearningActivityKind.growthSelfReport, cleanId);
      return LearningGrowthResult.success(_toEvidence(snap));
    } catch (error) {
      return _mapFailure<LearningGrowthEvidence>(error);
    }
  }

  @override
  Future<LearningGrowthResult<List<LearningTrackedSkill>>>
      getTrackedSkills() async {
    return const LearningGrowthResult.failure(
      errorMessage: LearningGrowthEvidence.disconnectedNotice,
      failureType: LearningGrowthFailureType.serviceUnavailable,
    );
  }

  @override
  Future<LearningGrowthResult<LearningGrowthEvidence>>
      recordSelfReportedEvidence({
    required String title,
    required String description,
    Iterable<String>? skillIds,
    Iterable<String>? skillNames,
    String? sourceReference,
  }) async {
    final cleanTitle = title.trim();
    final cleanDesc = description.trim();
    if (cleanTitle.isEmpty || cleanDesc.isEmpty) {
      return const LearningGrowthResult.failure(
        errorMessage: 'Title and description are required.',
        failureType: LearningGrowthFailureType.validationError,
      );
    }
    final client = _client;
    if (client == null) {
      return const LearningGrowthResult.failure(
        errorMessage: LearningGrowthEvidence.disconnectedNotice,
        failureType: LearningGrowthFailureType.serviceUnavailable,
      );
    }
    try {
      final validSkillIds = (skillIds ?? const <String>[])
          .where(LearningActivityHttpClient.isUuid)
          .toList();
      final snap = await client.create(LearningActivityKind.growthSelfReport, {
        'commitments': [cleanTitle, cleanDesc],
        if (validSkillIds.isNotEmpty) 'skillIds': validSkillIds,
      });
      return LearningGrowthResult.success(
        _toEvidence(snap, title: cleanTitle, description: cleanDesc),
      );
    } catch (error) {
      return _mapFailure<LearningGrowthEvidence>(error);
    }
  }

  @override
  Future<LearningGrowthResult<List<LearningTopicGap>>> getTopicGaps() async =>
      const LearningGrowthResult.failure(
        errorMessage: LearningGrowthEvidence.disconnectedNotice,
        failureType: LearningGrowthFailureType.serviceUnavailable,
      );

  @override
  Future<LearningGrowthResult<LearningTopicGap>> getTopicGapById(
          String gapId) async =>
      const LearningGrowthResult.failure(
        errorMessage: LearningGrowthEvidence.disconnectedNotice,
        failureType: LearningGrowthFailureType.serviceUnavailable,
      );

  @override
  Future<LearningGrowthResult<List<LearningMentorshipOffer>>>
      getMentorshipOffers() async {
    final client = _client;
    if (client == null) {
      return const LearningGrowthResult.failure(
        errorMessage: LearningGrowthEvidence.disconnectedNotice,
        failureType: LearningGrowthFailureType.serviceUnavailable,
      );
    }
    try {
      final items = await client.list(LearningActivityKind.mentorshipOffer);
      return LearningGrowthResult.success(
        List<LearningMentorshipOffer>.unmodifiable(items.map(_toOffer)),
      );
    } catch (error) {
      return _mapFailure<List<LearningMentorshipOffer>>(error);
    }
  }

  @override
  Future<LearningGrowthResult<List<LearningMentorship>>>
      getMentorships() async {
    final client = _client;
    if (client == null) {
      return const LearningGrowthResult.failure(
        errorMessage: LearningGrowthEvidence.disconnectedNotice,
        failureType: LearningGrowthFailureType.serviceUnavailable,
      );
    }
    try {
      final items = await client.list(LearningActivityKind.mentorshipRequest);
      return LearningGrowthResult.success(
        List<LearningMentorship>.unmodifiable(
          items.map((s) => _toMentorship(s)),
        ),
      );
    } catch (error) {
      return _mapFailure<List<LearningMentorship>>(error);
    }
  }

  @override
  Future<LearningGrowthResult<LearningMentorship>> requestMentorship({
    required String offerId,
    required String learningGoal,
    required String message,
  }) async {
    final cleanOfferId = offerId.trim();
    final cleanGoal = learningGoal.trim();
    final cleanMessage = message.trim();
    if (cleanOfferId.isEmpty ||
        !LearningActivityHttpClient.isUuid(cleanOfferId) ||
        cleanGoal.isEmpty ||
        cleanMessage.isEmpty) {
      return const LearningGrowthResult.failure(
        errorMessage: 'Valid offer ID, learning goal, and message are required.',
        failureType: LearningGrowthFailureType.validationError,
      );
    }
    final client = _client;
    if (client == null) {
      return const LearningGrowthResult.failure(
        errorMessage: LearningGrowthEvidence.disconnectedNotice,
        failureType: LearningGrowthFailureType.serviceUnavailable,
      );
    }
    try {
      final snap = await client.create(LearningActivityKind.mentorshipRequest, {
        'relatedOfferId': cleanOfferId,
        'commitments': [cleanGoal, cleanMessage],
      });
      return LearningGrowthResult.success(
        _toMentorship(snap, goal: cleanGoal, message: cleanMessage),
      );
    } catch (error) {
      return _mapFailure<LearningMentorship>(error);
    }
  }

  Future<LearningGrowthResult<LearningMentorship>> _transitionMentorship(
    String mentorshipId,
    LearningActivityAction action,
  ) async {
    final cleanId = mentorshipId.trim();
    if (cleanId.isEmpty) {
      return const LearningGrowthResult.failure(
        errorMessage: 'Mentorship ID is required.',
        failureType: LearningGrowthFailureType.validationError,
      );
    }
    final client = _client;
    if (client == null) {
      return const LearningGrowthResult.failure(
        errorMessage: LearningGrowthEvidence.disconnectedNotice,
        failureType: LearningGrowthFailureType.serviceUnavailable,
      );
    }
    try {
      final snap = await client.command(
        LearningActivityKind.mentorshipRequest,
        cleanId,
        action,
      );
      return LearningGrowthResult.success(_toMentorship(snap));
    } catch (error) {
      return _mapFailure<LearningMentorship>(error);
    }
  }

  @override
  Future<LearningGrowthResult<LearningMentorship>> acceptMentorship(
          String mentorshipId) =>
      _transitionMentorship(mentorshipId, LearningActivityAction.accept);

  @override
  Future<LearningGrowthResult<LearningMentorship>> declineMentorship(
          String mentorshipId) =>
      _transitionMentorship(mentorshipId, LearningActivityAction.decline);

  @override
  Future<LearningGrowthResult<LearningMentorship>> cancelMentorship(
          String mentorshipId) =>
      _transitionMentorship(mentorshipId, LearningActivityAction.cancel);
}
