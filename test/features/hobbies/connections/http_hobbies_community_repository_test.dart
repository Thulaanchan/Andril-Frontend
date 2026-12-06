import 'dart:convert';
import 'dart:typed_data';

import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/features/hobbies/connections/data/repositories/http_hobbies_community_repository.dart';
import 'package:andril_mobile/features/hobbies/connections/domain/entities/hobbies_connection_request.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../shared_core/authentication/foundation_fakes.dart';

const _peerId = '11111111-1111-4111-8111-111111111111';
const _connId = '22222222-2222-4222-8222-222222222222';
const _reqId = '33333333-3333-4333-8333-333333333333';

class _HobbiesSessionSource extends FakeSessionSource
    implements BackendSessionSource {
  _HobbiesSessionSource()
      : super(
          restored: const SessionEvent(
            SessionEventKind.initial,
            subject: 'hobbies-community-subject',
          ),
        );

  @override
  BackendCredential? get backendCredential => BackendCredential(
        'hobbies-community-subject',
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

Future<SessionController> _createAuthorizedHobbiesSession({
  String activeModule = 'hobbies',
}) async {
  final source = _HobbiesSessionSource();
  final controller = SessionController(source);
  await controller.start();
  controller.setModuleAdmission(
    owner: controller.backendSession!,
    module: activeModule,
    authorized: true,
    setActive: true,
  );
  return controller;
}

AppConfig _testConfig() => AppConfig.fromValues(
      environment: 'testing',
      supabaseUrl: 'https://synthetic.supabase.co',
      publicKey: 'sb_publishable_synthetic',
      apiBaseUrl: 'https://api.example.invalid',
    );

void main() {
  group('HttpHobbiesCommunityRepository', () {
    test('reads and updates preferences with revision tracking', () async {
      final session = await _createAuthorizedHobbiesSession();
      final calls = <String>[];
      final api = AndrilApiClient(
        _testConfig(),
        session,
        adapter: _TestAdapter((options) async {
          calls.add('${options.method} ${options.uri.path}');
          return _jsonResponse(200, {
            'interests': ['pottery', 'hiking'],
            'activityStyle': 'group_clubs',
            'isDiscoverableForConnections': true,
            'revision': options.method == 'PUT' ? 2 : 1,
            'updatedAtUtc': '2026-12-01T12:00:00Z',
          });
        }),
      );
      final repo = HttpHobbiesCommunityRepository(
        sessionController: session,
        apiClient: api,
      );

      final initial = await repo.getPreferences();
      expect(initial.interests, ['pottery', 'hiking']);
      expect(initial.revision, 1);

      final saved = await repo.savePreferences(
        interests: const ['pottery', 'hiking'],
        activityStyle: 'group_clubs',
        isDiscoverableForConnections: true,
        expectedRevision: initial.revision,
      );
      expect(saved.revision, 2);
      expect(calls, [
        'GET /api/v1/hobbies/preferences',
        'PUT /api/v1/hobbies/preferences',
      ]);
      api.close();
      session.dispose();
    });

    test('discovers people, lists connections/requests, requests and transitions',
        () async {
      final session = await _createAuthorizedHobbiesSession();
      final calls = <String>[];
      final api = AndrilApiClient(
        _testConfig(),
        session,
        adapter: _TestAdapter((options) async {
          calls.add('${options.method} ${options.uri.path}');
          if (options.uri.path == '/api/v1/hobbies/people') {
            expect(options.uri.queryParameters['q'], 'pottery');
            expect(options.uri.queryParameters['limit'], '10');
            return _jsonResponse(200, {
              'people': [
                {
                  'profileId': _peerId,
                  'displayName': 'Maya',
                  'activityStyle': 'solo',
                  'interests': ['pottery'],
                },
              ],
            });
          }
          if (options.uri.path == '/api/v1/hobbies/connections' &&
              options.method == 'GET') {
            return _jsonResponse(200, {
              'connections': [
                {
                  'id': _connId,
                  'peerProfileId': _peerId,
                  'isRequester': true,
                  'status': 2,
                  'revision': 3,
                  'updatedAtUtc': '2026-12-01T12:00:00Z',
                },
                {
                  'id': _reqId,
                  'peerProfileId': _peerId,
                  'isRequester': false,
                  'status': 1,
                  'revision': 1,
                  'updatedAtUtc': '2026-12-01T12:05:00Z',
                },
              ],
            });
          }
          return _jsonResponse(200, {
            'id': _reqId,
            'peerProfileId': _peerId,
            'isRequester': false,
            'status': 2,
            'revision': 2,
            'updatedAtUtc': '2026-12-01T12:06:00Z',
          });
        }),
      );
      final repo = HttpHobbiesCommunityRepository(
        sessionController: session,
        apiClient: api,
      );

      final people = await repo.discoverPeople(query: 'pottery', limit: 10);
      expect(people, hasLength(1));
      expect(people.single.displayName, 'Maya');

      final snapshot = await repo.listConnections();
      expect(snapshot.connections, hasLength(1));
      expect(snapshot.connections.single.id, _connId);
      expect(snapshot.requests, hasLength(1));
      expect(snapshot.requests.single.id, _reqId);
      expect(
        snapshot.requests.single.direction,
        HobbiesConnectionRequestDirection.incoming,
      );
      expect(snapshot.revisionsByConnectionId[_reqId], 1);

      await repo.requestConnection(_peerId);
      await repo.transitionConnection(
        _reqId,
        action: HobbiesConnectionActionCode.accept,
        expectedRevision: 1,
      );

      expect(calls, [
        'GET /api/v1/hobbies/people',
        'GET /api/v1/hobbies/connections',
        'POST /api/v1/hobbies/connections',
        'POST /api/v1/hobbies/connections/$_reqId/action',
      ]);
      api.close();
      session.dispose();
    });

    test('fails closed when active module is not hobbies', () async {
      final session =
          await _createAuthorizedHobbiesSession(activeModule: 'learning');
      final api = AndrilApiClient(
        _testConfig(),
        session,
        adapter: _TestAdapter((_) async => _jsonResponse(200, {})),
      );
      final repo = HttpHobbiesCommunityRepository(
        sessionController: session,
        apiClient: api,
      );

      await expectLater(
        repo.getPreferences(),
        throwsA(
          isA<HandoffFailure>().having(
            (e) => e.issue,
            'issue',
            HandoffIssue.forbidden,
          ),
        ),
      );
      api.close();
      session.dispose();
    });
  });
}
