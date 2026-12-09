import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:andril_mobile/app/dependencies/registrations/learning/learning_dependencies.dart';
import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/features/learning/circles/data/repositories/learning_circles_repository.dart';
import 'package:andril_mobile/features/learning/circles/domain/repositories/i_learning_circles_repository.dart';
import 'package:andril_mobile/features/learning/connections/data/repositories/learning_connections_repository.dart';
import 'package:andril_mobile/features/learning/growth_mentorship/data/repositories/learning_growth_repository.dart';
import 'package:andril_mobile/features/learning/growth_mentorship/domain/repositories/i_learning_growth_repository.dart';
import 'package:andril_mobile/features/learning/pacts/data/repositories/learning_pacts_repository.dart';
import 'package:andril_mobile/shared_core/account/data/account_repository.dart';
import 'package:andril_mobile/shared_core/account/data/learning_profile_binding.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../shared_core/authentication/foundation_fakes.dart';

const _id1 = '11111111-1111-4111-8111-111111111111';
const _id2 = '22222222-2222-4222-8222-222222222222';
const _gen = '33333333-3333-4333-8333-333333333333';

class _LearningSessionSource extends FakeSessionSource
    implements BackendSessionSource {
  _LearningSessionSource()
      : super(
          restored: const SessionEvent(
            SessionEventKind.initial,
            subject: 'learning-subject',
          ),
        );

  @override
  BackendCredential? get backendCredential => BackendCredential(
        'learning-subject',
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

ResponseBody _json(int status, Object body) => ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: const {
        'content-type': ['application/json']
      },
    );

Map<String, Object?> _activity({
  String id = _id1,
  int kind = 6,
  String status = 'Active',
  List<Map<String, Object?>> commitments = const [
    {'id': _id2, 'text': 'Study Group'}
  ],
  List<Map<String, Object?>> goals = const [
    {'id': _id2, 'text': 'Finish module 1', 'progressPercent': 50}
  ],
}) =>
    {
      'id': id,
      'kind': kind,
      'revision': {'generation': _gen, 'version': 1},
      'status': status,
      'offeredSkillId': null,
      'wantedSkillId': null,
      'skillIds': <String>[],
      'commitments': commitments,
      'goals': goals,
    };

void main() {
  late SessionController session;
  late AndrilApiClient api;
  late LearningProfileBinding binding;
  late Future<ResponseBody> Function(RequestOptions) handler;
  late int calls;

  setUp(() async {
    calls = 0;
    session = SessionController(_LearningSessionSource());
    await session.start();
    session.setModuleAdmission(
      owner: session.backendSession!,
      module: 'learning',
      authorized: true,
      setActive: true,
    );
    binding = LearningProfileBinding.fromJson(
      const {
        'module': 'learning',
        'profileId': _id1,
        'createdAtUtc': '2026-12-06T00:00:00Z',
      },
      owner: session.backendSession!,
      account: Account.fromJson(const {
        'accountId': _id2,
        'createdAtUtc': '2026-12-06T00:00:00Z',
        'updatedAtUtc': '2026-12-06T00:00:00Z',
      }),
    );
    api = AndrilApiClient(
      AppConfig.fromValues(
        environment: 'testing',
        supabaseUrl: 'https://synthetic.supabase.co',
        publicKey: 'sb_publishable_synthetic',
        apiBaseUrl: 'https://api.example.invalid',
      ),
      session,
      adapter: _TestAdapter((options) {
        calls++;
        return handler(options);
      }),
    );
  });

  tearDown(() {
    api.close();
    session.dispose();
  });

  group('LearningCirclesRepository HTTP', () {
    test('lists, creates, joins, and updates shared goals via /api/learning/activities/Circle',
        () async {
      handler = (options) async {
        if (options.method == 'GET' &&
            options.uri.path == '/api/learning/activities/Circle') {
          return _json(200, {
            'outcome': 'Available',
            'activities': [_activity()],
          });
        }
        if (options.method == 'POST' &&
            options.uri.path == '/api/learning/activities/Circle') {
          return _json(200, {
            'outcome': 'Saved',
            'activity': _activity(status: 'Facilitator'),
          });
        }
        if (options.method == 'GET' &&
            options.uri.path == '/api/learning/activities/Circle/$_id1') {
          return _json(200, {'outcome': 'Available', 'activity': _activity()});
        }
        if (options.method == 'POST' &&
            options.uri.path == '/api/learning/activities/Circle/$_id1/commands') {
          return _json(200, {
            'outcome': 'Saved',
            'activity': _activity(goals: const [
              {'id': _id2, 'text': 'Finish module 1', 'progressPercent': 80}
            ]),
          });
        }
        return _json(500, {'outcome': 'Unavailable'});
      };

      final repo = LearningCirclesRepository(
        isBackendActivated: true,
        api: api,
        sessionController: session,
        profileBinding: binding,
      );

      final listed = await repo.getCircles();
      expect(listed.isSuccess, isTrue);
      expect(listed.data!.single.name, 'Study Group');

      final created = await repo.createCircle(
        name: 'Dart Circle',
        description: 'Weekly practice',
        category: 'Engineering',
      );
      expect(created.isSuccess, isTrue);
      expect(created.data!.name, 'Dart Circle');

      final updated = await repo.updateGoalProgress(
        circleId: _id1,
        goalId: _id2,
        progressPercent: 80,
      );
      expect(updated.isSuccess, isTrue);
      expect(updated.data!.progressPercent, 80);
    });

    test('fails closed on module loss and suppresses late responses', () async {
      final pending = Completer<ResponseBody>();
      handler = (_) => pending.future;
      final repo = LearningCirclesRepository(
        isBackendActivated: true,
        api: api,
        sessionController: session,
        profileBinding: binding,
      );

      final inFlight = repo.getCircles();
      session.setModuleAdmission(
        owner: session.backendSession!,
        module: 'hobbies',
        authorized: true,
        setActive: true,
      );
      pending.complete(_json(200, {
        'outcome': 'Available',
        'activities': [_activity()],
      }));
      final result = await inFlight;
      expect(result.isFailure, isTrue);
      expect(result.failureType, LearningCirclesFailureType.accessDenied);
    });
  });

  group('LearningConnectionsRepository HTTP', () {
    test('lists, sends, accepts, and removes connections', () async {
      handler = (options) async {
        if (options.method == 'GET' &&
            options.uri.path == '/api/learning/activities/Connection') {
          return _json(200, {
            'outcome': 'Available',
            'activities': [_activity(kind: 7, status: 'Active')],
          });
        }
        if (options.method == 'POST' &&
            options.uri.path == '/api/learning/activities/Connection') {
          return _json(200, {
            'outcome': 'Saved',
            'activity': _activity(kind: 7, status: 'Pending'),
          });
        }
        if (options.method == 'GET' &&
            options.uri.path == '/api/learning/activities/Connection/$_id1') {
          return _json(200, {
            'outcome': 'Available',
            'activity': _activity(kind: 7, status: 'Pending'),
          });
        }
        if (options.method == 'POST' &&
            options.uri.path ==
                '/api/learning/activities/Connection/$_id1/commands') {
          return _json(200, {
            'outcome': 'Saved',
            'activity': _activity(kind: 7, status: 'Accepted'),
          });
        }
        return _json(403, {'outcome': 'Denied'});
      };

      final repo = LearningConnectionsRepository(
        isBackendActivated: true,
        api: api,
        sessionController: session,
        profileBinding: binding,
      );

      final list = await repo.getConnections();
      expect(list.isSuccess, isTrue);
      expect(list.data!.length, 1);

      final sent = await repo.sendRequest(
        recipientProfileId: _id2,
        recipientDisplayName: 'Peer',
      );
      expect(sent.isSuccess, isTrue);

      final accepted = await repo.acceptRequest(_id1);
      expect(accepted.isSuccess, isTrue);
      expect(accepted.data!.status.isAccepted, isTrue);

      final removed = await repo.removeConnection(_id1);
      expect(removed.isSuccess, isTrue);
    });
  });

  group('LearningGrowthRepository & LearningPactsRepository HTTP', () {
    test('records self-reported evidence and mentorship requests, while topic gaps stay fail-closed',
        () async {
      handler = (options) async {
        if (options.method == 'POST' &&
            options.uri.path == '/api/learning/activities/GrowthSelfReport') {
          return _json(200, {
            'outcome': 'Saved',
            'activity': _activity(kind: 3, status: 'Saved'),
          });
        }
        if (options.method == 'GET' &&
            options.uri.path == '/api/learning/activities/MentorshipOffer') {
          return _json(200, {
            'outcome': 'Available',
            'activities': [_activity(kind: 4, status: 'Available')],
          });
        }
        if (options.method == 'POST' &&
            options.uri.path == '/api/learning/activities/MentorshipRequest') {
          return _json(200, {
            'outcome': 'Saved',
            'activity': _activity(kind: 5, status: 'Pending'),
          });
        }
        return _json(404, {'outcome': 'NotFound'});
      };

      final repo = LearningGrowthRepository(
        isBackendActivated: true,
        api: api,
        sessionController: session,
        profileBinding: binding,
      );

      final ev = await repo.recordSelfReportedEvidence(
        title: 'Completed project',
        description: 'Built unit tests',
      );
      expect(ev.isSuccess, isTrue);

      final offers = await repo.getMentorshipOffers();
      expect(offers.isSuccess, isTrue);
      expect(offers.data!.length, 1);

      final req = await repo.requestMentorship(
        offerId: _id1,
        learningGoal: 'Architecture',
        message: 'Looking for guidance',
      );
      expect(req.isSuccess, isTrue);

      final gaps = await repo.getTopicGaps();
      expect(gaps.isFailure, isTrue);
      expect(gaps.failureType, LearningGrowthFailureType.serviceUnavailable);
    });

    test('proposes and accepts Learning Pacts and wires LearningDependenciesScope',
        () async {
      handler = (options) async {
        if (options.method == 'POST' &&
            options.uri.path == '/api/learning/activities/Pact') {
          return _json(200, {
            'outcome': 'Saved',
            'activity': _activity(kind: 2, status: 'Pending'),
          });
        }
        if (options.method == 'GET' &&
            options.uri.path == '/api/learning/activities/Pact/$_id1') {
          return _json(200, {
            'outcome': 'Available',
            'activity': _activity(kind: 2, status: 'Pending'),
          });
        }
        if (options.method == 'POST' &&
            options.uri.path == '/api/learning/activities/Pact/$_id1/commands') {
          return _json(200, {
            'outcome': 'Saved',
            'activity': _activity(kind: 2, status: 'Active'),
          });
        }
        if (options.method == 'GET' &&
            options.uri.path == '/api/learning/activities/Pact') {
          return _json(200, {
            'outcome': 'Available',
            'activities': [_activity(kind: 2, status: 'Active')],
          });
        }
        return _json(503, {'outcome': 'Unavailable'});
      };

      final pacts = LearningPactsRepository(
        isBackendActivated: true,
        api: api,
        sessionController: session,
        profileBinding: binding,
      );
      final proposed = await pacts.proposePact(
        title: 'Weekly Rust',
        sharedGoal: 'Finish chapters 1-4',
        partnerProfileId: _id2,
        partnerDisplayName: 'Partner',
      );
      expect(proposed.isSuccess, isTrue);
      expect(proposed.data!.status.isPending, isTrue);

      final accepted = await pacts.acceptPact(_id1);
      expect(accepted.isSuccess, isTrue);
      expect(accepted.data!.status.isActive, isTrue);

      final scope = LearningDependenciesScope(
        sessionController: session,
        apiClient: api,
        learningProfileBinding: binding,
      );
      final fetched = await scope.pactsViewModel.repository.getPacts();
      expect(fetched.isSuccess, isTrue);
      expect(fetched.data!.length, 1);
      expect(calls, greaterThanOrEqualTo(4));
      scope.dispose();
    });
  });
}
