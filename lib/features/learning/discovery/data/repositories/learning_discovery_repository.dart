import '../../../../../core/network/api_client/andril_api_client.dart';
import '../../../../../core/security/session/session_controller.dart';
import '../../domain/entities/learning_partner_candidate.dart';
import '../../domain/entities/learning_partner_filters.dart';
import '../../domain/repositories/i_learning_discovery_repository.dart';

/// Reads only the approved ordinary Learning people disclosure contract.
/// The backend returns profile ID and display name, so undisclosed skills,
/// proficiency and languages remain empty instead of being invented locally.
class LearningDiscoveryRepository implements ILearningDiscoveryRepository {
  const LearningDiscoveryRepository({
    this.isBackendActivated = false,
    this.api,
    this.sessionController,
  });

  final bool isBackendActivated;
  final AndrilApiClient? api;
  final SessionController? sessionController;

  static const String disconnectedNotice =
      'Remote discovery backend contract pending in OpenAPI v1. Operating in local presentation mode.';

  static final RegExp _uuid = RegExp(
      r'^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$');

  @override
  Future<LearningDiscoveryResult<List<LearningPartnerCandidate>>> getCandidates({
    LearningPartnerFilters? filters,
    int offset = 0,
    int limit = 20,
  }) async {
    if (offset < 0 || limit <= 0 || limit > 100) {
      return const LearningDiscoveryResult.failure(
        errorMessage: 'Invalid pagination arguments.',
        failureType: LearningDiscoveryFailureType.badRequest,
      );
    }
    final session = sessionController;
    final client = api;
    if (!isBackendActivated) {
      return const LearningDiscoveryResult.failure(
        errorMessage: disconnectedNotice,
        failureType: LearningDiscoveryFailureType.serviceUnavailable,
      );
    }
    if (client == null || session == null) {
      return const LearningDiscoveryResult.failure(
        errorMessage: 'Learning discovery service is currently unavailable.',
        failureType: LearningDiscoveryFailureType.serviceUnavailable,
      );
    }
    final owner = session.backendSession;
    if (owner == null || !session.isModuleHomeAuthorized('learning')) {
      return const LearningDiscoveryResult.failure(
        errorMessage: 'Learning admission is required.',
        failureType: LearningDiscoveryFailureType.unauthorized,
      );
    }
    final query = filters?.searchQuery.trim() ?? '';
    // This endpoint has no offset or categorical filter contract. Never return
    // an incomplete page or silently weaken a requested filter.
    if (offset != 0 || query.isEmpty || query.length > 500 ||
        (filters?.activeFilterCount ?? 0) != 0) {
      return const LearningDiscoveryResult.failure(
        errorMessage: 'Requested Learning search is not supported by the active contract.',
        failureType: LearningDiscoveryFailureType.serviceUnavailable,
      );
    }
    try {
      final json = await client.requestLearningPeople(query, limit, owner);
      if (session.backendSession != owner ||
          !session.isModuleHomeAuthorized('learning')) {
        return const LearningDiscoveryResult.failure(
          errorMessage: 'Learning admission changed.',
          failureType: LearningDiscoveryFailureType.unauthorized,
        );
      }
      final people = json['people'];
      if (json['outcome'] != 'Available' || people is! List ||
          people.length > limit) {
        throw const HandoffFailure(HandoffIssue.invalidResponse);
      }
      final candidates = <LearningPartnerCandidate>[];
      final ids = <String>{};
      for (final person in people) {
        if (person is! Map<String, Object?>) {
          throw const HandoffFailure(HandoffIssue.invalidResponse);
        }
        final id = person['profileId'];
        final name = person['displayName'];
        if (id is! String || !_uuid.hasMatch(id) ||
            name is! String || name.trim().isEmpty || !ids.add(id)) {
          throw const HandoffFailure(HandoffIssue.invalidResponse);
        }
        candidates.add(LearningPartnerCandidate(
          id: id,
          displayName: name,
          skillsToShare: const [],
          skillsToLearn: const [],
          learningGoals: const [],
          proficiencyLevel: '',
          languages: const [],
          isActive: true,
        ));
      }
      return LearningDiscoveryResult.success(List.unmodifiable(candidates));
    } on HandoffFailure catch (error) {
      final failureType = switch (error.issue) {
        HandoffIssue.reauthenticationRequired ||
        HandoffIssue.verificationRequired ||
        HandoffIssue.forbidden ||
        HandoffIssue.sessionChanged => LearningDiscoveryFailureType.unauthorized,
        HandoffIssue.badRequest => LearningDiscoveryFailureType.badRequest,
        HandoffIssue.invalidResponse => LearningDiscoveryFailureType.unknown,
        _ => LearningDiscoveryFailureType.serviceUnavailable,
      };
      return LearningDiscoveryResult.failure(
        errorMessage: 'Learning discovery could not be verified.',
        failureType: failureType,
      );
    }
  }
}
