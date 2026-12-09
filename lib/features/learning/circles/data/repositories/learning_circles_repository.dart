import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/features/learning/shared/learning_activity_client.dart';
import 'package:andril_mobile/shared_core/account/data/learning_profile_binding.dart';
import '../../domain/entities/learning_circle.dart';
import '../../domain/repositories/i_learning_circles_repository.dart';

/// Production implementation of [ILearningCirclesRepository].
///
/// Connects to `/api/learning/activities/Circle` via [AndrilApiClient] when
/// [isBackendActivated] is true and an authenticated Learning session is supplied;
/// otherwise fails closed with [LearningCirclesFailureType.serviceUnavailable].
class LearningCirclesRepository implements ILearningCirclesRepository {
  final bool isBackendActivated;
  final AndrilApiClient? _api;
  final SessionController? _sessionController;
  final LearningProfileBinding? _profileBinding;

  static const String disconnectedNotice =
      'Remote Groups backend contract pending in OpenAPI v1. Circles operate in local presentation mode.';

  const LearningCirclesRepository({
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

  LearningCirclesResult<T> _mapFailure<T>(Object error) {
    if (error is HandoffFailure) {
      return switch (error.issue) {
        HandoffIssue.reauthenticationRequired ||
        HandoffIssue.verificationRequired ||
        HandoffIssue.sessionChanged =>
          const LearningCirclesResult.failure(
            errorMessage: 'Authentication is required for Learning Circles.',
            failureType: LearningCirclesFailureType.unauthorized,
          ),
        HandoffIssue.forbidden => const LearningCirclesResult.failure(
            errorMessage: 'Learning Circles access is denied.',
            failureType: LearningCirclesFailureType.accessDenied,
          ),
        HandoffIssue.badRequest => const LearningCirclesResult.failure(
            errorMessage: 'Invalid Learning Circle request.',
            failureType: LearningCirclesFailureType.badRequest,
          ),
        HandoffIssue.conflict => const LearningCirclesResult.failure(
            errorMessage: 'Learning Circle conflict occurred.',
            failureType: LearningCirclesFailureType.conflict,
          ),
        HandoffIssue.invalidResponse when error.statusCode == 404 =>
          const LearningCirclesResult.failure(
            errorMessage: 'Learning Circle was not found.',
            failureType: LearningCirclesFailureType.notFound,
          ),
        _ => const LearningCirclesResult.failure(
            errorMessage: 'Learning Circles service is currently unavailable.',
            failureType: LearningCirclesFailureType.serviceUnavailable,
          ),
      };
    }
    return const LearningCirclesResult.failure(
      errorMessage: 'Learning Circles request failed.',
      failureType: LearningCirclesFailureType.unknown,
    );
  }

  LearningCircle _toCircle(
    LearningActivitySnapshot snap, {
    String? fallbackName,
    String? fallbackDescription,
    String? fallbackCategory,
    CircleMembershipRole defaultRole = CircleMembershipRole.member,
  }) {
    final goals = snap.goals
        .map((g) => CircleSharedGoal(
              id: g.id,
              circleId: snap.id,
              text: g.text,
              progressPercent: g.progressPercent,
            ))
        .toList();
    final role = snap.status?.toLowerCase() == 'facilitator'
        ? CircleMembershipRole.facilitator
        : defaultRole;
    final facilitatorId = _client?.currentProfileId.isNotEmpty == true
        ? _client!.currentProfileId
        : snap.id;
    return LearningCircle.create(
      id: snap.id,
      name: (fallbackName != null && fallbackName.trim().isNotEmpty)
          ? fallbackName.trim()
          : (snap.commitments.isNotEmpty
              ? snap.commitments.first.text
              : 'Learning Circle'),
      description:
          (fallbackDescription != null && fallbackDescription.trim().isNotEmpty)
              ? fallbackDescription.trim()
              : (snap.status ?? 'Learning Circle'),
      category:
          (fallbackCategory != null && fallbackCategory.trim().isNotEmpty)
              ? fallbackCategory.trim()
              : 'Learning',
      facilitatorProfileId: facilitatorId,
      facilitatorDisplayName: 'Learner',
      membershipRole: role,
      goals: goals,
    );
  }

  @override
  Future<LearningCirclesResult<List<LearningCircle>>> getCircles({
    String? category,
    String? query,
  }) async {
    final client = _client;
    if (client == null) {
      return const LearningCirclesResult.failure(
        errorMessage: disconnectedNotice,
        failureType: LearningCirclesFailureType.serviceUnavailable,
      );
    }
    try {
      final items = await client.list(LearningActivityKind.circle);
      var circles = items.map((s) => _toCircle(s)).toList();
      final q = query?.trim().toLowerCase() ?? '';
      if (q.isNotEmpty) {
        circles = circles
            .where((c) =>
                c.name.toLowerCase().contains(q) ||
                c.description.toLowerCase().contains(q))
            .toList();
      }
      return LearningCirclesResult.success(List<LearningCircle>.unmodifiable(circles));
    } catch (error) {
      return _mapFailure<List<LearningCircle>>(error);
    }
  }

  @override
  Future<LearningCirclesResult<List<LearningCircle>>> getMyCircles() =>
      getCircles();

  @override
  Future<LearningCirclesResult<LearningCircle>> createCircle({
    required String name,
    required String description,
    required String category,
    String? initialGoalText,
  }) async {
    final cleanName = name.trim();
    final cleanDesc = description.trim();
    if (cleanName.isEmpty || cleanDesc.isEmpty) {
      return const LearningCirclesResult.failure(
        errorMessage: 'Circle name and description are required.',
        failureType: LearningCirclesFailureType.badRequest,
      );
    }
    final client = _client;
    if (client == null) {
      return const LearningCirclesResult.failure(
        errorMessage: disconnectedNotice,
        failureType: LearningCirclesFailureType.serviceUnavailable,
      );
    }
    try {
      final commitments = <String>[
        cleanName,
        if (initialGoalText != null && initialGoalText.trim().isNotEmpty)
          initialGoalText.trim(),
      ];
      final snap = await client.create(LearningActivityKind.circle, {
        'commitments': commitments,
      });
      return LearningCirclesResult.success(_toCircle(
        snap,
        fallbackName: cleanName,
        fallbackDescription: cleanDesc,
        fallbackCategory: category,
        defaultRole: CircleMembershipRole.facilitator,
      ));
    } catch (error) {
      return _mapFailure<LearningCircle>(error);
    }
  }

  @override
  Future<LearningCirclesResult<LearningCircle>> joinCircle(String circleId) async {
    final cleanId = circleId.trim();
    if (cleanId.isEmpty) {
      return const LearningCirclesResult.failure(
        errorMessage: 'Circle ID is required.',
        failureType: LearningCirclesFailureType.badRequest,
      );
    }
    final client = _client;
    if (client == null) {
      return const LearningCirclesResult.failure(
        errorMessage: disconnectedNotice,
        failureType: LearningCirclesFailureType.serviceUnavailable,
      );
    }
    try {
      final snap = await client.command(
        LearningActivityKind.circle,
        cleanId,
        LearningActivityAction.accept,
      );
      return LearningCirclesResult.success(_toCircle(snap));
    } catch (error) {
      return _mapFailure<LearningCircle>(error);
    }
  }

  @override
  Future<LearningCirclesResult<void>> leaveCircle(String circleId) async {
    final cleanId = circleId.trim();
    if (cleanId.isEmpty) {
      return const LearningCirclesResult.failure(
        errorMessage: 'Circle ID is required.',
        failureType: LearningCirclesFailureType.badRequest,
      );
    }
    final client = _client;
    if (client == null) {
      return const LearningCirclesResult.failure(
        errorMessage: disconnectedNotice,
        failureType: LearningCirclesFailureType.serviceUnavailable,
      );
    }
    try {
      await client.command(
        LearningActivityKind.circle,
        cleanId,
        LearningActivityAction.withdraw,
      );
      return const LearningCirclesResult.success(null);
    } catch (error) {
      return _mapFailure<void>(error);
    }
  }

  @override
  Future<LearningCirclesResult<CircleSharedGoal>> addSharedGoal({
    required String circleId,
    required String goalText,
  }) async {
    final cleanCircleId = circleId.trim();
    final cleanText = goalText.trim();
    if (cleanCircleId.isEmpty || cleanText.isEmpty) {
      return const LearningCirclesResult.failure(
        errorMessage: 'Circle ID and goal text are required.',
        failureType: LearningCirclesFailureType.badRequest,
      );
    }
    final client = _client;
    if (client == null) {
      return const LearningCirclesResult.failure(
        errorMessage: disconnectedNotice,
        failureType: LearningCirclesFailureType.serviceUnavailable,
      );
    }
    try {
      final snap = await client.command(
        LearningActivityKind.circle,
        cleanCircleId,
        LearningActivityAction.createGoal,
        text: cleanText,
      );
      if (snap.goals.isEmpty) {
        return const LearningCirclesResult.failure(
          errorMessage: 'Shared goal creation could not be verified.',
          failureType: LearningCirclesFailureType.serviceUnavailable,
        );
      }
      final g = snap.goals.last;
      return LearningCirclesResult.success(CircleSharedGoal(
        id: g.id,
        circleId: snap.id,
        text: g.text,
        progressPercent: g.progressPercent,
      ));
    } catch (error) {
      return _mapFailure<CircleSharedGoal>(error);
    }
  }

  @override
  Future<LearningCirclesResult<CircleSharedGoal>> updateGoalProgress({
    required String circleId,
    required String goalId,
    required int progressPercent,
  }) async {
    if (progressPercent < 0 || progressPercent > 100) {
      return const LearningCirclesResult.failure(
        errorMessage: 'Progress percent must be between 0 and 100.',
        failureType: LearningCirclesFailureType.badRequest,
      );
    }
    final cleanCircleId = circleId.trim();
    final cleanGoalId = goalId.trim();
    if (cleanCircleId.isEmpty || cleanGoalId.isEmpty) {
      return const LearningCirclesResult.failure(
        errorMessage: 'Valid circle ID and goal ID are required.',
        failureType: LearningCirclesFailureType.badRequest,
      );
    }
    final client = _client;
    if (client == null) {
      return const LearningCirclesResult.failure(
        errorMessage: disconnectedNotice,
        failureType: LearningCirclesFailureType.serviceUnavailable,
      );
    }
    try {
      final snap = await client.command(
        LearningActivityKind.circle,
        cleanCircleId,
        LearningActivityAction.updateGoalProgress,
        goalId: cleanGoalId,
        progressPercent: progressPercent,
      );
      final updated = snap.goals.where((g) => g.id == cleanGoalId).firstOrNull ??
          (snap.goals.isNotEmpty ? snap.goals.last : null);
      if (updated == null) {
        return const LearningCirclesResult.failure(
          errorMessage: 'Shared goal update could not be verified.',
          failureType: LearningCirclesFailureType.notFound,
        );
      }
      return LearningCirclesResult.success(CircleSharedGoal(
        id: updated.id,
        circleId: snap.id,
        text: updated.text,
        progressPercent: updated.progressPercent,
      ));
    } catch (error) {
      return _mapFailure<CircleSharedGoal>(error);
    }
  }
}
