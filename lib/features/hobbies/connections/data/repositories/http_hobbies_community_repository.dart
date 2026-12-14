import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';

import '../../domain/entities/hobbies_connection.dart';
import '../../domain/entities/hobbies_connection_request.dart';

/// Action codes matching backend `HobbiesConnectionAction`.
abstract final class HobbiesConnectionActionCode {
  static const int accept = 1;
  static const int decline = 2;
  static const int cancel = 3;
  static const int disconnect = 4;
}

/// Snapshot of Hobbies preferences returned by `/api/v1/hobbies/preferences`.
class HobbiesPreferencesSnapshot {
  const HobbiesPreferencesSnapshot({
    required this.interests,
    required this.activityStyle,
    required this.isDiscoverableForConnections,
    required this.revision,
    required this.updatedAtUtc,
  });

  final List<String> interests;
  final String? activityStyle;
  final bool isDiscoverableForConnections;
  final int revision;
  final DateTime? updatedAtUtc;
}

/// Discovered Hobbies community member returned by `/api/v1/hobbies/people`.
class HobbiesDiscoveredPersonSnapshot {
  const HobbiesDiscoveredPersonSnapshot({
    required this.profileId,
    required this.displayName,
    required this.activityStyle,
    required this.interests,
  });

  final String profileId;
  final String displayName;
  final String? activityStyle;
  final List<String> interests;
}

/// Snapshot of established connections and pending requests from `/api/v1/hobbies/connections`.
class HobbiesConnectionsSnapshot {
  const HobbiesConnectionsSnapshot({
    required this.connections,
    required this.requests,
    required this.revisionsByConnectionId,
  });

  final List<HobbiesConnection> connections;
  final List<HobbiesConnectionRequest> requests;
  final Map<String, int> revisionsByConnectionId;
}

/// HTTP repository for Hobbies Preferences, People Discovery, and Connections.
class HttpHobbiesCommunityRepository {
  HttpHobbiesCommunityRepository({
    required SessionController sessionController,
    required AndrilApiClient apiClient,
  }) : _sessionController = sessionController,
       _apiClient = apiClient;

  final SessionController _sessionController;
  final AndrilApiClient _apiClient;

  BackendSession _requireAuthorizedSession() {
    final session = _sessionController.backendSession;
    if (session == null ||
        _sessionController.phase != SessionPhase.signedIn ||
        _sessionController.activeModule != 'hobbies' ||
        !_sessionController.isModuleHomeAuthorized('hobbies')) {
      throw const HandoffFailure(HandoffIssue.forbidden);
    }
    return session;
  }

  Future<HobbiesPreferencesSnapshot> getPreferences() async {
    final session = _requireAuthorizedSession();
    final json = await _apiClient.getHobbiesPreferences(session);
    return _mapPreferences(json);
  }

  Future<HobbiesPreferencesSnapshot> savePreferences({
    required List<String> interests,
    String? activityStyle,
    required bool isDiscoverableForConnections,
    int? expectedRevision,
  }) async {
    final session = _requireAuthorizedSession();
    final json = await _apiClient.upsertHobbiesPreferences(
      session,
      interests: interests,
      activityStyle: activityStyle,
      isDiscoverableForConnections: isDiscoverableForConnections,
      expectedRevision: expectedRevision,
    );
    return _mapPreferences(json);
  }

  Future<List<HobbiesDiscoveredPersonSnapshot>> discoverPeople({
    String? query,
    int limit = 25,
  }) async {
    final session = _requireAuthorizedSession();
    final json = await _apiClient.discoverHobbiesPeople(
      session,
      query: query,
      limit: limit,
    );
    final rawPeople = json['people'];
    if (rawPeople is! List) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    return rawPeople
        .whereType<Map<Object?, Object?>>()
        .map((raw) {
          final interestsRaw = raw['interests'];
          final interests = interestsRaw is List
              ? interestsRaw.map((e) => e.toString()).toList(growable: false)
              : const <String>[];
          return HobbiesDiscoveredPersonSnapshot(
            profileId: raw['profileId']?.toString() ?? '',
            displayName: raw['displayName']?.toString() ?? '',
            activityStyle: raw['activityStyle']?.toString(),
            interests: interests,
          );
        })
        .toList(growable: false);
  }

  Future<HobbiesConnectionsSnapshot> listConnections() async {
    final session = _requireAuthorizedSession();
    final json = await _apiClient.listHobbiesConnections(session);
    final rawList = json['connections'];
    if (rawList is! List) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }

