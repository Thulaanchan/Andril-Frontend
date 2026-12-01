import '../../domain/entities/learning_growth_evidence.dart';
import '../../domain/entities/learning_mentorship.dart';
import '../../domain/entities/learning_topic_gap.dart';
import '../../domain/repositories/i_learning_growth_repository.dart';

/// Concrete implementation of [ILearningGrowthRepository] (LRN-04).
///
/// Follows fail-closed governance:
/// - Defaults to [isBackendActivated] = false (pending OpenAPI v1 contract).
/// - Operates in local presentation mode with explicit user-facing notice banner.
/// - Never invents verified claims without authorized external verification provenance.
class LearningGrowthRepository implements ILearningGrowthRepository {
  /// Whether the remote backend contract is active. Defaults to false.
  final bool isBackendActivated;

  const LearningGrowthRepository({
    this.isBackendActivated = false,
  });

  @override
  Future<LearningGrowthResult<LearningGrowthSummary>> getGrowthSummary() async {
    if (!isBackendActivated) {
      return const LearningGrowthResult.failure(
        errorMessage: LearningGrowthEvidence.disconnectedNotice,
        failureType: LearningGrowthFailureType.serviceUnavailable,
      );
    }
    return const LearningGrowthResult.failure(
        errorMessage: LearningGrowthEvidence.disconnectedNotice,
        failureType: LearningGrowthFailureType.serviceUnavailable);
  }

  @override
  Future<LearningGrowthResult<List<LearningGrowthEvidence>>> getEvidenceList({
    LearningEvidenceKind? kindFilter,
    String? skillId,
  }) async {
    if (!isBackendActivated) {
      return const LearningGrowthResult.failure(
        errorMessage: LearningGrowthEvidence.disconnectedNotice,
        failureType: LearningGrowthFailureType.serviceUnavailable,
      );
    }
    return const LearningGrowthResult.failure(
        errorMessage: LearningGrowthEvidence.disconnectedNotice,
        failureType: LearningGrowthFailureType.serviceUnavailable);
  }

  @override
  Future<LearningGrowthResult<LearningGrowthEvidence>> getEvidenceById(
    String evidenceId,
  ) async {
    if (!isBackendActivated) {
      return const LearningGrowthResult.failure(
        errorMessage: LearningGrowthEvidence.disconnectedNotice,
        failureType: LearningGrowthFailureType.serviceUnavailable,
      );
    }
    final cleanId = evidenceId.trim();
    if (cleanId.isEmpty) {
      return const LearningGrowthResult.failure(
        errorMessage: 'Evidence ID cannot be empty.',
        failureType: LearningGrowthFailureType.validationError,
      );
    }
    return const LearningGrowthResult.failure(
      errorMessage: LearningGrowthEvidence.disconnectedNotice,
      failureType: LearningGrowthFailureType.serviceUnavailable,
    );
  }

  @override
  Future<LearningGrowthResult<List<LearningTrackedSkill>>>
      getTrackedSkills() async {
    if (!isBackendActivated) {
      return const LearningGrowthResult.failure(
        errorMessage: LearningGrowthEvidence.disconnectedNotice,
        failureType: LearningGrowthFailureType.serviceUnavailable,
      );
    }
    return const LearningGrowthResult.failure(
        errorMessage: LearningGrowthEvidence.disconnectedNotice,
        failureType: LearningGrowthFailureType.serviceUnavailable);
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
    if (!isBackendActivated) {
      return const LearningGrowthResult.failure(
        errorMessage: LearningGrowthEvidence.disconnectedNotice,
        failureType: LearningGrowthFailureType.serviceUnavailable,
      );
    }
    final cleanTitle = title.trim();
    final cleanDesc = description.trim();
    if (cleanTitle.isEmpty || cleanDesc.isEmpty) {
      return const LearningGrowthResult.failure(
        errorMessage: 'Title and description are required.',
        failureType: LearningGrowthFailureType.validationError,
      );
    }

    return const LearningGrowthResult.failure(
        errorMessage: LearningGrowthEvidence.disconnectedNotice,
        failureType: LearningGrowthFailureType.serviceUnavailable);
  }

  @override
  Future<LearningGrowthResult<List<LearningTopicGap>>> getTopicGaps() async {
    if (!isBackendActivated) {
      return const LearningGrowthResult.failure(
        errorMessage: LearningTopicGap.disconnectedNotice,
        failureType: LearningGrowthFailureType.serviceUnavailable,
      );
    }
    return const LearningGrowthResult.failure(
        errorMessage: LearningGrowthEvidence.disconnectedNotice,
        failureType: LearningGrowthFailureType.serviceUnavailable);
  }

