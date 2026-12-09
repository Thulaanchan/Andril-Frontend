import 'dart:convert';
import 'dart:typed_data';

import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../shared_core/authentication/foundation_fakes.dart';

const _reqKey = '11111111-1111-4111-8111-111111111111';

class _M2SessionSource extends FakeSessionSource
    implements BackendSessionSource {
  _M2SessionSource()
      : super(
          restored: const SessionEvent(
            SessionEventKind.initial,
            subject: 'm2-account-subject',
          ),
        );

  @override
  BackendCredential? get backendCredential => BackendCredential(
        'm2-account-subject',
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
  group('AndrilApiClient M2 Account Privacy & Lifecycle', () {
    test('reads and updates account privacy settings', () async {
      final session = SessionController(_M2SessionSource());
      await session.start();
      final calls = <String>[];
      final api = AndrilApiClient(
        _testConfig(),
        session,
        adapter: _TestAdapter((options) async {
          calls.add('${options.method} ${options.uri.path}');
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
        }),
      );

      final current = await api.getAccountPrivacySettings(session.backendSession!);
      expect(current['ghostModeEnabled'], isTrue);

      final updated = await api.updateAccountPrivacySettings(
        session.backendSession!,
        profileDiscoverability: 'friends_only',
        ghostModeEnabled: true,
        directMessagingPolicy: 'connections_only',
        allowFriendRequests: false,
        showActiveModule: false,
      );
      expect(updated['directMessagingPolicy'], 'connections_only');
      expect(calls, [
        'GET /api/v1/account/privacy',
        'PUT /api/v1/account/privacy',
      ]);
      api.close();
      session.dispose();
    });

    test('reads and transitions account lifecycle state', () async {
      final session = SessionController(_M2SessionSource());
      await session.start();
      final calls = <String>[];
      final api = AndrilApiClient(
        _testConfig(),
        session,
        adapter: _TestAdapter((options) async {
          calls.add('${options.method} ${options.uri.path}');
          return _jsonResponse(200, {
            'state': options.method == 'GET' ? 'active' : 'deactivated',
            'revision': options.method == 'GET' ? 1 : 2,
            'changedAtUtc': '2026-12-01T10:10:00Z',
          });
        }),
      );

      final state = await api.getAccountLifecycle(session.backendSession!);
      expect(state['state'], 'active');
      expect(state['revision'], 1);

      final deactivated = await api.transitionAccountLifecycle(
        session.backendSession!,
        operation: 'deactivate',
        requestKey: _reqKey,
        expectedRevision: 1,
      );
      expect(deactivated['state'], 'deactivated');
      expect(deactivated['revision'], 2);
      expect(calls, [
        'GET /api/v1/account/lifecycle',
        'POST /api/v1/account/lifecycle/deactivate',
      ]);
      api.close();
      session.dispose();
    });
  });
}
