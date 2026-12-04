import '../../../../core/network/api_client/andril_api_client.dart';
import '../../../../core/security/session/session_controller.dart';
import '../../discovery/data/social_discovery_repository.dart';
import '../domain/social_relationship.dart';

/// Authoritative repository interface for Social dating relationships, likes, and mutual matches.
abstract class ISocialRelationshipRepository {
  /// Fetches received dating interest ('likes') for the authenticated caller (S43).
  Future<DiscoveryResult<List<SocialRelationship>>> getReceivedLikes({
    int page = 0,
    int pageSize = 20,
  });

  /// Fetches sent dating interest for the authenticated caller (S11).
  Future<DiscoveryResult<List<SocialRelationship>>> getSentLikes({
    int page = 0,
    int pageSize = 20,
  });

  /// Fetches confirmed active connections for the authenticated caller (S13).
  Future<DiscoveryResult<List<SocialRelationship>>> getConnections({
    SocialConnectionCategory category = SocialConnectionCategory.all,
    int page = 0,
    int pageSize = 20,
  });

  /// Retrieves privacy-preserving relationship standing with a target candidate.
  Future<DiscoveryResult<SocialRelationshipStatusResult>> getRelationshipStatus({
    required String targetProfileId,
  });

  /// Records caller directional interest toward a candidate profile (CF-20).
  Future<DiscoveryResult<SocialRelationshipOperationResult>> recordInterest({
    required String targetProfileId,
    required bool isPositive,
  });

  /// Revokes an active mutual match (unmatch) between participants.
  Future<DiscoveryResult<SocialRevocationResult>> revokeMatch({
    required String targetProfileId,
  });
}

/// Production implementation of [ISocialRelationshipRepository].
///
/// Follows M5-FE-S12/S13 relationship data governance:
/// - Fails closed: relationship endpoints remain dormant until backend activation is formally authorized.
/// - Returns explicit [DiscoveryFailureType.serviceUnavailable] rather than faking production mock data.
/// - Sanitizes all error messages to protect privacy and internal system state.
class SocialRelationshipRepository implements ISocialRelationshipRepository {
  /// Whether backend relationship endpoints have been formally authorized for live network traffic.
  /// Defaults to false (dormant-safe boundary).
  final bool isBackendActivated;

  final AndrilApiClient? api;
  final SessionController? sessionController;
  final bool Function()? isAuthorized;

  const SocialRelationshipRepository({
    this.isBackendActivated = false,
    this.api,
    this.sessionController,
    this.isAuthorized,
  });

  static final _profileId = RegExp(
    r'^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$',
  );

  static bool _validId(Object? value) =>
      value is String &&
      _profileId.hasMatch(value) &&
      value != '00000000-0000-0000-0000-000000000000';

  void _authorize(BackendSession owner) {
    final session = sessionController;
    if (session == null ||
        session.backendSession != owner ||
        session.activeModule != 'social' ||
        !session.isModuleHomeAuthorized('social') ||
        isAuthorized?.call() != true) {
      throw const HandoffFailure(HandoffIssue.forbidden);
    }
  }

  Future<DiscoveryResult<T>> _execute<T>(
    Future<T> Function(AndrilApiClient client, BackendSession owner) action,
  ) async {
    if (!isBackendActivated || api == null || sessionController == null) {
      return const DiscoveryResult.failure(
        errorMessage: 'Dating relationship service is currently unavailable.',
        failureType: DiscoveryFailureType.serviceUnavailable,
      );
    }
    try {
      final owner = sessionController!.backendSession;
      if (owner == null) {
        throw const HandoffFailure(HandoffIssue.reauthenticationRequired);
      }
      _authorize(owner);
      final result = await action(api!, owner);
      _authorize(owner);
      return DiscoveryResult.success(result);
    } on HandoffFailure catch (error) {
      return DiscoveryResult.failure(
        errorMessage: 'Dating relationship request could not be verified.',
        failureType: switch (error.issue) {
          HandoffIssue.reauthenticationRequired ||
          HandoffIssue.verificationRequired ||
          HandoffIssue.forbidden ||
          HandoffIssue.sessionChanged => DiscoveryFailureType.unauthorized,
          HandoffIssue.badRequest => DiscoveryFailureType.badRequest,
          HandoffIssue.invalidResponse => DiscoveryFailureType.unknown,
          _ => DiscoveryFailureType.serviceUnavailable,
        },
      );
    }
  }

  static Never _invalid() =>
      throw const HandoffFailure(HandoffIssue.invalidResponse);

  @override
  Future<DiscoveryResult<List<SocialRelationship>>> getReceivedLikes({
    int page = 0,
    int pageSize = 20,
  }) async {
    if (page < 0 || pageSize <= 0) {
      return const DiscoveryResult.failure(
        errorMessage: 'Invalid pagination arguments.',
        failureType: DiscoveryFailureType.badRequest,
      );
    }

    if (!isBackendActivated) {
      return const DiscoveryResult.failure(
        errorMessage: 'Received likes service is currently preparing and unavailable.',
        failureType: DiscoveryFailureType.serviceUnavailable,
      );
    }

    return const DiscoveryResult.failure(
      errorMessage: 'Received likes service is currently unavailable.',
      failureType: DiscoveryFailureType.serviceUnavailable,
    );
  }

