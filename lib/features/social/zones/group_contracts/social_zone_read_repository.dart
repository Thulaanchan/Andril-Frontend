import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';

/// Exact discovery/details projection; no member count, roles, or categories.
class SocialZoneCard {
  const SocialZoneCard({required this.id, required this.name});
  final String id;
  final String name;
}

class SocialZoneDetails {
  const SocialZoneDetails({
    required this.card, required this.description,
    required this.discoverable, required this.visibility, required this.revision,
  });
  final SocialZoneCard card;
  final String? description;
  final bool discoverable;
  final String visibility;
  final int revision;
}

enum SocialZoneParticipation { none, member, pending }

class SocialZoneParticipationResult {
  const SocialZoneParticipationResult({required this.entityRemoved});
  final bool entityRemoved;
}

class SocialZoneReadRepository {
  SocialZoneReadRepository({
    required AndrilApiClient api,
    required SessionController session,
    required bool Function() isAuthorized,
  }) : _api = api, _session = session, _owner = session.backendSession,
       _isAuthorized = isAuthorized;

  final AndrilApiClient _api;
  final SessionController _session;
  final BackendSession? _owner;
  final bool Function() _isAuthorized;

  static final _uuid = RegExp(
    r'^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$',
  );
  static bool _validId(Object? id) => id is String && _uuid.hasMatch(id) &&
      id != '00000000-0000-0000-0000-000000000000';

  bool get isCurrent => _owner != null &&
      _session.backendSession == _owner &&
      _session.activeModule == 'social' &&
      _session.isModuleHomeAuthorized('social') && _isAuthorized();

  void _authorize() {
    if (!isCurrent) throw const HandoffFailure(HandoffIssue.forbidden);
  }

  static Never _invalid() =>
      throw const HandoffFailure(HandoffIssue.invalidResponse);

  static SocialZoneCard _card(Object? raw, {required bool details}) {
    if (raw is! Map<String, dynamic> ||
        raw.length != (details ? 8 : 4) ||
        raw['module'] != 'social' || raw['groupKind'] != 3 ||
        !_validId(raw['id'])) _invalid();
    final name = raw['name'];
    if (name is! String || name.trim().isEmpty || name.length > 160) _invalid();
    return SocialZoneCard(id: raw['id'] as String, name: name);
  }

  Future<List<SocialZoneCard>> discover({String search = ''}) async {
    _authorize();
    final raw = await _api.readSocialZones(
      _owner!, search: search, authorizeAccess: _authorize,
    );
    _authorize();
    if (raw is! List || raw.length > 25) _invalid();
    final cards = <SocialZoneCard>[];
    final seen = <String>{};
    for (final value in raw) {
      final card = _card(value, details: false);
      if (!seen.add(card.id.toLowerCase())) _invalid();
      cards.add(card);
    }
    return List.unmodifiable(cards);
  }

  Future<SocialZoneParticipation> participation(String id) async {
    _authorize();
    if (!_validId(id)) throw const HandoffFailure(HandoffIssue.badRequest);
    final raw = await _api.requestSocialZoneParticipation(
      _owner!, groupId: id, operation: SocialZoneParticipationOperation.read,
      authorizeAccess: _authorize,
    );
    _authorize();
    if (raw is! Map<String, dynamic> || raw.length != 4 ||
        raw['groupId'] is! String ||
        (raw['groupId'] as String).toLowerCase() != id.toLowerCase() ||
        raw['module'] != 'social' || raw['groupKind'] != 3 ||
        raw['state'] is! int) _invalid();
    return switch (raw['state']) {
      0 => SocialZoneParticipation.none,
      1 => SocialZoneParticipation.member,
      2 => SocialZoneParticipation.pending,
      _ => _invalid(),
    };
  }

  Future<SocialZoneParticipationResult> changeParticipation(
    String id, SocialZoneParticipationOperation operation,
  ) async {
    _authorize();
    if (!_validId(id) || operation == SocialZoneParticipationOperation.read) {
      throw const HandoffFailure(HandoffIssue.badRequest);
    }
    final requiredState = switch (operation) {
      SocialZoneParticipationOperation.requestJoin => SocialZoneParticipation.none,
      SocialZoneParticipationOperation.cancelJoin => SocialZoneParticipation.pending,
      SocialZoneParticipationOperation.leave => SocialZoneParticipation.member,
      SocialZoneParticipationOperation.read => throw const HandoffFailure(HandoffIssue.badRequest),
    };
    if (await participation(id) != requiredState) {
      throw const HandoffFailure(HandoffIssue.conflict);
    }
    _authorize();
    final raw = await _api.requestSocialZoneParticipation(
      _owner!, groupId: id, operation: operation, authorizeAccess: _authorize,
    );
    _authorize();
    if (raw is! Map<String, dynamic> || raw.length != 3 ||
        raw['success'] != true ||
        raw['membershipCreated'] is! bool || raw['entityRemoved'] is! bool ||
        raw['membershipCreated'] == true ||
        (operation != SocialZoneParticipationOperation.leave &&
            raw['entityRemoved'] == true)) _invalid();
    return SocialZoneParticipationResult(entityRemoved: raw['entityRemoved'] as bool);
  }

  Future<SocialZoneDetails> create({
    required String name,
    required String? description,
    required bool discoverable,
    required String visibility,
  }) async {
    _authorize();
    final raw = await _api.writeSocialZone(
      _owner!, name: name, description: description,
      discoverable: discoverable, visibility: visibility,
      authorizeAccess: _authorize,
    );
    _authorize();
    return _decodeDetails(raw);
  }

  Future<SocialZoneDetails> configure({
    required SocialZoneDetails current,
    required String name,
    required String? description,
    required bool discoverable,
    required String visibility,
    required bool Function() hasHostAuthority,
  }) async {
    void authorize() {
      _authorize();
      if (!hasHostAuthority()) throw const HandoffFailure(HandoffIssue.forbidden);
    }
    authorize();
    final raw = await _api.writeSocialZone(
      _owner!, groupId: current.card.id, expectedRevision: current.revision,
      name: name, description: description, discoverable: discoverable,
      visibility: visibility, authorizeAccess: authorize,
    );
    authorize();
    final result = _decodeDetails(raw, expectedId: current.card.id);
    if (result.revision <= current.revision) _invalid();
    return result;
  }

  Future<SocialZoneDetails> details(String id) async {
    _authorize();
    if (!_validId(id)) throw const HandoffFailure(HandoffIssue.badRequest);
    final raw = await _api.readSocialZones(
      _owner!, groupId: id, authorizeAccess: _authorize,
    );
    _authorize();
    return _decodeDetails(raw, expectedId: id);
  }

  static SocialZoneDetails _decodeDetails(Object? raw, {String? expectedId}) {
    final card = _card(raw, details: true);
    if ((expectedId != null && card.id.toLowerCase() != expectedId.toLowerCase()) ||
        raw is! Map<String, dynamic>) _invalid();
    final description = raw['description'];
    final visibility = raw['visibility'];
    final revision = raw['revision'];
    final discoverable = raw['isDiscoverable'];
    if (!raw.containsKey('description') ||
        (description != null && (description is! String || description.length > 2000)) ||
        (visibility != 'private' && visibility != 'public') ||
        revision is! int || revision < 1 || discoverable is! bool) _invalid();
    return SocialZoneDetails(
      card: card, description: description as String?,
      discoverable: discoverable, visibility: visibility as String,
      revision: revision,
    );
  }
}
