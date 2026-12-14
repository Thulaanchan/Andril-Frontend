import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:andril_mobile/app/andril_app.dart';
import 'package:andril_mobile/core/widgets/feedback/andril_access_denied_view.dart';
import 'package:andril_mobile/app/router/learning_router.dart';
import 'package:andril_mobile/features/learning/home/screens/learning_home_container.dart';
import 'package:andril_mobile/features/learning/discovery/presentation/screens/learning_partner_explorer_screen.dart';
import 'package:go_router/go_router.dart';
import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/features/learning/profile/screens/learning_welcome_screen.dart';
import 'package:flutter/widgets.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/shared_core/account/account_handoff_controller.dart';
import 'package:andril_mobile/shared_core/account/data/account_repository.dart';
import 'package:andril_mobile/shared_core/onboarding/domain/onboarding_status_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'foundation_fakes.dart';

const _account = {
  'accountId': '10213243-5465-7687-98a9-bacbdcedfe0f',
  'createdAtUtc': '2026-11-22T03:00:00+00:00',
  'updatedAtUtc': '2026-11-22T03:00:00+00:00',
};
const _progress = {
  'identityVerified': true,
  'accountInitialized': true,
  'demographicsComplete': true,
  'currentPoliciesAccepted': true,
  'starterModuleSelected': true,
  'privateProfileComplete': true,
};
const _status = {
  'nextStep': 'profile_setup',
  'progress': _progress,
  'selectedModule': 'social',
  'blockingDependency': null,
  'onboardingComplete': true,
  'moduleHomeAuthorized': false,
};
const _originalToken = 'fake.a.original';
const _rotatedToken = 'fake.a.rotated';

AppConfig _config([String origin = 'https://andril.invalid:8443/']) =>
    AppConfig.fromValues(
      environment: 'development',
      supabaseUrl: 'https://synthetic.supabase.co',
      publicKey: 'sb_publishable_synthetic',
      apiBaseUrl: origin,
    );

ResponseBody _response(
  int status,
  Object? payload, {
  String type = 'application/json',
  Map<String, List<String>> extra = const {},
}) => ResponseBody.fromString(
  payload == null ? '' : jsonEncode(payload),
  status,
  headers: {
    'content-type': [type],
    ...extra,
  },
);

ResponseBody _problem(int status, String title) => _response(status, {
  'status': status,
  'title': title,
}, type: 'application/problem+json');
ResponseBody _missing() => _problem(404, 'Account not initialized');

class _Source extends FakeSessionSource implements BackendSessionSource {
  _Source({bool recovery = false})
    : super(
        restored: const SessionEvent(SessionEventKind.initial, subject: 'A'),
      ) {
    restoredRecovery = recovery;
  }

  @override
  BackendCredential? backendCredential = const BackendCredential(
    'A',
    _originalToken,
    emailConfirmed: true,
  );
  int refreshes = 0;
  Future<void> Function()? rotate;

  @override
  Future<void> refreshBackendCredential(BackendCredential rejected) async {
    refreshes++;
    await rotate?.call();
  }

  void token(String value, {bool notify = true}) {
    backendCredential = BackendCredential('A', value, emailConfirmed: true);
    if (notify)
      signals.add(const SessionEvent(SessionEventKind.refreshed, subject: 'A'));
  }

  void logout() {
    backendCredential = null;
    signals.add(const SessionEvent(SessionEventKind.signedOut));
  }

  void switchToB() {
    backendCredential = const BackendCredential(
      'B',
      'fake.b.token',
      emailConfirmed: true,
    );
    signals.add(const SessionEvent(SessionEventKind.signedIn, subject: 'B'));
  }
}

class _Transport implements HttpClientAdapter {
  final calls = <RequestOptions>[];
  final dispatchFailures = <String>[];
  late FutureOr<ResponseBody> Function(RequestOptions) reply;
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls.add(options);
    try {
      expectSync(options.uri.origin, 'https://andril.invalid:8443');
      expectSync(options.uri.query, isEmpty);
      expectSync(options.data, isNull);
      expectSync(requestStream, isNull);
      expectSync(options.followRedirects, isFalse);
      expectSync(options.maxRedirects, 0);
      return await reply(options);
    } catch (error) {
      dispatchFailures.add(error.toString());
      rethrow;
    }
  }

  @override
  void close({bool force = false}) {}
}

Future<
  ({
    _Source source,
    SessionController session,
    AndrilApiClient api,
    _Transport http,
  })
>
_setup({bool recovery = false}) async {
  final source = _Source(recovery: recovery);
  final session = SessionController(source);
  final http = _Transport();
  final api = AndrilApiClient(_config(), session, adapter: http);
  await session.start();
  addTearDown(() async {
    api.close();
    session.dispose();
    await source.signals.close();
  });
  return (source: source, session: session, api: api, http: http);
}

TypeMatcher<HandoffFailure> _issue(HandoffIssue issue) =>
    isA<HandoffFailure>().having((e) => e.issue, 'issue', issue);

