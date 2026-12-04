import 'dart:convert';
import 'dart:typed_data';

import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/features/social/discovery/data/social_discovery_repository.dart';
import 'package:andril_mobile/features/social/likes_matches/data/social_relationship_repository.dart';
import 'package:andril_mobile/features/social/likes_matches/presentation/social_relationship_viewmodel.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../shared_core/authentication/foundation_fakes.dart';

const _peer = '01234567-89ab-cdef-0123-456789abcdef';
const _match = '11234567-89ab-cdef-0123-456789abcdef';

class _Source extends FakeSessionSource implements BackendSessionSource {
  _Source()
      : super(restored: const SessionEvent(SessionEventKind.initial,
            subject: 'adult-test-subject'));

  @override
  BackendCredential? get backendCredential => BackendCredential(
        'adult-test-subject', 'controlled.jwt.token', emailConfirmed: true,
        expiresAtUtc: DateTime.now().toUtc().add(const Duration(hours: 1)),
      );

  @override
  Future<void> refreshBackendCredential(BackendCredential rejected) async {}
}

class _Adapter implements HttpClientAdapter {
  _Adapter(this.reply);
  final Future<ResponseBody> Function(RequestOptions) reply;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(RequestOptions options,
          Stream<Uint8List>? requestStream, Future<void>? cancelFuture) =>
      reply(options);
}

ResponseBody _json(int status, Object body) => ResponseBody.fromString(
      jsonEncode(body), status,
      headers: const {'content-type': ['application/json']},
    );

