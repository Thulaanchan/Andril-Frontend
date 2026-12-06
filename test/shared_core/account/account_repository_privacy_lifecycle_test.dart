import 'dart:convert';
import 'dart:typed_data';

import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/shared_core/account/data/account_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../authentication/foundation_fakes.dart';

const _reqKey = '11111111-1111-4111-8111-111111111111';

class _SessionSource extends FakeSessionSource
    implements BackendSessionSource {
  _SessionSource()
      : super(
          restored: const SessionEvent(
            SessionEventKind.initial,
            subject: 'm2-repo-subject',
          ),
        );

  @override
  BackendCredential? get backendCredential => BackendCredential(
        'm2-repo-subject',
        'controlled.jwt.token',
        emailConfirmed: true,
        expiresAtUtc: DateTime.now().toUtc().add(const Duration(hours: 1)),
      );

  @override
  Future<void> refreshBackendCredential(BackendCredential rejected) async {}
}

class _TestAdapter implements HttpClientAdapter {
  _TestAdapter(this.handler);
  final Future<ResponseBody> Function(RequestOptions) handler;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      handler(options);
}

ResponseBody _jsonResponse(int statusCode, Object body) =>
    ResponseBody.fromBytes(
      Uint8List.fromList(utf8.encode(jsonEncode(body))),
      statusCode,
      headers: const <String, List<String>>{
        'content-type': ['application/json; charset=utf-8'],
      },
    );

AppConfig _testConfig() => AppConfig.fromValues(
      environment: 'testing',
      supabaseUrl: 'https://synthetic.supabase.co',
      publicKey: 'sb_publishable_synthetic',
      apiBaseUrl: 'https://api.example.invalid',
    );

void main() {
  group('AccountRepository privacy & lifecycle', () {
    test('reads/updates privacy settings and transitions lifecycle', () async {
      final session = SessionController(_SessionSource());
      await session.start();
      final api = AndrilApiClient(
        _testConfig(),
        session,
        adapter: _TestAdapter((options) async {
          if (options.uri.path == '/api/v1/account/privacy') {
            return _jsonResponse(200, {
              'accountId': _reqKey,
              'profileDiscoverability': 'friends_only',
              'ghostModeEnabled': true,
              'directMessagingPolicy': 'connections_only',
              'allowFriendRequests': false,
              'showActiveModule': false,
              'createdAtUtc': '2026-12-01T10:00:00Z',
              'updatedAtUtc': '2026-12-01T10:05:00Z',
            });
          }
          return _jsonResponse(200, {
            'state': options.method == 'GET' ? 'active' : 'deactivated',
            'revision': options.method == 'GET' ? 1 : 2,
            'changedAtUtc': '2026-12-01T10:10:00Z',
          });
        }),
      );
      final repo = AccountRepository(api);

      final privacy = await repo.getPrivacySettings(session.backendSession!);
      expect(privacy.ghostModeEnabled, isTrue);

      final updated = await repo.updatePrivacySettings(
        session.backendSession!,
        privacy,
      );
      expect(updated.directMessagingPolicy, 'connections_only');

      final lifecycle = await repo.getLifecycle(session.backendSession!);
      expect(lifecycle.state, 'active');

      final deactivated = await repo.deactivateAccount(
        session.backendSession!,
        requestKey: _reqKey,
        expectedRevision: 1,
      );
      expect(deactivated.state, 'deactivated');
      expect(deactivated.revision, 2);

      api.close();
      session.dispose();
    });
  });
}
