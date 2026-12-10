import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';

/// Retains the session which owns this repository, including its private data.
class SocialHttp {
  SocialHttp(
    this.client,
    this._controller, {
    required bool Function() isAuthorized,
  }) : _session = _controller.backendSession,
       _isAuthorized = isAuthorized;

  final AndrilApiClient client;
  final SessionController _controller;
  final BackendSession? _session;
  final bool Function() _isAuthorized;

  BackendSession get _owner =>
      _session ??
      (throw const HandoffFailure(HandoffIssue.reauthenticationRequired));

  void _authorize() {
    if (_controller.backendSession != _owner ||
        _controller.activeModule != 'social' ||
        !_controller.isModuleHomeAuthorized('social') ||
        !_isAuthorized()) {
      throw const HandoffFailure(HandoffIssue.forbidden);
    }
  }

  Future<Map<String, Object?>> object(
    SocialEndpoint endpoint, {
    Object? body,
    String? id,
    Map<String, String>? query,
  }) => client.requestSocial(
    endpoint,
    _owner,
    body: body,
    id: id,
    query: query,
    authorizeAccess: _authorize,
  );

  Future<List<Object?>> list(
    SocialEndpoint endpoint, {
    String? id,
    Map<String, String>? query,
  }) => client.requestSocialList(
    endpoint,
    _owner,
    id: id,
    query: query,
    authorizeAccess: _authorize,
  );
}
