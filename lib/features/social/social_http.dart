import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';

/// Retains the session which owns this repository, including its private data.
class SocialHttp {
  SocialHttp(this.client, SessionController controller)
      : _session = controller.backendSession;

  final AndrilApiClient client;
  final BackendSession? _session;

  BackendSession get _owner =>
      _session ??
      (throw const HandoffFailure(HandoffIssue.reauthenticationRequired));

  Future<Map<String, Object?>> object(SocialEndpoint endpoint,
          {Object? body, String? id, Map<String, String>? query}) =>
      client.requestSocial(endpoint, _owner, body: body, id: id, query: query);

  Future<List<Object?>> list(SocialEndpoint endpoint,
          {String? id, Map<String, String>? query}) =>
      client.requestSocialList(endpoint, _owner, id: id, query: query);
}