  @override
  Future<LearningGrowthResult<LearningTopicGap>> getTopicGapById(
    String gapId,
  ) async {
    if (!isBackendActivated) {
      return const LearningGrowthResult.failure(
        errorMessage: LearningTopicGap.disconnectedNotice,
        failureType: LearningGrowthFailureType.serviceUnavailable,
      );
    }
    final cleanId = gapId.trim();
    if (cleanId.isEmpty) {
      return const LearningGrowthResult.failure(
        errorMessage: 'Topic Gap ID cannot be empty.',
        failureType: LearningGrowthFailureType.validationError,
      );
    }
    return const LearningGrowthResult.failure(
      errorMessage: LearningGrowthEvidence.disconnectedNotice,
      failureType: LearningGrowthFailureType.serviceUnavailable,
    );
  }

  @override
  Future<LearningGrowthResult<List<LearningMentorshipOffer>>>
      getMentorshipOffers() async {
    if (!isBackendActivated) {
      return const LearningGrowthResult.failure(
        errorMessage: LearningGrowthEvidence.disconnectedNotice,
        failureType: LearningGrowthFailureType.serviceUnavailable,
      );
    }
    return const LearningGrowthResult.failure(
        errorMessage: LearningGrowthEvidence.disconnectedNotice,
        failureType: LearningGrowthFailureType.serviceUnavailable);
  }

  @override
  Future<LearningGrowthResult<List<LearningMentorship>>>
      getMentorships() async {
    if (!isBackendActivated) {
      return const LearningGrowthResult.failure(
        errorMessage: LearningGrowthEvidence.disconnectedNotice,
        failureType: LearningGrowthFailureType.serviceUnavailable,
      );
    }
    return const LearningGrowthResult.failure(
        errorMessage: LearningGrowthEvidence.disconnectedNotice,
        failureType: LearningGrowthFailureType.serviceUnavailable);
  }

  @override
  Future<LearningGrowthResult<LearningMentorship>> requestMentorship({
    required String offerId,
    required String learningGoal,
    required String message,
  }) async {
    if (!isBackendActivated) {
      return const LearningGrowthResult.failure(
        errorMessage: LearningGrowthEvidence.disconnectedNotice,
        failureType: LearningGrowthFailureType.serviceUnavailable,
      );
    }
    final cleanGoal = learningGoal.trim();
    final cleanMsg = message.trim();
    if (cleanGoal.isEmpty || cleanMsg.isEmpty) {
      return const LearningGrowthResult.failure(
        errorMessage: 'Learning goal and message are required.',
        failureType: LearningGrowthFailureType.validationError,
      );
    }
    return const LearningGrowthResult.failure(
        errorMessage: LearningGrowthEvidence.disconnectedNotice,
        failureType: LearningGrowthFailureType.serviceUnavailable);
  }

  @override
  Future<LearningGrowthResult<LearningMentorship>> acceptMentorship(
    String mentorshipId,
  ) async {
    if (!isBackendActivated) {
      return const LearningGrowthResult.failure(
        errorMessage: LearningGrowthEvidence.disconnectedNotice,
        failureType: LearningGrowthFailureType.serviceUnavailable,
      );
    }
    return const LearningGrowthResult.failure(
      errorMessage: LearningGrowthEvidence.disconnectedNotice,
      failureType: LearningGrowthFailureType.serviceUnavailable,
    );
  }

  @override
  Future<LearningGrowthResult<LearningMentorship>> declineMentorship(
    String mentorshipId,
  ) async {
    if (!isBackendActivated) {
      return const LearningGrowthResult.failure(
        errorMessage: LearningGrowthEvidence.disconnectedNotice,
        failureType: LearningGrowthFailureType.serviceUnavailable,
      );
    }
    return const LearningGrowthResult.failure(
      errorMessage: LearningGrowthEvidence.disconnectedNotice,
      failureType: LearningGrowthFailureType.serviceUnavailable,
    );
  }

  @override
  Future<LearningGrowthResult<LearningMentorship>> cancelMentorship(
    String mentorshipId,
  ) async {
    if (!isBackendActivated) {
      return const LearningGrowthResult.failure(
        errorMessage: LearningGrowthEvidence.disconnectedNotice,
        failureType: LearningGrowthFailureType.serviceUnavailable,
      );
    }
    return const LearningGrowthResult.failure(
      errorMessage: LearningGrowthEvidence.disconnectedNotice,
      failureType: LearningGrowthFailureType.serviceUnavailable,
    );
  }
}
