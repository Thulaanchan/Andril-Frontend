import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';

import '../domain/social_preferences_model.dart';

/// A private snapshot; null selections distinguish never saved from cleared.
class SocialInterestSelectionsSnapshot {
  SocialInterestSelectionsSnapshot({
    required Iterable<SocialInterestItem> catalogue,
    required Iterable<String>? interestIds,
    required this.revision,
  })  : catalogue = List.unmodifiable(catalogue),
        interestIds = interestIds == null ? null : Set.unmodifiable(interestIds);

  final List<SocialInterestItem> catalogue;
  final Set<String>? interestIds;
  final int revision;
}

/// Bound to the Social admission and backend session of this screen instance.
class SocialInterestSelectionsRepository {
  SocialInterestSelectionsRepository({
    required AndrilApiClient api,
    required SessionController session,
    required bool Function() isAuthorized,
  })  : _api = api,
        _session = session,
        _owner = session.backendSession,
        _isAuthorized = isAuthorized;

  final AndrilApiClient _api;
  final SessionController _session;
  final BackendSession? _owner;
  final bool Function() _isAuthorized;

  static final _uuid = RegExp(
    r'^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$',
  );

  bool get isCurrent =>
      _owner != null &&
      _session.backendSession == _owner &&
      _session.activeModule == 'social' &&
      _session.isModuleHomeAuthorized('social') &&
      _isAuthorized();

  void _authorize() {
    if (!isCurrent) {
      throw const HandoffFailure(HandoffIssue.forbidden);
    }
  }

  static Never _invalid() =>
      throw const HandoffFailure(HandoffIssue.invalidResponse);

  static String _id(Object? value) {
    if (value is! String ||
        !_uuid.hasMatch(value) ||
        value == '00000000-0000-0000-0000-000000000000') {
      _invalid();
    }
    return value.toLowerCase();
  }

  Future<SocialInterestSelectionsSnapshot> load() async {
    _authorize();
    final catalogue = await _api.requestSocialInterestSelections(
      _owner!,
      catalogue: true,
      authorizeAccess: _authorize,
    );
    if (catalogue is! List) _invalid();
    final items = <SocialInterestItem>[];
    final seen = <String>{};
    for (final row in catalogue) {
      if (row is! Map<String, dynamic> ||
          row.length != 2 ||
          row['displayName'] is! String ||
          (row['displayName'] as String).trim().isEmpty) {
        _invalid();
      }
      final id = _id(row['id']);
      if (!seen.add(id)) _invalid();
      items.add(SocialInterestItem(id: id, label: row['displayName'] as String));
    }

    _authorize();
    final result = await _api.requestSocialInterestSelections(
      _owner!,
      authorizeAccess: _authorize,
    );
    _authorize();
    if (result is! Map<String, dynamic> ||
        result.length != 2 ||
        !result.containsKey('interestIds') ||
        result['revision'] is! int ||
        (result['revision'] as int) < 0) {
      _invalid();
    }
    final raw = result['interestIds'];
    Set<String>? selected;
    if (raw != null) {
      if (raw is! List) _invalid();
      selected = <String>{};
      for (final value in raw) {
        final id = _id(value);
        if (!seen.contains(id) || !selected.add(id)) _invalid();
      }
    }
    return SocialInterestSelectionsSnapshot(
      catalogue: items,
      interestIds: selected,
      revision: result['revision'] as int,
    );
  }

  Future<void> save(
    SocialInterestSelectionsSnapshot snapshot,
    Iterable<String> selections,
  ) async {
    _authorize();
    final ids = selections.toList(growable: false);
    final allowed = snapshot.catalogue.map((item) => item.id).toSet();
    if (ids.toSet().length != ids.length ||
        ids.any((id) => !allowed.contains(id))) {
      throw const HandoffFailure(HandoffIssue.badRequest);
    }
    await _api.replaceSocialInterestSelections(
      _owner!,
      interestIds: ids,
      authorizeAccess: _authorize,
    );
    _authorize();
  }
}
