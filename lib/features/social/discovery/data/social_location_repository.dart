import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';

typedef SocialLocationCapture = Future<({double latitude, double longitude})> Function();

/// Owner-bound, transient Social location evidence; never caches coordinates.
class SocialLocationRepository {
  SocialLocationRepository({
    required AndrilApiClient api,
    required SessionController session,
    required bool Function() isAuthorized,
  }) : _api = api, _session = session, _owner = session.backendSession,
       _isAuthorized = isAuthorized;

  final AndrilApiClient _api;
  final SessionController _session;
  final BackendSession? _owner;
  final bool Function() _isAuthorized;
  bool _busy = false;

  bool get isCurrent => _owner != null &&
      _session.backendSession == _owner &&
      _session.activeModule == 'social' &&
      _session.isModuleHomeAuthorized('social') && _isAuthorized();

  void _authorize() {
    if (!isCurrent) throw const HandoffFailure(HandoffIssue.forbidden);
  }

  Future<void> update({
    required bool consent,
    required SocialLocationCapture capture,
  }) async {
    _authorize();
    if (!consent || _busy) throw const HandoffFailure(HandoffIssue.badRequest);
    _busy = true;
    try {
      final coordinates = await capture();
      _authorize();
      await _api.writeSocialLocation(_owner!,
          latitude: coordinates.latitude, longitude: coordinates.longitude,
          withdraw: false, authorizeAccess: _authorize);
    } finally {
      _busy = false;
    }
  }

  Future<void> withdraw() async {
    _authorize();
    if (_busy) throw const HandoffFailure(HandoffIssue.badRequest);
    _busy = true;
    try {
      await _api.writeSocialLocation(_owner!, withdraw: true,
          authorizeAccess: _authorize);
    } finally {
      _busy = false;
    }
  }
}