    final connections = <HobbiesConnection>[];
    final requests = <HobbiesConnectionRequest>[];
    final revisions = <String, int>{};

    for (final rawItem in rawList) {
      if (rawItem is! Map<String, Object?>) {
        throw const HandoffFailure(HandoffIssue.invalidResponse);
      }
      final item = _validateConnection(rawItem);
      final id = item['id']?.toString() ?? '';
      final peerId = item['peerProfileId']?.toString() ?? '';
      final isRequester = item['isRequester'] == true;
      final status = item['status'];
      final revisionRaw = item['revision'];
      final revision = revisionRaw as int;
      final updatedAtRaw = item['updatedAtUtc']?.toString();
      final updatedAt = updatedAtRaw == null
          ? null
          : DateTime.tryParse(updatedAtRaw);

      if (id.isNotEmpty) {
        revisions[id] = revision;
      }

      if (status == 2 || status == 'Accepted') {
        connections.add(
          HobbiesConnection(
            id: id,
            userId: peerId,
            displayName: peerId,
            primaryHobby: '',
            city: '',
            connectedAt: updatedAt,
          ),
        );
      } else if (status == 1 || status == 'Pending') {
        requests.add(
          HobbiesConnectionRequest(
            id: id,
            userId: peerId,
            displayName: peerId,
            primaryHobby: '',
            city: '',
            direction: isRequester
                ? HobbiesConnectionRequestDirection.outgoing
                : HobbiesConnectionRequestDirection.incoming,
            createdAt: updatedAt,
          ),
        );
      }
    }

    return HobbiesConnectionsSnapshot(
      connections: List<HobbiesConnection>.unmodifiable(connections),
      requests: List<HobbiesConnectionRequest>.unmodifiable(requests),
      revisionsByConnectionId: Map<String, int>.unmodifiable(revisions),
    );
  }

  Future<Map<String, Object?>> requestConnection(String targetProfileId) async {
    final session = _requireAuthorizedSession();
    final response = await _apiClient.requestHobbiesConnection(
      session,
      targetProfileId,
    );
    final dto = _validateConnection(response);
    if (dto['peerProfileId'] != targetProfileId) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    return dto;
  }

  Future<Map<String, Object?>> transitionConnection(
    String connectionId, {
    required int action,
    required int expectedRevision,
  }) async {
    final session = _requireAuthorizedSession();
    final response = await _apiClient.transitionHobbiesConnection(
      session,
      connectionId,
      action: action,
      expectedRevision: expectedRevision,
    );
    final dto = _validateConnection(response);
    if (dto['id'] != connectionId) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    return dto;
  }

  static Map<String, Object?> _validateConnection(Map<String, Object?> dto) {
    final revision = dto['revision'];
    if (dto['id'] is! String ||
        (dto['id'] as String).isEmpty ||
        dto['peerProfileId'] is! String ||
        (dto['peerProfileId'] as String).isEmpty ||
        dto['isRequester'] is! bool ||
        revision is! int ||
        revision < 1 ||
        !const {
          1,
          2,
          3,
          4,
          5,
          'Pending',
          'Accepted',
          'Declined',
          'Cancelled',
          'Disconnected',
        }.contains(dto['status']) ||
        dto['updatedAtUtc'] is! String ||
        DateTime.tryParse(dto['updatedAtUtc'] as String)?.isUtc != true) {
      throw const HandoffFailure(HandoffIssue.invalidResponse);
    }
    return dto;
  }

  static HobbiesPreferencesSnapshot _mapPreferences(Map<String, Object?> json) {
    final rawInterests = json['interests'];
    final interests = rawInterests is List
        ? rawInterests.map((e) => e.toString()).toList(growable: false)
        : const <String>[];
    final revRaw = json['revision'];
    final revision = revRaw is int
        ? revRaw
        : int.tryParse(revRaw?.toString() ?? '') ?? 0;
    final updatedRaw = json['updatedAtUtc']?.toString();
    return HobbiesPreferencesSnapshot(
      interests: interests,
      activityStyle: json['activityStyle']?.toString(),
      isDiscoverableForConnections:
          json['isDiscoverableForConnections'] == true,
      revision: revision,
      updatedAtUtc: updatedRaw == null ? null : DateTime.tryParse(updatedRaw),
    );
  }
}