void main() {
  late SessionController session;
  late AndrilApiClient api;
  late SocialRelationshipRepository repository;
  late Future<ResponseBody> Function(RequestOptions) reply;
  late bool allowed;
  late int calls;

  setUp(() async {
    allowed = true;
    calls = 0;
    session = SessionController(_Source());
    await session.start();
    session.setModuleAdmission(
      owner: session.backendSession!,
      module: 'social',
      authorized: true,
      setActive: true,
    );
    api = AndrilApiClient(
      AppConfig.fromValues(
        environment: 'testing',
        supabaseUrl: 'https://synthetic.supabase.co',
        publicKey: 'sb_publishable_synthetic',
        apiBaseUrl: 'https://api.example.invalid',
      ),
      session,
      adapter: _Adapter((options) {
        calls++;
        return reply(options);
      }),
    );
    repository = SocialRelationshipRepository(
      isBackendActivated: true,
      api: api,
      sessionController: session,
      isAuthorized: () => allowed,
    );
  });

  tearDown(() {
    api.close();
    session.dispose();
  });

  test('status reads authoritative match evidence without a local timestamp',
      () async {
    reply = (options) async {
      expect(options.method, 'GET');
      expect(options.uri.path, '/api/v1/social/relationships/$_peer/status');
      expect(options.uri.queryParameters, isEmpty);
      expect(options.headers['Authorization'], 'Bearer controlled.jwt.token');
      return _json(200, {
        'hasActiveMatch': true,
        'matchId': _match,
        'matchedAtUtc': '2026-12-01T12:00:00Z',
      });
    };
    final result = await repository.getRelationshipStatus(targetProfileId: _peer);
    expect(result.isSuccess, isTrue);
    expect(result.data!.hasActiveMatch, isTrue);
    expect(result.data!.matchId, _match);
    expect(result.data!.matchedAtUtc, DateTime.utc(2026, 12, 1, 12));
  });

  test('inactive status cannot reveal a match id or timestamp', () async {
    reply = (_) async => _json(200, {
          'hasActiveMatch': false,
          'matchId': null,
          'matchedAtUtc': null,
        });
    final result = await repository.getRelationshipStatus(targetProfileId: _peer);
    expect(result.isSuccess, isTrue);
    expect(result.data!.hasActiveMatch, isFalse);
    expect(result.data!.matchId, isNull);
    reply = (_) async => _json(200, {
          'hasActiveMatch': false,
          'matchId': _match,
          'matchedAtUtc': null,
        });
    expect((await repository.getRelationshipStatus(targetProfileId: _peer))
        .failureType, DiscoveryFailureType.unknown);
    reply = (_) async => _json(200, {
          'hasActiveMatch': true,
          'matchId': _match,
          'matchedAtUtc': null,
        });
    expect((await repository.getRelationshipStatus(targetProfileId: _peer))
        .failureType, DiscoveryFailureType.unknown);
  });

  test('access denial and invalid route IDs never dispatch', () async {
    allowed = false;
    expect((await repository.getRelationshipStatus(targetProfileId: _peer))
        .failureType, DiscoveryFailureType.unauthorized);
    allowed = true;
    expect((await repository.revokeMatch(targetProfileId: '../invalid'))
        .failureType, DiscoveryFailureType.badRequest);
    session.setActiveModule('learning');
    expect((await repository.revokeMatch(targetProfileId: _peer))
        .failureType, DiscoveryFailureType.unauthorized);
    expect(calls, 0);
  });

  test('admission loss rejects in-flight relationship evidence', () async {
    reply = (_) async {
      session.clearModuleAdmission('social');
      return _json(200, {
        'hasActiveMatch': true,
        'matchId': _match,
        'matchedAtUtc': '2026-12-01T12:00:00Z',
      });
    };
    expect((await repository.getRelationshipStatus(targetProfileId: _peer))
        .failureType, DiscoveryFailureType.unauthorized);
  });

  test('unmatch uses the explicit POST and accepts committed no-op', () async {
    reply = (options) async {
      expect(options.method, 'POST');
      expect(options.uri.path, '/api/v1/social/relationships/$_peer/revoke');
      expect(options.data, isNull);
      return _json(200, {'success': true, 'matchRevoked': false});
    };
    final result = await repository.revokeMatch(targetProfileId: _peer);
    expect(result.isSuccess, isTrue);
    expect(result.data!.success, isTrue);
    expect(result.data!.matchRevoked, isFalse);
    expect(calls, 1);
  });

  test('relationship response uses confidential authenticated interest', () async {
    reply = (options) async {
      expect(options.method, 'POST');
      expect(options.uri.path, '/api/v1/social/relationships/interest');
      expect(jsonDecode(options.data as String), {
        'targetProfileId': _peer,
        'isPositive': true,
      });
      return _json(200, {
        'success': true,
        'matchCreated': false,
        'matchId': null,
        'visibleState': 'PendingUnilateral',
      });
    };
    final result = await repository.recordInterest(
      targetProfileId: _peer,
      isPositive: true,
    );
    expect(result.isSuccess, isTrue);
    expect(result.data!.matchCreated, isFalse);
    expect(calls, 1);
  });

  test('relationship interest denies stale admission and never replays', () async {
    reply = (_) async {
      session.clearModuleAdmission('social');
      return _json(200, {
        'success': true,
        'matchCreated': false,
        'matchId': null,
        'visibleState': 'Passed',
      });
    };
    final result = await repository.recordInterest(
      targetProfileId: _peer,
      isPositive: false,
    );
    expect(result.failureType, DiscoveryFailureType.unauthorized);
    expect(calls, 1);
  });

  test('sent likes reads only minimal authorized fields and opaque cursor',
      () async {
    final cursor = List.filled(34, 'a').join();
    reply = (options) async {
      expect(options.method, 'GET');
      expect(options.uri.path, '/api/v1/social/relationships/sent-likes');
      expect(options.uri.queryParameters, {'limit': '1', 'cursor': cursor});
      expect(options.headers['Authorization'], 'Bearer controlled.jwt.token');
      return _json(200, {
        'items': [
          {
            'profileId': _peer,
            'displayName': 'Peer',
            'likedAtUtc': '2026-12-01T12:00:00Z',
            'accountId': 'not-for-client',
          },
        ],
        'nextCursor': null,
      });
    };
    final result = await repository.getSentLikesPage(limit: 1, cursor: cursor);
    expect(result.isSuccess, isTrue);
    expect(result.data!.items.single.profileId, _peer);
    expect(result.data!.items.single.displayName, 'Peer');
    expect(result.data!.items.single.matchId, isNull);
    expect(result.data!.nextCursor, isNull);
  });

  test('mutual connection requires authoritative match and UTC timestamp',
      () async {
    reply = (options) async {
      expect(options.uri.path, '/api/v1/social/relationships/mutual-connections');
      return _json(200, {
        'items': [
          {
            'profileId': _peer,
            'displayName': 'Peer',
            'matchId': _match,
            'matchedAtUtc': '2026-12-01T12:00:00Z',
          },
        ],
        'nextCursor': null,
      });
    };
    final result = await repository.getMutualConnectionsPage();
    expect(result.isSuccess, isTrue);
    expect(result.data!.items.single.matchId, _match);
    expect(result.data!.items.single.recordedAtUtc, DateTime.utc(2026, 12, 1, 12));
    reply = (_) async => _json(200, {
      'items': [
        {'profileId': _peer, 'displayName': 'Peer', 'matchId': _match},
      ],
      'nextCursor': null,
    });
    expect((await repository.getMutualConnectionsPage()).failureType,
        DiscoveryFailureType.unknown);
  });

  test('received likes use their own minimal authorized projection and cursor', () async {
    final cursor = List.filled(34, 'r').join();
    reply = (options) async {
      expect(options.method, 'GET');
      expect(options.uri.path, '/api/v1/social/relationships/received-likes');
      expect(options.uri.queryParameters, {'limit': '1', 'cursor': cursor});
      expect(options.headers['Authorization'], 'Bearer controlled.jwt.token');
      return _json(200, {
        'items': [
          {'profileId': _peer, 'displayName': 'Disclosed peer',
            'likedAtUtc': '2026-12-01T12:00:00Z'},
        ],
        'nextCursor': null,
      });
    };
    final page = await repository.getReceivedLikesPage(limit: 1, cursor: cursor);
    expect(page.isSuccess, isTrue);
    expect(page.data!.items.single.displayName, 'Disclosed peer');
    expect(page.data!.items.single.matchId, isNull);
    reply = (_) async => _json(200, {
      'items': [
        {'profileId': _peer, 'displayName': 'Unexpected',
          'likedAtUtc': '2026-12-01T12:00:00Z', 'age': 25},
      ],
      'nextCursor': null,
    });
    expect((await repository.getReceivedLikesPage()).failureType,
        DiscoveryFailureType.unknown);
  });

  test('received minimal decision is confidential, single-write and server refreshed', () async {
    final vm = SocialRelationshipViewModel(
      repository: repository, sessionController: session, isSocialOptedIn: true,
    );
    addTearDown(vm.dispose);
    var writes = 0;
    reply = (options) async {
      if (options.method == 'POST') {
        writes++;
        expect(options.uri.path, '/api/v1/social/relationships/interest');
        expect(jsonDecode(options.data as String), {
          'targetProfileId': _peer, 'isPositive': true,
        });
        return _json(200, {'success': true, 'matchCreated': true,
          'matchId': _match, 'visibleState': 'Matched'});
      }
      expect(options.uri.path, '/api/v1/social/relationships/received-likes');
      return _json(200, {
        'items': writes == 0 ? [
          {'profileId': _peer, 'displayName': 'Disclosed peer',
            'likedAtUtc': '2026-12-01T12:00:00Z'},
        ] : [],
        'nextCursor': null,
      });
    };
    await vm.loadReceivedLikes();
    expect(vm.receivedMinimalEntries.single.profileId, _peer);
    expect(vm.minimalEntries(mutual: false), isEmpty);
    expect(vm.receivedLikes, isEmpty);
    expect(await vm.respondToReceivedMinimal(
      targetProfileId: _peer, isPositive: true,
    ), isTrue);
    expect(writes, 1);
    expect(vm.receivedMinimalEntries, isEmpty);
    expect(vm.connections, isEmpty);
    expect(await vm.respondToReceivedMinimal(
      targetProfileId: _peer, isPositive: true,
    ), isFalse);
    expect(writes, 1);
  });

  test('received likes discard response after Social scope loss', () async {
    reply = (_) async {
      session.clearModuleAdmission('social');
      return _json(200, {'items': [], 'nextCursor': null});
    };
    expect((await repository.getReceivedLikesPage()).failureType,
        DiscoveryFailureType.unauthorized);
  });

  test('relationship pages reject malformed pagination without dispatch', () async {
    expect((await repository.getSentLikesPage(limit: 51)).failureType,
        DiscoveryFailureType.badRequest);
    expect((await repository.getSentLikesPage(cursor: 'bad')).failureType,
        DiscoveryFailureType.badRequest);
    expect(calls, 0);
  });

  test('relationship pages discard data after Social admission loss', () async {
    reply = (_) async {
      session.clearModuleAdmission('social');
      return _json(200, {'items': [], 'nextCursor': null});
    };
    expect((await repository.getMutualConnectionsPage()).failureType,
        DiscoveryFailureType.unauthorized);
  });

  test('viewmodel loads minimal sent cards and advances the opaque cursor',
      () async {
    final cursor = List.filled(34, 'b').join();
    final vm = SocialRelationshipViewModel(
      repository: repository,
      sessionController: session,
      isSocialOptedIn: true,
    );
    addTearDown(vm.dispose);
    reply = (options) async {
      final next = options.uri.queryParameters['cursor'];
      if (next != null) expect(next, cursor);
      return _json(200, {
        'items': [
          {
            'profileId': _peer,
            'displayName': next == null ? 'First page' : 'Next page',
            'likedAtUtc': '2026-12-01T12:00:00Z',
          },
        ],
        'nextCursor': next == null ? cursor : null,
      });
    };
    await vm.loadSentLikes();
    expect(vm.minimalEntries(mutual: false).single.displayName, 'First page');
    expect(vm.sentLikes, isEmpty);
    expect(vm.hasNextMinimalPage(mutual: false), isTrue);
    await vm.loadMinimalList(mutual: false, next: true);
    expect(vm.minimalEntries(mutual: false).single.displayName, 'Next page');
    expect(vm.hasNextMinimalPage(mutual: false), isFalse);
    session.clearModuleAdmission('social');
    expect(vm.minimalEntries(mutual: false), isEmpty);
  });

  test('viewmodel removes only committed unmatch from minimal connections',
      () async {
    final vm = SocialRelationshipViewModel(
      repository: repository,
      sessionController: session,
      isSocialOptedIn: true,
    );
    addTearDown(vm.dispose);
    reply = (_) async => _json(200, {
      'items': [
        {
          'profileId': _peer,
          'displayName': 'Peer',
          'matchId': _match,
          'matchedAtUtc': '2026-12-01T12:00:00Z',
        },
      ],
      'nextCursor': null,
    });
    await vm.loadConnections();
    expect(vm.minimalEntries(mutual: true).single.matchId, _match);
    expect(vm.connections, isEmpty);
    reply = (_) async => _json(200, {'success': true, 'matchRevoked': true});
    expect(await vm.revokeConnection(targetProfileId: _peer), isTrue);
    expect(vm.minimalEntries(mutual: true), isEmpty);
  });

  test('failed or malformed unmatch is never treated as success or replayed',
      () async {
    reply = (_) async => _json(200, {'success': false, 'matchRevoked': false});
    expect((await repository.revokeMatch(targetProfileId: _peer)).isFailure,
        isTrue);
    reply = (_) async => _json(401, {'status': 401});
    expect((await repository.revokeMatch(targetProfileId: _peer)).failureType,
        DiscoveryFailureType.unauthorized);
    expect(calls, 2);
  });
}