void main() {
  test(
    'scope disposal cancels child clearers during the same clear pass',
    () async {
      final f = await _setup();
      late void Function() unregisterChild;
      var childCalled = false;
      f.session.registerPrivateStateClearer(() => unregisterChild());
      unregisterChild = f.session.registerPrivateStateClearer(() {
        childCalled = true;
        throw StateError('disposed child must not be notified');
      });
      f.source.logout();
      await flushSessionWork();
      expect(childCalled, isFalse);
      expect(f.session.phase, SessionPhase.signedOut);
      expect(f.session.backendSession, isNull);
    },
  );
  test(
    'explicitly expired backend credentials never reach transport',
    () async {
      final f = await _setup();
      f.source.backendCredential = BackendCredential(
        'A',
        _originalToken,
        emailConfirmed: true,
        expiresAtUtc: DateTime.utc(2000),
      );
      f.http.reply = (_) => throw StateError('expired request dispatched');
      await expectLater(
        f.api.request(AccountEndpoint.me, f.session.backendSession!),
        throwsA(_issue(HandoffIssue.reauthenticationRequired)),
      );
      expect(f.http.calls, isEmpty);
    },
  );

  final learningStatus = {
    ..._status,
    'selectedModule': 'learning',
    'blockingDependency': 'approved_profile_contract',
    'onboardingComplete': false,
  };
  const learningProfile = {
    'profileId': 'e0213243-5465-7687-98a9-bacbdcedfe0f',
    'module': 'learning',
    'createdAtUtc': '2026-11-22T03:00:00+00:00',
  };

  const homeResult = {
    'state': 1,
    'home': {
      'revision': 'server-owned-home-revision',
      'skills': [
        {
          'id': 'a0213243-5465-7687-98a9-bacbdcedfe0f',
          'skillId': 'b0213243-5465-7687-98a9-bacbdcedfe0f',
          'kind': 2,
        },
      ],
      'goals': [
        {
          'id': 'c0213243-5465-7687-98a9-bacbdcedfe0f',
          'text': 'Owner private goal',
        },
      ],
    },
  };

  test(
    'persisted Home read is fresh per use and revocation clears released data',
    () async {
      final f = await _setup();
      var allowed = true;
      f.http.reply = (r) => switch (r.uri.path) {
        '/api/v1/account/me' => _response(200, _account),
        '/api/v1/onboarding/status' => _response(200, learningStatus),
        '/api/v1/account/profiles/learning' => _response(200, learningProfile),
        '/api/learning/home' =>
          allowed
              ? _response(200, homeResult)
              : _problem(403, 'Learning Home unavailable.'),
        _ => throw StateError('unexpected endpoint'),
      };
      final handoff = AccountHandoffController(f.session, f.api);
      addTearDown(handoff.dispose);
      await handoff.retry();
      final profile = handoff.learningProfile!;
      expect(handoff.learningHome?.goals, ['Owner private goal']);
      expect(
        handoff.learningHome.toString(),
        isNot(contains('Owner private goal')),
      );
      expect(f.session.moduleHomeAuthorized, isFalse);
      allowed = false;
      expect(await handoff.authorizeLearningHome(profile), isFalse);
      expect(handoff.learningHome, isNull);
      expect(handoff.learningHomeFailure?.issue, HandoffIssue.forbidden);
      expect(
        f.http.calls.where((r) => r.uri.path == '/api/learning/home'),
        hasLength(2),
      );
    },
  );

  for (final code in [401, 403, 404, 503]) {
    test(
      'Home HTTP $code never grants admission or hides availability failure',
      () async {
        final f = await _setup();
        f.http.reply = (r) => switch (r.uri.path) {
          '/api/v1/account/me' => _response(200, _account),
          '/api/v1/onboarding/status' => _response(200, learningStatus),
          '/api/v1/account/profiles/learning' => _response(
            200,
            learningProfile,
          ),
          '/api/learning/home' => _response(code, null),
          _ => throw StateError('unexpected endpoint'),
        };
        final handoff = AccountHandoffController(f.session, f.api);
        addTearDown(handoff.dispose);
        await handoff.retry();
        expect(handoff.learningHome, isNull);
        expect(handoff.learningHomeFailure, isNotNull);
        expect(
          handoff.learningProfile?.profileId,
          learningProfile['profileId'],
        );
        expect(f.session.moduleHomeAuthorized, isFalse);
      },
    );
  }

  for (final invalid in <Map<String, Object?>>[
    {'state': 2, 'home': homeResult['home']},
    {'state': 3, 'home': homeResult['home']},
    {'state': 1, 'home': null},
    {
      'state': 1,
      'home': {'revision': '', 'skills': [], 'goals': []},
    },
  ]) {
    test(
      'invalid or non-Available Home payload grants no access: $invalid',
      () async {
        final f = await _setup();
        f.http.reply = (r) => _response(200, switch (r.uri.path) {
          '/api/v1/account/me' => _account,
          '/api/v1/onboarding/status' => learningStatus,
          '/api/v1/account/profiles/learning' => learningProfile,
          '/api/learning/home' => invalid,
          _ => throw StateError('unexpected endpoint'),
        });
        final handoff = AccountHandoffController(f.session, f.api);
        addTearDown(handoff.dispose);
        await handoff.retry();
        expect(handoff.learningHome, isNull);
        expect(
          handoff.learningHomeFailure?.issue,
          HandoffIssue.invalidResponse,
        );
      },
    );
  }

  test('late Home response cannot survive logout', () async {
    final f = await _setup();
    final entered = Completer<void>();
    final response = Completer<ResponseBody>();
    f.http.reply = (r) {
      if (r.uri.path.endsWith('/me')) return _response(200, _account);
      if (r.uri.path.endsWith('/status')) return _response(200, learningStatus);
      if (r.uri.path.endsWith('/learning'))
        return _response(200, learningProfile);
      expect(r.uri.path, '/api/learning/home');
      entered.complete();
      return response.future;
    };
    final handoff = AccountHandoffController(f.session, f.api);
    addTearDown(handoff.dispose);
    final work = handoff.retry();
    await entered.future;
    f.source.logout();
    await flushSessionWork();
    response.complete(_response(200, homeResult));
    await work;
    expect(handoff.learningHome, isNull);
    expect(handoff.learningProfile, isNull);
    expect(handoff.account, isNull);
  });

  test(
    'credential expiry invalidates the canonical session and private state',
    () async {
      final f = await _setup();
      final expired = Completer<void>();
      var cleared = false;
      f.session.registerPrivateStateClearer(() => cleared = true);
      f.session.addListener(() {
        if (f.session.phase == SessionPhase.unavailable && !expired.isCompleted)
          expired.complete();
      });
      f.source.backendCredential = BackendCredential(
        'A',
        _originalToken,
        emailConfirmed: true,
        expiresAtUtc: DateTime.now().toUtc().add(
          const Duration(milliseconds: 100),
        ),
      );
      f.source.signals.add(
        const SessionEvent(SessionEventKind.refreshed, subject: 'A'),
      );
      await expired.future.timeout(const Duration(seconds: 2));
      expect(cleared, isTrue);
      expect(f.session.backendSession, isNull);
      expect(f.session.subject, isNull);
    },
  );

  testWidgets(
    'production composition consumes persisted Home without granting unrelated capabilities',
    (tester) async {
      final source = _Source();
      source.backendCredential = BackendCredential(
        'A',
        _originalToken,
        emailConfirmed: true,
        expiresAtUtc: DateTime.now().toUtc().add(const Duration(hours: 1)),
      );
      final session = SessionController(source);
      final http = _Transport();
      Completer<ResponseBody>? revalidation;
      http.reply = (r) => switch (r.uri.path) {
        '/api/v1/account/me' => _response(200, _account),
        '/api/v1/onboarding/status' => _response(200, learningStatus),
        '/api/v1/account/profiles/learning' => _response(200, {
          ...learningProfile,
          'displayName': 'Verified Learner',
        }),
        '/api/learning/home' =>
          revalidation?.future ?? _response(200, homeResult),
        '/api/v1/learning/setup' => _response(503, null),
        '/api/v1/account/profiles/learning/photos/current' => _response(
          503,
          null,
        ),
        _ => throw StateError('unexpected endpoint'),
      };
      AccountHandoffController? handoff;
      await tester.pumpWidget(
        AndrilApp(
          unauthenticatedHome: const Text('original onboarding'),
          initialize: () async {
            await session.start();
            return session;
          },
          createHandoff: (s, {AppConfig? config}) => handoff = AccountHandoffController(
            s,
            AndrilApiClient(_config(), s, adapter: http),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(session.moduleHomeAuthorized, isFalse);
      expect(handoff?.status?.onboardingComplete, isFalse);
      expect(find.byType(LearningHomeContainer), findsOneWidget);
      expect(find.text('Owner private goal'), findsOneWidget);
      final router = GoRouter.of(
        tester.element(find.byType(LearningHomeContainer)),
      );
      router.go('/learning/discovery');
      // Async server authorization need not schedule a Flutter frame immediately.
      for (
        var i = 0;
        i < 10 &&
            router.routerDelegate.currentConfiguration.uri.path !=
                '/learning/discovery';
        i++
      ) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.pumpAndSettle();
      expect(
        find.byType(LearningPartnerExplorerScreen),
        findsOneWidget,
        reason:
            'effective=${router.routerDelegate.currentConfiguration.uri} '
            'home=${handoff?.learningHome != null} failure=${handoff?.learningHomeFailure} '
            'status=${handoff?.learningHomeFailure?.statusCode} '
            'onboarding=${find.text("original onboarding").evaluate().length} '
            'requests=${http.calls.map((r) => r.uri.path).toList()} '
            'transportFailures=${http.dispatchFailures}',
      );
      // A Home read never grants capability to send/join or access other modules.
      expect(session.moduleHomeAuthorized, isFalse);
      router.go('/learning/classrooms/hub');
      await tester.pumpAndSettle();
      expect(find.byType(AndrilAccessDeniedView), findsOneWidget);
      router.go('/learning/home');
      await tester.pumpAndSettle();
      expect(find.byType(LearningHomeContainer), findsOneWidget);
      revalidation = Completer<ResponseBody>();
      router.go('/learning/discovery');
      await tester.pump();
      expect(
        router.routerDelegate.currentConfiguration.uri.path,
        '/learning/home',
      );
      expect(find.byType(LearningPartnerExplorerScreen), findsNothing);
      expect(session.moduleHomeAuthorized, isFalse);
      revalidation.complete(_problem(403, 'Learning Home unavailable.'));
      await tester.pumpAndSettle();
      expect(find.byType(AndrilAccessDeniedView), findsOneWidget);
      expect(find.text('Owner private goal'), findsNothing);
      expect(handoff?.learningHome, isNull);
      source.logout();
      await tester.pumpAndSettle();
      expect(find.text('original onboarding'), findsOneWidget);
      expect(find.text('Owner private goal'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await source.signals.close();
    },
  );

  for (final complete in [false, true]) {
    testWidgets(
      'default bootstrap preserves onboarding when Home is unavailable with completion=$complete',
      (tester) async {
        final source = _Source();
        source.backendCredential = BackendCredential(
          'A',
          _originalToken,
          emailConfirmed: true,
          expiresAtUtc: DateTime.now().toUtc().add(const Duration(hours: 1)),
        );
        final session = SessionController(source);
        final http = _Transport();
        http.reply = (r) => _response(200, switch (r.uri.path) {
          '/api/v1/account/me' => _account,
          '/api/v1/onboarding/status' => {
            ...learningStatus,
            'onboardingComplete': complete,
          },
          '/api/v1/account/profiles/learning' => learningProfile,
          '/api/learning/home' => null,
          _ => throw StateError('unexpected endpoint'),
        });
        AccountHandoffController? handoff;
        await tester.pumpWidget(
          AndrilApp(
            unauthenticatedHome: const Text('original onboarding'),
            initialize: () async {
              await session.start();
              return session;
            },
            createHandoff: (s, {AppConfig? config}) => handoff = AccountHandoffController(
              s,
              AndrilApiClient(_config(), s, adapter: http),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          handoff?.learningProfile?.profileId,
          learningProfile['profileId'],
        );
        expect(session.moduleHomeAuthorized, isFalse);
        expect(find.text('Learning Home'), findsNothing);
        expect(find.text('original onboarding'), findsOneWidget);
        source.logout();
        await tester.pumpAndSettle();
        expect(handoff?.learningProfile, isNull);
        expect(find.text('original onboarding'), findsOneWidget);
        expect(find.text('Access Restricted'), findsNothing);
        await tester.pumpWidget(const SizedBox());
        await source.signals.close();
      },
    );
  }

  test('binds backend Learning identity to account and session without Home admission', () async {
    final f = await _setup();
    f.http.reply = (r) => switch (r.uri.path) {
      '/api/v1/account/me' => _response(200, _account),
      '/api/v1/onboarding/status' => _response(200, learningStatus),
      '/api/v1/account/profiles/learning' => _response(200, {
        ...learningProfile,
        'isActivated': true,
      }),
      '/api/learning/home' => _response(503, null),
      _ => throw StateError('unexpected endpoint'),
    };
    final handoff = AccountHandoffController(f.session, f.api);
    addTearDown(handoff.dispose);
    await handoff.retry();
    expect(handoff.learningProfile?.profileId, learningProfile['profileId']);
    expect(handoff.learningProfile?.accountId, _account['accountId']);
    expect(handoff.learningProfile?.accountId, isNot(f.session.subject));
    expect(handoff.learningProfile?.owner, f.session.backendSession);
    expect(handoff.learningProfileFailure, isNull);
    expect(f.session.moduleHomeAuthorized, isFalse);
    expect(handoff.status?.moduleHomeAuthorized, isFalse);
    expect(f.http.calls.map((r) => r.method), everyElement('GET'));
    expect(f.http.calls.last.uri.path, '/api/learning/home');
  });

  for (final patch in <Map<String, Object?>>[
    {'profileId': null},
    {'profileId': 'lp_A'},
    {'profileId': '00000000-0000-0000-0000-000000000000'},
    {'module': 'hobbies'},
    {'module': 'social'},
    {'createdAtUtc': 'not-a-date'},
  ]) {
    test(
      'rejects invalid or foreign-module Learning identity $patch',
      () async {
        final f = await _setup();
        f.http.reply = (r) => _response(200, switch (r.uri.path) {
          '/api/v1/account/me' => _account,
          '/api/v1/onboarding/status' => learningStatus,
          '/api/v1/account/profiles/learning' => {...learningProfile, ...patch},
          _ => throw StateError('unexpected endpoint'),
        });
        final handoff = AccountHandoffController(f.session, f.api);
        addTearDown(handoff.dispose);
        await handoff.retry();
        expect(handoff.account?.accountId, _account['accountId']);
        expect(handoff.learningProfile, isNull);
        expect(
          handoff.learningProfileFailure?.issue,
          HandoffIssue.invalidResponse,
        );
        expect(f.session.moduleHomeAuthorized, isFalse);
      },
    );
  }

  test(
    'logout rejects a late Learning profile and clears account ownership',
    () async {
      final f = await _setup();
      final pending = Completer<ResponseBody>();
      final entered = Completer<void>();
      f.http.reply = (r) {
        if (r.uri.path.endsWith('/me')) return _response(200, _account);
        if (r.uri.path.endsWith('/status'))
          return _response(200, learningStatus);
        expect(r.uri.path, '/api/v1/account/profiles/learning');
        entered.complete();
        return pending.future;
      };
      final handoff = AccountHandoffController(f.session, f.api);
      addTearDown(handoff.dispose);
      final work = handoff.retry();
      await entered.future;
      f.source.logout();
      await Future<void>.delayed(Duration.zero);
      pending.complete(_response(200, learningProfile));
      await work;
      expect(handoff.account, isNull);
      expect(handoff.status, isNull);
      expect(handoff.learningProfile, isNull);
      expect(handoff.learningProfileFailure, isNull);
      expect(f.session.backendSession, isNull);
    },
  );

  test(
    'profile denial preserves account handoff but clears the prior binding',
    () async {
      final f = await _setup();
      var deny = false;
      f.http.reply = (r) => switch (r.uri.path) {
        '/api/v1/account/me' => _response(200, _account),
        '/api/v1/onboarding/status' => _response(200, learningStatus),
        '/api/v1/account/profiles/learning' =>
          deny ? _problem(403, 'Forbidden') : _response(200, learningProfile),
        _ => throw StateError('unexpected endpoint'),
      };
      final handoff = AccountHandoffController(f.session, f.api);
      addTearDown(handoff.dispose);
      await handoff.retry();
      expect(handoff.learningProfile, isNotNull);
      deny = true;
      await handoff.retry();
      expect(handoff.learningProfile, isNull);
      expect(handoff.learningProfileFailure?.issue, HandoffIssue.forbidden);
      expect(handoff.account?.accountId, _account['accountId']);
      expect(f.session.moduleHomeAuthorized, isFalse);
    },
  );

  test(
    'sends only the token current at dispatch and parses authoritative account',
    () async {
      final f = await _setup();
      final bound = f.session.backendSession!;
      f.source.token(_rotatedToken, notify: false);
      f.http.reply = (_) => _response(200, _account);
      final account = await AccountRepository(f.api).loadOrInitialize(bound);
      expect(account.accountId, _account['accountId']);
      expect(f.http.calls.single.uri.path, '/api/v1/account/me');
      expect(
        f.http.calls.single.headers['Authorization'],
        'Bearer ' + _rotatedToken,
      );
      expect(f.http.calls.single.method, 'GET');
    },
  );

  test(
    'rejects a configured path rather than sending to an ambiguous origin',
    () async {
      final f = await _setup();
      expect(
        () => AndrilApiClient(
          _config('https://andril.invalid/proxy/'),
          f.session,
          adapter: f.http,
        ),
        throwsA(isA<ConfigurationException>()),
      );
      expect(f.http.calls, isEmpty);
    },
  );

  for (final code in [301, 307, 308]) {
    test(
      'does not forward a token across redirect ' + code.toString(),
      () async {
        final f = await _setup();
        f.http.reply = (_) => _response(
          code,
          null,
          extra: {
            'location': ['https://unexpected.invalid/'],
          },
        );
        await expectLater(
          f.api.request(AccountEndpoint.me, f.session.backendSession!),
          throwsA(_issue(HandoffIssue.unavailable)),
        );
        expect(f.http.calls, hasLength(1));
      },
    );
  }

  test(
    'transport errors do not disclose credentials or provider details',
    () async {
      final f = await _setup();
      f.http.reply = (options) => throw DioException(
        requestOptions: options,
        error: 'synthetic-secret',
        message: _originalToken,
      );
      final logs = <String>[];
      await runZoned(
        () async {
          await expectLater(
            f.api.request(AccountEndpoint.me, f.session.backendSession!),
            throwsA(
              _issue(HandoffIssue.unavailable).having(
                (e) => e.toString(),
                'safe exception',
                'HandoffFailure(unavailable)',
              ),
            ),
          );
        },
        zoneSpecification: ZoneSpecification(
          print: (_, __, ___, text) => logs.add(text),
        ),
      );
      expect(logs, isEmpty);
      expect(
        f.source.backendCredential.toString(),
        'BackendCredential(redacted)',
      );
    },
  );

  test(
    'recognized 404 initializes once, with no identity body, then reads status',
    () async {
      final f = await _setup();
      f.http.reply = (r) => switch (r.uri.path) {
        '/api/v1/account/me' => _missing(),
        '/api/v1/account/initialize' => _response(200, _account),
        '/api/v1/onboarding/status' => _response(200, _status),
        _ => throw StateError('unexpected endpoint'),
      };
      final handoff = AccountHandoffController(f.session, f.api);
      addTearDown(handoff.dispose);
      await Future.wait([handoff.retry(), handoff.retry()]);
      expect(f.http.calls.map((r) => (r.method, r.uri.path)), [
        ('GET', '/api/v1/account/me'),
        ('POST', '/api/v1/account/initialize'),
        ('GET', '/api/v1/onboarding/status'),
      ]);
      expect(
        handoff.status?.setupEvidence,
        SetupEvidence.completeEntryUnavailable,
      );
      expect(handoff.status?.nextStep, 'profile_setup');
      expect(handoff.status?.moduleHomeAuthorized, isFalse);
      expect(f.session.moduleHomeAuthorized, isFalse);
    },
  );

  test(
    'uncertain initialize is recovered by a new GET, not a repeated POST',
    () async {
      final f = await _setup();
      f.http.reply = (r) =>
          r.method == 'POST' ? _response(503, null) : _missing();
      final handoff = AccountHandoffController(f.session, f.api);
      addTearDown(handoff.dispose);
      await handoff.retry();
      expect(handoff.failure?.issue, HandoffIssue.unavailable);
      expect(handoff.status, isNull);
      f.http.reply = (r) =>
          _response(200, r.uri.path.endsWith('/me') ? _account : _status);
      await handoff.retry();
      expect(handoff.account?.accountId, _account['accountId']);
      expect(f.http.calls.where((r) => r.method == 'POST'), hasLength(1));
    },
  );

  for (final (code, title, issue) in [
    (401, null, HandoffIssue.reauthenticationRequired),
    (403, 'Email confirmation required', HandoffIssue.verificationRequired),
    (403, 'Forbidden', HandoffIssue.forbidden),
    (404, 'Not Found', HandoffIssue.unavailable),
    (429, null, HandoffIssue.rateLimited),
    (503, null, HandoffIssue.unavailable),
  ]) {
    test(
      'does not initialize on ' + code.toString() + ' ' + (title ?? ''),
      () async {
        final f = await _setup();
        f.http.reply = (_) =>
            title == null ? _response(code, null) : _problem(code, title);
        await expectLater(
          AccountRepository(f.api).loadOrInitialize(f.session.backendSession!),
          throwsA(_issue(issue)),
        );
        expect(f.http.calls.single.method, 'GET');
      },
    );
  }

  test('untrusted generic 404 JSON never triggers initialization', () async {
    final f = await _setup();
    f.http.reply = (_) =>
        _response(404, {'title': 'Account not initialized', 'status': 404});
    await expectLater(
      AccountRepository(f.api).loadOrInitialize(f.session.backendSession!),
      throwsA(_issue(HandoffIssue.unavailable)),
    );
    expect(f.http.calls, hasLength(1));
  });

  test('retains Retry-After and suppresses immediate explicit retry', () async {
    final f = await _setup();
    f.http.reply = (_) => _response(
      429,
      null,
      extra: {
        'retry-after': ['12'],
      },
    );
    final handoff = AccountHandoffController(f.session, f.api);
    addTearDown(handoff.dispose);
    await handoff.retry();
    expect(handoff.failure?.retryAfter, const Duration(seconds: 12));
    await handoff.retry();
    expect(f.http.calls, hasLength(1));
  });

  test('rejects malformed Retry-After values safely', () async {
    final f = await _setup();
    f.http.reply = (_) => _response(
      429,
      null,
      extra: {
        'retry-after': ['-1'],
      },
    );
    await expectLater(
      f.api.request(AccountEndpoint.me, f.session.backendSession!),
      throwsA(
        _issue(HandoffIssue.rateLimited)
            .having((e) => e.retryAfter, 'delay', isNull),
      ),
    );
  });

  for (final module in StarterModule.values.where(
    (m) => m != StarterModule.social,
  )) {
    test('keeps incomplete ' + module.name + ' separate', () {
      final status = OnboardingStatus.fromJson({
        ..._status,
        'selectedModule': module.name,
        'onboardingComplete': false,
        'progress': {..._progress, 'privateProfileComplete': false},
        'blockingDependency': 'approved_profile_contract',
      });
      expect(status.starterModule, module);
      expect(status.setupEvidence, SetupEvidence.incomplete);
      expect(status.moduleHomeAuthorized, isFalse);
    });
  }

  test('preserves future strings without interpreting them as entry or setup instructions', () {
    final status = OnboardingStatus.fromJson({
      ..._status,
      'selectedModule': 'future',
      'nextStep': 'future_step',
      'blockingDependency': 'future_requirement',
    });
    expect(status.selectedModule, 'future');
    expect(status.nextStep, 'future_step');
    expect(status.blockingDependency, 'future_requirement');
    expect(status.setupEvidence, SetupEvidence.unknown);
    expect(status.moduleHomeAuthorized, isFalse);
  });

  test('accepts valid true moduleHomeAuthorized and rejects missing, inconsistent or invalid fields', () async {
    final authorized = OnboardingStatus.fromJson({
      ..._status,
      'moduleHomeAuthorized': true,
      'nextStep': 'onboarding_complete',
    });
    expect(authorized.moduleHomeAuthorized, isTrue);
    expect(authorized.nextStep, 'onboarding_complete');

    for (final body in [
      {..._status, 'onboardingComplete': false, 'moduleHomeAuthorized': true},
      {..._status, 'selectedModule': null, 'moduleHomeAuthorized': true},
      {..._status, 'moduleHomeAuthorized': 'true'},
      {
        ..._status,
        'progress': {'privateProfileComplete': true},
      },
      Map<String, Object?>.of(_status)..remove('blockingDependency'),
    ]) {
      expect(
        () => OnboardingStatus.fromJson(body),
        throwsA(_issue(HandoffIssue.invalidResponse)),
      );
    }
    expect(
      () => Account.fromJson({
        ..._account,
        'createdAtUtc': '2026-02-31T00:00:00Z',
      }),
      throwsA(_issue(HandoffIssue.invalidResponse)),
    );
    final f = await _setup();
    f.http.reply = (_) => ResponseBody.fromString(
      '{',
      200,
      headers: {
        'content-type': ['application/json'],
      },
    );
    await expectLater(
      f.api.request(AccountEndpoint.me, f.session.backendSession!),
      throwsA(_issue(HandoffIssue.invalidResponse)),
    );
  });

  for (final kind in [
    DioExceptionType.receiveTimeout,
    DioExceptionType.connectionError,
  ]) {
    test('handles ' + kind.name + ' without fallback writes', () async {
      final f = await _setup();
      f.http.reply = (r) => throw DioException(requestOptions: r, type: kind);
      await expectLater(
        AccountRepository(f.api).loadOrInitialize(f.session.backendSession!),
        throwsA(_issue(HandoffIssue.unavailable)),
      );
      expect(f.http.calls.single.method, 'GET');
    });
  }

  test(
    '401 retries one GET and remains reauthentication-required on another 401',
    () async {
      final f = await _setup();
      f.source.rotate = () async => f.source.token(_rotatedToken);
      f.http.reply = (_) => _response(401, null);
      await expectLater(
        f.api.request(AccountEndpoint.me, f.session.backendSession!),
        throwsA(_issue(HandoffIssue.reauthenticationRequired)),
      );
      expect(f.source.refreshes, 1);
      expect(f.http.calls.map((r) => r.headers['Authorization']), [
        'Bearer ' + _originalToken,
        'Bearer ' + _rotatedToken,
      ]);
    },
  );

  test('concurrent 401s share one refresh and retry with its token', () async {
    final f = await _setup();
    final gate = Completer<void>();
    f.source.rotate = () async {
      await gate.future;
      f.source.token(_rotatedToken);
    };
    f.http.reply = (r) =>
        r.headers['Authorization'] == 'Bearer ' + _originalToken
        ? _response(401, null)
        : _response(200, _account);
    final bound = f.session.backendSession!;
    final reads = Future.wait([
      for (var i = 0; i < 3; i++) f.api.request(AccountEndpoint.me, bound),
    ]);
    await flushSessionWork();
    expect(f.source.refreshes, 1);
    gate.complete();
    expect(await reads, hasLength(3));
    expect(f.http.calls, hasLength(6));
  });

  test('never automatically replays initialize on 401', () async {
    final f = await _setup();
    f.http.reply = (r) => r.method == 'GET' ? _missing() : _response(401, null);
    await expectLater(
      AccountRepository(f.api).loadOrInitialize(f.session.backendSession!),
      throwsA(_issue(HandoffIssue.reauthenticationRequired)),
    );
    expect(f.http.calls, hasLength(2));
    expect(f.source.refreshes, 0);
  });

  test('an account switch during GET discards its late 404', () async {
    final f = await _setup();
    final delayed = Completer<ResponseBody>();
    f.http.reply = (_) => delayed.future;
    final read = AccountRepository(f.api)
        .loadOrInitialize(f.session.backendSession!);
    final checked = expectLater(
      read,
      throwsA(_issue(HandoffIssue.sessionChanged)),
    );
    await flushSessionWork();
    f.source.switchToB();
    delayed.complete(_missing());
    await checked;
    expect(f.http.calls.single.method, 'GET');
  });

  test(
    'logout during initialize clears state and prevents onboarding request',
    () async {
      final f = await _setup();
      final delayed = Completer<ResponseBody>();
      final postStarted = Completer<void>();
      f.http.reply = (r) {
        if (r.method != 'POST') return _missing();
        postStarted.complete();
        return delayed.future;
      };
      final handoff = AccountHandoffController(f.session, f.api);
      addTearDown(handoff.dispose);
      final load = handoff.retry();
      await postStarted.future;
      expect(f.http.calls.last.method, 'POST');
      f.source.logout();
      delayed.complete(_response(200, _account));
      await load;
      expect(handoff.account, isNull);
      expect(handoff.status, isNull);
      expect(f.http.calls, hasLength(2));
    },
  );

  test('recovery causes no ordinary account work', () async {
    final f = await _setup(recovery: true);
    final handoff = AccountHandoffController(f.session, f.api);
    addTearDown(handoff.dispose);
    await handoff.retry();
    expect(f.session.phase, SessionPhase.recovery);
    expect(f.http.calls, isEmpty);
  });

  test(
    'unconfirmed session produces verification-required without backend writes',
    () async {
      final f = await _setup();
      f.source.backendCredential = const BackendCredential(
        'A',
        _originalToken,
        emailConfirmed: false,
      );
      final handoff = AccountHandoffController(f.session, f.api);
      addTearDown(handoff.dispose);
      await handoff.retry();
      expect(handoff.failure?.issue, HandoffIssue.verificationRequired);
      expect(f.http.calls, isEmpty);
    },
  );

  test('refresh preserves current private state; account switch clears it immediately', () async {
    final f = await _setup();
    final delayed = Completer<ResponseBody>();
    final switchedRequestStarted = Completer<void>();
    f.http.reply = (r) {
      if (r.headers['Authorization'] == 'Bearer fake.b.token') {
        switchedRequestStarted.complete();
        return delayed.future;
      }
      return _response(200, r.uri.path.endsWith('/me') ? _account : _status);
    };
    final handoff = AccountHandoffController(f.session, f.api);
    addTearDown(handoff.dispose);
    await handoff.retry();
    final account = handoff.account;
    f.source.token(_rotatedToken);
    await flushSessionWork();
    expect(handoff.account, same(account));
    expect(f.http.calls, hasLength(2));
    f.source.switchToB();
    expect(handoff.account, isNull);
    expect(handoff.status, isNull);
    await switchedRequestStarted.future;
    final switchedLoad = handoff.retry();
    delayed.complete(_response(503, null));
    await switchedLoad;
    expect(handoff.failure?.issue, HandoffIssue.unavailable);
  });
  test(
    'rotation between scheduling and adapter dispatch uses the new token',
    () async {
      final f = await _setup();
      f.http.reply = (_) => _response(200, _account);
      final pending = f.api.request(
        AccountEndpoint.me,
        f.session.backendSession!,
      );
      f.source.token(_rotatedToken, notify: false);
      await pending;
      expect(
        f.http.calls.single.headers['Authorization'],
        'Bearer ' + _rotatedToken,
      );
    },
  );

  testWidgets('the shared Learning guard stays closed after Social handoff', (
    tester,
  ) async {
    final source = _Source();
    final session = SessionController(source);
    final router = createLearningRouter(initialLocation: '/learning/home');
    final http = _Transport();
    http.reply = (r) =>
        _response(200, r.uri.path.endsWith('/me') ? _account : _status);
    AccountHandoffController? handoff;
    await tester.pumpWidget(
      AndrilApp(
        routerConfig: router,
        initialize: () async {
          await session.start();
          return session;
        },
        createHandoff: (controller, {AppConfig? config}) => handoff = AccountHandoffController(
          controller,
          AndrilApiClient(_config(), controller, adapter: http),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      handoff?.status?.setupEvidence,
      SetupEvidence.completeEntryUnavailable,
    );
    expect(find.byType(LearningWelcomeScreen), findsOneWidget);
    expect(find.text('Learning Home'), findsNothing);
    router.go('/learning/access-denied');
    await tester.pumpAndSettle();
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    source.token(_rotatedToken);
    await tester.pumpAndSettle();
    expect(
      tester.state<NavigatorState>(find.byType(Navigator)),
      same(navigator),
    );
    expect(http.calls, hasLength(2));
    await tester.pumpWidget(const SizedBox());
    await source.signals.close();
    router.dispose();
  });

  test(
    'synchronizes trusted provider session with empty POST before account load when enabled',
    () async {
      final f = await _setup();
      f.http.reply = (r) => switch (r.uri.path) {
            '/api/v1/account/sessions/synchronize' =>
              _response(200, {'revision': 4}),
            '/api/v1/account/me' => _response(200, _account),
            '/api/v1/onboarding/status' => _response(200, _status),
            _ => _response(404, {}),
          };
      final handoff = AccountHandoffController(
        f.session,
        f.api,
        synchronizeTrustedSession: true,
      );
      await handoff.retry();
      expect(f.http.calls.map((c) => '${c.method} ${c.uri.path}'), [
        'POST /api/v1/account/sessions/synchronize',
        'GET /api/v1/account/me',
        'GET /api/v1/onboarding/status',
      ]);
      expect(f.http.calls.first.data, isNull);
      expect(handoff.account?.accountId, _account['accountId']);
      handoff.dispose();
    },
  );
}
