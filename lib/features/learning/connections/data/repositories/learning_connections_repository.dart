import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/features/learning/shared/learning_activity_client.dart';
import 'package:andril_mobile/shared_core/account/data/learning_profile_binding.dart';
import '../../domain/entities/learning_connection.dart';
import '../../domain/entities/learning_connection_request.dart';
import '../../domain/repositories/i_learning_connections_repository.dart';

/// Production implementation of [ILearningConnectionsRepository].
///
/// Connects to `/api/learning/activities/Connection` via [AndrilApiClient] when
/// [isBackendActivated] is true and an authenticated Learning session is supplied.
class LearningConnectionsRepository implements ILearningConnectionsRepository {
  final bool isBackendActivated;
  final AndrilApiClient? _api;
  final SessionController? _sessionController;
  final LearningProfileBinding? _profileBinding;

  static const String disconnectedNotice =
      'Remote connections backend contract pending in OpenAPI v1. Operating in local presentation mode.';

  const LearningConnectionsRepository({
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

  LearningConnectionsResult<T> _mapFailure<T>(Object error) {
    if (error is HandoffFailure) {
      return switch (error.issue) {
        HandoffIssue.reauthenticationRequired ||
        HandoffIssue.verificationRequired ||
        HandoffIssue.sessionChanged =>
          const LearningConnectionsResult.failure(
            errorMessage: 'Authentication is required for Learning Connections.',
            failureType: LearningConnectionsFailureType.unauthorized,
          ),
        HandoffIssue.forbidden => const LearningConnectionsResult.failure(
            errorMessage: 'Learning Connections access is denied.',
            failureType: LearningConnectionsFailureType.accessDenied,
          ),
        HandoffIssue.badRequest => const LearningConnectionsResult.failure(
            errorMessage: 'Invalid Learning Connection request.',
            failureType: LearningConnectionsFailureType.badRequest,
          ),
        HandoffIssue.conflict => const LearningConnectionsResult.failure(
            errorMessage: 'A connection or request already exists.',
            failureType: LearningConnectionsFailureType.conflict,
          ),
        HandoffIssue.invalidResponse when error.statusCode == 404 =>
          const LearningConnectionsResult.failure(
            errorMessage: 'Learning Connection was not found.',
            failureType: LearningConnectionsFailureType.notFound,
          ),
        _ => const LearningConnectionsResult.failure(
            errorMessage: 'Learning Connections service is currently unavailable.',
            failureType: LearningConnectionsFailureType.serviceUnavailable,
          ),
      };
    }
    return const LearningConnectionsResult.failure(
      errorMessage: 'Learning Connections request failed.',
      failureType: LearningConnectionsFailureType.unknown,
    );
  }

  LearningConnection _toConnection(LearningActivitySnapshot snap) {
    return LearningConnection(
      id: snap.id,
      peerProfileId: snap.id,
      peerDisplayName: 'Learning Partner',
      sharedSkills: snap.skillIds,
      status: LearningConnectionStatus.parse(snap.status),
    );
  }

  LearningConnectionRequest _toRequest(
    LearningActivitySnapshot snap, {
    String? receiverProfileId,
    String? receiverDisplayName,
    String? note,
    bool isIncoming = true,
  }) {
    final selfId = _client?.currentProfileId.isNotEmpty == true
        ? _client!.currentProfileId
        : snap.id;
    return LearningConnectionRequest(
      id: snap.id,
      senderProfileId: selfId,
      senderDisplayName: 'Learner',
      receiverProfileId: receiverProfileId ?? snap.id,
      receiverDisplayName: receiverDisplayName ?? 'Learning Partner',
      note: note,
      status: LearningRequestStatus.parse(snap.status),
      isIncoming: isIncoming,
    );
  }

  @override
  Future<LearningConnectionsResult<List<LearningConnection>>>
      getConnections() async {
    final client = _client;
    if (client == null) {
      return const LearningConnectionsResult.failure(
        errorMessage: disconnectedNotice,
        failureType: LearningConnectionsFailureType.serviceUnavailable,
      );
    }
    try {
      final items = await client.list(LearningActivityKind.connection);
      final active = items
          .where((s) =>
              s.status == null ||
              s.status!.toLowerCase() == 'accepted' ||
              s.status!.toLowerCase() == 'active' ||
              s.status!.toLowerCase() == 'connected')
          .map(_toConnection)
          .toList();
      return LearningConnectionsResult.success(
          List<LearningConnection>.unmodifiable(active));
    } catch (error) {
      return _mapFailure<List<LearningConnection>>(error);
    }
  }

  @override
  Future<LearningConnectionsResult<List<LearningConnectionRequest>>>
      getIncomingRequests() async {
    final client = _client;
    if (client == null) {
      return const LearningConnectionsResult.failure(
        errorMessage: disconnectedNotice,
        failureType: LearningConnectionsFailureType.serviceUnavailable,
      );
    }
    try {
      final items = await client.list(LearningActivityKind.connection);
      final pending = items
          .where((s) => s.status?.toLowerCase() == 'pending')
          .map((s) => _toRequest(s, isIncoming: true))
          .toList();
      return LearningConnectionsResult.success(
          List<LearningConnectionRequest>.unmodifiable(pending));
    } catch (error) {
      return _mapFailure<List<LearningConnectionRequest>>(error);
    }
  }

  @override
  Future<LearningConnectionsResult<List<LearningConnectionRequest>>>
      getOutgoingRequests() async {
    final client = _client;
    if (client == null) {
      return const LearningConnectionsResult.failure(
        errorMessage: disconnectedNotice,
        failureType: LearningConnectionsFailureType.serviceUnavailable,
      );
    }
    try {
      final items = await client.list(LearningActivityKind.connection);
      final pending = items
          .where((s) => s.status?.toLowerCase() == 'pending')
          .map((s) => _toRequest(s, isIncoming: false))
          .toList();
      return LearningConnectionsResult.success(
          List<LearningConnectionRequest>.unmodifiable(pending));
    } catch (error) {
      return _mapFailure<List<LearningConnectionRequest>>(error);
    }
  }

  @override
  Future<LearningConnectionsResult<LearningConnectionRequest>> sendRequest({
    required String recipientProfileId,
    required String recipientDisplayName,
    Iterable<String>? recipientSkills,
    String? note,
  }) async {
    final trimmedId = recipientProfileId.trim();
    if (trimmedId.isEmpty) {
      return const LearningConnectionsResult.failure(
        errorMessage: 'Invalid recipient profile ID.',
        failureType: LearningConnectionsFailureType.badRequest,
      );
    }
    final client = _client;
    if (client == null) {
      return const LearningConnectionsResult.failure(
        errorMessage: disconnectedNotice,
        failureType: LearningConnectionsFailureType.serviceUnavailable,
      );
    }
    if (!LearningActivityHttpClient.isUuid(trimmedId)) {
      return const LearningConnectionsResult.failure(
        errorMessage: 'Invalid recipient profile ID.',
        failureType: LearningConnectionsFailureType.badRequest,
      );
    }
    try {
      final snap = await client.create(LearningActivityKind.connection, {
        'targetProfiles': [trimmedId],
        if (note != null && note.trim().isNotEmpty)
          'commitments': [note.trim()],
      });
      return LearningConnectionsResult.success(_toRequest(
        snap,
        receiverProfileId: trimmedId,
        receiverDisplayName: recipientDisplayName.trim().isNotEmpty
            ? recipientDisplayName.trim()
            : 'Learning Partner',
        note: note,
        isIncoming: false,
      ));
    } catch (error) {
      return _mapFailure<LearningConnectionRequest>(error);
    }
  }

  Future<LearningConnectionsResult<LearningConnectionRequest>> _transition(
    String requestId,
    LearningActivityAction action, {
    required bool isIncoming,
  }) async {
    final cleanId = requestId.trim();
    if (cleanId.isEmpty) {
      return const LearningConnectionsResult.failure(
        errorMessage: 'Request ID is required.',
        failureType: LearningConnectionsFailureType.badRequest,
      );
    }
    final client = _client;
    if (client == null) {
      return const LearningConnectionsResult.failure(
        errorMessage: disconnectedNotice,
        failureType: LearningConnectionsFailureType.serviceUnavailable,
      );
    }
    try {
      final snap = await client.command(
        LearningActivityKind.connection,
        cleanId,
        action,
      );
      return LearningConnectionsResult.success(
        _toRequest(snap, isIncoming: isIncoming),
      );
    } catch (error) {
      return _mapFailure<LearningConnectionRequest>(error);
    }
  }

  @override
  Future<LearningConnectionsResult<LearningConnectionRequest>> acceptRequest(
          String requestId) =>
      _transition(requestId, LearningActivityAction.accept, isIncoming: true);

  @override
  Future<LearningConnectionsResult<LearningConnectionRequest>> declineRequest(
          String requestId) =>
      _transition(requestId, LearningActivityAction.decline, isIncoming: true);

  @override
  Future<LearningConnectionsResult<LearningConnectionRequest>> cancelRequest(
          String requestId) =>
      _transition(requestId, LearningActivityAction.cancel, isIncoming: false);

  @override
  Future<LearningConnectionsResult<void>> removeConnection(
      String connectionId) async {
    final cleanId = connectionId.trim();
    if (cleanId.isEmpty) {
      return const LearningConnectionsResult.failure(
        errorMessage: 'Invalid connection ID.',
        failureType: LearningConnectionsFailureType.badRequest,
      );
    }
    final client = _client;
    if (client == null) {
      return const LearningConnectionsResult.failure(
        errorMessage: disconnectedNotice,
        failureType: LearningConnectionsFailureType.serviceUnavailable,
      );
    }
    try {
      await client.command(
        LearningActivityKind.connection,
        cleanId,
        LearningActivityAction.disconnect,
      );
      return const LearningConnectionsResult.success(null);
    } catch (error) {
      return _mapFailure<void>(error);
    }
  }
}