  @override
  Future<DiscoveryResult<List<SocialRelationship>>> getSentLikes({
    int page = 0,
    int pageSize = 20,
  }) async {
    if (page < 0 || pageSize <= 0) {
      return const DiscoveryResult.failure(
        errorMessage: 'Invalid pagination arguments.',
        failureType: DiscoveryFailureType.badRequest,
      );
    }

    if (!isBackendActivated) {
      return const DiscoveryResult.failure(
        errorMessage: 'Sent likes service is currently preparing and unavailable.',
        failureType: DiscoveryFailureType.serviceUnavailable,
      );
    }

    return const DiscoveryResult.failure(
      errorMessage: 'Sent likes service is currently unavailable.',
      failureType: DiscoveryFailureType.serviceUnavailable,
    );
  }

  @override
  Future<DiscoveryResult<List<SocialRelationship>>> getConnections({
    SocialConnectionCategory category = SocialConnectionCategory.all,
    int page = 0,
    int pageSize = 20,
  }) async {
    if (page < 0 || pageSize <= 0) {
      return const DiscoveryResult.failure(
        errorMessage: 'Invalid pagination arguments.',
        failureType: DiscoveryFailureType.badRequest,
      );
    }

    if (!isBackendActivated) {
      return const DiscoveryResult.failure(
        errorMessage: 'Connections service is currently preparing and unavailable.',
        failureType: DiscoveryFailureType.serviceUnavailable,
      );
    }

    return const DiscoveryResult.failure(
      errorMessage: 'Connections service is currently unavailable.',
      failureType: DiscoveryFailureType.serviceUnavailable,
    );
  }

  @override
  Future<DiscoveryResult<SocialRelationshipStatusResult>> getRelationshipStatus({
    required String targetProfileId,
  }) async {
    if (targetProfileId.trim().isEmpty) {
      return const DiscoveryResult.failure(
        errorMessage: 'Target profile ID must not be empty.',
        failureType: DiscoveryFailureType.badRequest,
      );
    }

    return _execute((client, owner) async {
      final json = await client.requestSocialRelationship(
        owner,
        targetProfileId: targetProfileId,
        revoke: false,
        authorizeAccess: () => _authorize(owner),
      );
      final active = json['hasActiveMatch'];
      final id = json['matchId'];
      final rawDate = json['matchedAtUtc'];
      final matchedAt = rawDate is String ? DateTime.tryParse(rawDate) : null;
      if (active is! bool ||
          !json.containsKey('matchId') ||
          !json.containsKey('matchedAtUtc') ||
          (active
              ? !_validId(id) || matchedAt == null || !matchedAt.isUtc
              : id != null || rawDate != null)) {
        _invalid();
      }
      return SocialRelationshipStatusResult(
        hasActiveMatch: active,
        matchId: id as String?,
        matchedAtUtc: matchedAt,
      );
    });
  }

  @override
  Future<DiscoveryResult<SocialRelationshipOperationResult>> recordInterest({
    required String targetProfileId,
    required bool isPositive,
  }) async {
    if (targetProfileId.trim().isEmpty) {
      return const DiscoveryResult.failure(
        errorMessage: 'Target profile ID must not be empty.',
        failureType: DiscoveryFailureType.badRequest,
      );
    }

    // Reuse the existing confidential interest contract. No disclosure fields
    // are inferred from the presence of a received-like card.
    final result = await SocialDiscoveryRepository(
      isBackendActivated: isBackendActivated,
      api: api,
      sessionController: sessionController,
      isAuthorized: isAuthorized,
    ).recordInterest(
      targetProfileId: targetProfileId,
      isPositive: isPositive,
    );
    final data = result.data;
    if (!result.isSuccess || data == null) {
      return DiscoveryResult.failure(
        errorMessage: result.errorMessage ?? 'Relationship interest unavailable.',
        failureType: result.failureType ?? DiscoveryFailureType.unknown,
      );
    }
    return DiscoveryResult.success(SocialRelationshipOperationResult(
      success: data.success,
      matchCreated: data.matchCreated,
      matchId: data.matchId,
      visibleState: data.visibleState,
    ));
  }

  @override
  Future<DiscoveryResult<SocialRevocationResult>> revokeMatch({
    required String targetProfileId,
  }) async {
    if (targetProfileId.trim().isEmpty) {
      return const DiscoveryResult.failure(
        errorMessage: 'Target profile ID must not be empty.',
        failureType: DiscoveryFailureType.badRequest,
      );
    }

    return _execute((client, owner) async {
      final json = await client.requestSocialRelationship(
        owner,
        targetProfileId: targetProfileId,
        revoke: true,
        authorizeAccess: () => _authorize(owner),
      );
      final revoked = json['matchRevoked'];
      if (json['success'] != true || revoked is! bool) {
        _invalid();
      }
      return SocialRevocationResult(success: true, matchRevoked: revoked);
    });
  }
}
