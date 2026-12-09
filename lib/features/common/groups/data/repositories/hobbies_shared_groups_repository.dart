import '../../../../../core/network/api_client/andril_api_client.dart';
import '../../../../../core/security/session/session_controller.dart';

/// M3 handoff adapter; not wired to Hobbies routes until owner acceptance.
/// No account IDs, actor IDs, arbitrary module values or client role grants.
class HobbiesSharedGroupsRepository {
  HobbiesSharedGroupsRepository({
    required AndrilApiClient api,
    required SessionController session,
    required bool Function() isAuthorized,
  }) : _api = api, _session = session, _owner = session.backendSession,
       _isAuthorized = isAuthorized;

  final AndrilApiClient _api;
  final SessionController _session;
  final BackendSession? _owner;
  final bool Function() _isAuthorized;

  bool get isCurrent => _owner != null &&
      _session.backendSession == _owner &&
      _session.activeModule == 'hobbies' &&
      _session.isModuleHomeAuthorized('hobbies') && _isAuthorized();

  void _authorize() {
    if (!isCurrent) throw const HandoffFailure(HandoffIssue.forbidden);
  }

  static Never _invalid() =>
      throw const HandoffFailure(HandoffIssue.invalidResponse);

  static bool _id(Object? value) => value is String &&
      RegExp(r'^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$').hasMatch(value) &&
      value != '00000000-0000-0000-0000-000000000000';

  static Map<String, Object?> _object(Object? value, int length) {
    if (value is! Map<String, dynamic> || value.length != length) _invalid();
    return Map.unmodifiable(value);
  }

  static Map<String, Object?> _group(Object? value, {
    required bool details, String? expectedId,
  }) {
    final row = _object(value, details ? 8 : 4);
    final id = row['id'];
    final name = row['name'];
    if (!_id(id) || row['module'] != 'hobbies' || row['groupKind'] != 2 ||
        (expectedId != null && (id as String).toLowerCase() != expectedId.toLowerCase()) ||
        name is! String || name.trim().isEmpty || name.length > 160) _invalid();
    if (details) {
      final description = row['description'];
      final revision = row['revision'];
      if (!row.containsKey('description') ||
          (description != null && (description is! String || description.length > 2000)) ||
          row['isDiscoverable'] is! bool ||
          !['private', 'public'].contains(row['visibility']) ||
          revision is! int || revision < 1) _invalid();
    }
    return row;
  }

  /// Returns immutable, allowlisted projections only; callers must not infer
  /// host role, entitlement or membership from discovery or detail results.
  Future<Object> execute(
    SharedGroupOperation operation, {
    String? groupId, String search = '', String? requestId, bool? approve,
    String? name, String? description, bool? discoverable,
    String? visibility, int? expectedRevision,
  }) async {
    _authorize();
    final raw = await _api.requestHobbiesClub(operation, _owner!,
        groupId: groupId, search: search, requestId: requestId, approve: approve,
        name: name, description: description, discoverable: discoverable,
        visibility: visibility, expectedRevision: expectedRevision,
        authorizeAccess: _authorize);
    _authorize();
    switch (operation) {
      case SharedGroupOperation.discover:
      case SharedGroupOperation.admissions:
        if (raw is! List || raw.length > 25) _invalid();
        final seen = <String>{};
        final list = <Map<String, Object?>>[];
        for (final item in raw) {
          final row = operation == SharedGroupOperation.discover
              ? _group(item, details: false) : _object(item, 2);
          final id = row[operation == SharedGroupOperation.discover ? 'id' : 'requestId'];
          if (!_id(id) || !seen.add((id as String).toLowerCase())) _invalid();
          if (operation == SharedGroupOperation.admissions) {
            final value = row['requestedAtUtc'];
            if (value is! String || DateTime.tryParse(value)?.isUtc != true) _invalid();
          }
          list.add(row);
        }
        return List.unmodifiable(list);
      case SharedGroupOperation.details:
      case SharedGroupOperation.create:
      case SharedGroupOperation.configure:
        final row = _group(raw, details: true, expectedId: groupId);
        if (operation == SharedGroupOperation.configure &&
            (row['revision'] as int) <= expectedRevision!) _invalid();
        return row;
      case SharedGroupOperation.participation:
        final row = _object(raw, 4);
        final id = row['groupId'];
        if (!_id(id) || (id as String).toLowerCase() != groupId!.toLowerCase() ||
            row['module'] != 'hobbies' || row['groupKind'] != 2 ||
            row['state'] is! int || ![0, 1, 2].contains(row['state'])) _invalid();
        return row;
      case SharedGroupOperation.requestJoin:
      case SharedGroupOperation.cancelJoin:
      case SharedGroupOperation.decideAdmission:
      case SharedGroupOperation.leave:
        final row = _object(raw, 3);
        final expectedCreated = operation == SharedGroupOperation.decideAdmission && approve == true;
        if (row['success'] != true || row['membershipCreated'] != expectedCreated ||
            row['entityRemoved'] is! bool ||
            (operation != SharedGroupOperation.leave && row['entityRemoved'] != false)) _invalid();
        return row;
    }
  }
}
