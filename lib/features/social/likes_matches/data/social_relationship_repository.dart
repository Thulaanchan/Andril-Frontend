import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import '../../social_http.dart';
import '../../discovery/domain/social_candidate.dart';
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
  Future<DiscoveryResult<SocialRelationshipStatusResult>>
      getRelationshipStatus({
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

/// Composition supplies an authenticated client only for a current Social scope.
class SocialRelationshipRepository implements ISocialRelationshipRepository {
  const SocialRelationshipRepository(
      {this.isBackendActivated = false, this.http});

  final bool isBackendActivated;
  final SocialHttp? http;
  SocialHttp? get _api => isBackendActivated ? http : null;

  @override
  Future<DiscoveryResult<List<SocialRelationship>>> getReceivedLikes({
    int page = 0,
    int pageSize = 20,
  }) async =>
      const DiscoveryResult.failure(
        errorMessage: 'Received likes are currently unavailable.',
        failureType: DiscoveryFailureType.serviceUnavailable,
      );

  @override
  Future<DiscoveryResult<List<SocialRelationship>>> getSentLikes({
    int page = 0,
    int pageSize = 20,
  }) =>
      _page(SocialEndpoint.sentLikes, page, pageSize);

  @override
  Future<DiscoveryResult<List<SocialRelationship>>> getConnections({
    SocialConnectionCategory category = SocialConnectionCategory.all,
    int page = 0,
    int pageSize = 20,
  }) =>
      _page(SocialEndpoint.connections, page, pageSize,
          favoritesOnly: category == SocialConnectionCategory.favorites);

  Future<DiscoveryResult<List<SocialRelationship>>> _page(
      SocialEndpoint endpoint, int page, int limit,
      {bool favoritesOnly = false}) {
    if (page < 0 || page > 50 || limit < 1 || limit > 50) {
      return Future.value(const DiscoveryResult.failure(
        errorMessage: 'Invalid pagination arguments.',
        failureType: DiscoveryFailureType.badRequest,
      ));
    }
    return socialDiscoveryRequest(_api, (api) async {
      String? cursor;
      for (var index = 0; index <= page; index++) {
        final data = await api.object(endpoint, query: {
          'limit': '$limit',
          if (cursor != null) 'cursor': cursor,
        });
        final items = data['items'] as List<Object?>;
        final next = data['nextCursor'] as String?;
        if (next != null && (next.isEmpty || next == cursor)) {
          throw const FormatException('Invalid relationship continuation.');
        }
        if (index == page) {
          final result = items.map((item) => _item(item as Map<String, Object?>,
              matched: endpoint == SocialEndpoint.connections));
          return List<SocialRelationship>.unmodifiable(
              favoritesOnly ? result.where((item) => item.isFavorite) : result);
        }
        if (next == null) return const <SocialRelationship>[];
        cursor = next;
      }
      throw StateError('Invalid page.');
    });
  }

  SocialRelationship _item(Map<String, Object?> data, {required bool matched}) {
    final profileId = data['profileId'] as String;
    final name = data['displayName'] as String;
    final matchId = matched ? data['matchId'] as String : null;
    final time =
        DateTime.parse(data[matched ? 'matchedAtUtc' : 'likedAtUtc'] as String)
            .toUtc();
    if (profileId.isEmpty ||
        name.trim().isEmpty ||
        (matched && matchId!.isEmpty)) {
      throw const FormatException('Incomplete relationship information.');
    }
    return SocialRelationship(
      id: matchId ?? profileId,
      targetProfileId: profileId,
      candidate:
          SocialCandidate.relationshipPeer(id: profileId, displayName: name),
      state: matched
          ? SocialRelationshipState.matched
          : SocialRelationshipState.pendingUnilateral,
      callerInterest: DirectionalInterest.positive,
      createdAtUtc: time,
      matchEvidence: matchId == null
          ? null
          : SocialMatchEvidence(matchId: matchId, matchedAtUtc: time),
    );
  }

  @override
  Future<DiscoveryResult<SocialRelationshipStatusResult>>
      getRelationshipStatus({
    required String targetProfileId,
  }) =>
          socialDiscoveryRequest(
              _api,
              (api) async => SocialRelationshipStatusResult.fromJson(await api
                  .object(SocialEndpoint.status, id: targetProfileId)));

  @override
  Future<DiscoveryResult<SocialRelationshipOperationResult>> recordInterest({
    required String targetProfileId,
    required bool isPositive,
  }) =>
      socialDiscoveryRequest(
          _api,
          (api) async => SocialRelationshipOperationResult.fromJson(
                  await api.object(SocialEndpoint.interest, body: {
                'targetProfileId': targetProfileId,
                'isPositive': isPositive,
              })));

  @override
  Future<DiscoveryResult<SocialRevocationResult>> revokeMatch({
    required String targetProfileId,
  }) =>
      socialDiscoveryRequest(
          _api,
          (api) async => SocialRevocationResult.fromJson(
              await api.object(SocialEndpoint.revoke, id: targetProfileId)));

  Future<DiscoveryResult<void>> setBlock(String targetProfileId,
          {required bool blocked}) =>
      socialDiscoveryRequest(_api, (api) async {
        await api.object(
            blocked ? SocialEndpoint.block : SocialEndpoint.unblock,
            id: targetProfileId);
      });
}
