import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import '../../social_http.dart';
import 'social_zone.dart';
import 'social_zone_repository.dart';

class LiveSocialZoneRepository implements ISocialZoneRepository {
  const LiveSocialZoneRepository(this.api);

  final SocialHttp api;
  static const _query = {'module': 'social', 'groupKind': '3'};
  static const _scope = {'module': 'social', 'groupKind': 3};

  @override
  Future<ZoneResult<List<SocialZone>>> getZones({String? category, String? query}) =>
      _read(() async {
        final search = query?.trim() ?? '';
        if (search.length > 200) {
          throw const HandoffFailure(HandoffIssue.badRequest);
        }
        final rows = await api.list(SocialEndpoint.zoneDiscovery, query: {
          ..._query,
          'maximum': '25',
          if (search.isNotEmpty) 'search': search,
        });
        return List.unmodifiable(rows.map((row) => _zone(_object(row))));
      });

  @override
  Future<ZoneResult<SocialZone>> getZoneDetails(String zoneId) => _read(() async {
    final record = await details(zoneId);
    final participation = await api.object(
      SocialEndpoint.zoneParticipation, id: zoneId, query: _query,
    );
    _requireScope(participation, 'groupId', zoneId);
    final member = switch (participation['state']) {
      0 => ZoneMembershipStatus.notMember,
      1 => ZoneMembershipStatus.member,
      2 => ZoneMembershipStatus.pendingApproval,
      _ => throw const FormatException('Invalid Zone participation'),
    };
    return _zone(record).copyWith(membershipStatus: member);
  });

  Future<Map<String, Object?>> details(String zoneId) async {
    final record = await api.object(SocialEndpoint.zoneDetails, id: zoneId, query: _query);
    _requireScope(record, 'id', zoneId);
    if (record['revision'] is! int || record['isDiscoverable'] is! bool ||
        !const {'private', 'public'}.contains(record['visibility'])) {
      throw const FormatException('Invalid Zone configuration');
    }
    return record;
  }

  Future<ZoneResult<SocialZone>> save({
    String? id, int? revision, required String name, required String description,
    required bool discoverable, required bool isPublic,
  }) => _read(() async {
    final row = await api.object(
      id == null ? SocialEndpoint.zoneCreate : SocialEndpoint.zoneConfiguration,
      id: id,
      body: {
        ..._scope,
        'name': name,
        'description': description.isEmpty ? null : description,
        'isDiscoverable': discoverable,
        'visibility': isPublic ? 'public' : 'private',
        if (id != null) 'expectedRevision': revision,
      },
    );
    _requireScope(row, 'id', id);
    return _zone(row);
  });

  Future<ZoneResult<List<String>>> admissions(String zoneId) => _read(() async {
    final rows = await api.list(SocialEndpoint.zoneAdmissions,
      id: zoneId, query: {..._query, 'maximum': '25'});
    return List.unmodifiable(rows.map((row) {
      final record = _object(row);
      final id = record['requestId'];
      if (id is! String || id.isEmpty) throw const FormatException('Invalid request handle');
      return id;
    }));
  });

  Future<ZoneResult<bool>> decide(String zoneId, String handle, bool approve) =>
    _read(() async {
      await _write(SocialEndpoint.zoneDecide, zoneId, {
        ..._scope, 'requestId': handle, 'approve': approve,
      });
      return true;
    });

  @override
  Future<ZoneResult<SocialZone>> joinZone(String zoneId) =>
      _membership(SocialEndpoint.zoneJoin, zoneId);

  Future<ZoneResult<SocialZone>> cancel(String zoneId) =>
      _membership(SocialEndpoint.zoneCancel, zoneId);

  @override
  Future<ZoneResult<SocialZone>> leaveZone(String zoneId) =>
      _membership(SocialEndpoint.zoneLeave, zoneId);

  Future<ZoneResult<SocialZone>> _membership(SocialEndpoint operation, String zoneId) async {
    final result = await _read(() => _write(operation, zoneId, _scope));
    if (result.failureOrNull case final failure?) return ZoneResult.failure(failure);
    return getZoneDetails(zoneId);
  }

  Future<void> _write(SocialEndpoint operation, String id, Map<String, Object> body) async {
    final reply = await api.object(operation, id: id, body: body);
    if (reply['success'] != true) throw const HandoffFailure(HandoffIssue.conflict);
  }

  static Future<ZoneResult<T>> _read<T>(Future<T> Function() load) async {
    try {
      return ZoneResult.success(await load());
    } on HandoffFailure catch (failure) {
      final (type, message) = switch (failure.issue) {
        HandoffIssue.reauthenticationRequired || HandoffIssue.sessionChanged =>
          (ZoneFailureType.sessionExpired, 'Sign in again to use Social Zones.'),
        HandoffIssue.forbidden || HandoffIssue.verificationRequired =>
          (ZoneFailureType.authorizationDenied, 'You do not have access to this Zone action.'),
        HandoffIssue.badRequest =>
          (ZoneFailureType.validationFailure, 'Check the Zone details and try again.'),
        HandoffIssue.conflict =>
          (ZoneFailureType.validationFailure, 'The Zone may have changed or reached a limit. Refresh and try again.'),
        _ when failure.statusCode == 404 =>
          (ZoneFailureType.notFound, 'This Zone is unavailable.'),
        _ => (ZoneFailureType.dependencyFailure, 'Social Zones are unavailable. Try again.'),
      };
      return ZoneResult.failure(ZoneFailure(type: type, message: message));
    } on FormatException {
      return const ZoneResult.failure(ZoneFailure(
        type: ZoneFailureType.dependencyFailure, message: 'Zone information could not be verified.'));
    }
  }

  static Map<String, Object?> _object(Object? row) {
    if (row is Map<String, Object?>) return row;
    throw const FormatException('Invalid Zone record');
  }

  static void _requireScope(Map<String, Object?> row, String field, String? id) {
    final returnedId = row[field];
    if (row['module'] != 'social' || row['groupKind'] != 3 ||
        returnedId is! String || returnedId.isEmpty || (id != null && returnedId != id)) {
      throw const FormatException('Invalid Zone scope');
    }
  }

  static SocialZone _zone(Map<String, Object?> row) {
    _requireScope(row, 'id', null);
    final name = row['name'];
    final description = row['description'];
    if (name is! String || name.isEmpty || (description != null && description is! String)){
      throw const FormatException('Invalid Zone details');
    }
    return SocialZone(id: row['id'] as String, name: name,
      description: description as String? ?? '', requiresApproval: true, showsMemberCount: false);
  }
}
