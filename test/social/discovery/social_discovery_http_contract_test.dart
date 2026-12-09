import 'package:andril_mobile/features/social/interests_preferences/presentation/social_discovery_languages_host.dart';
import 'package:andril_mobile/features/social/discovery/presentation/social_discovery_filters_screen.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/features/social/discovery/data/social_discovery_repository.dart';
import 'package:andril_mobile/features/social/social_http.dart';
import 'package:andril_mobile/features/common/groups/data/repositories/hobbies_shared_groups_repository.dart';
import 'package:andril_mobile/features/social/interests_preferences/data/social_interest_selections_repository.dart';
import 'package:andril_mobile/features/social/discovery/data/social_location_repository.dart';
import 'package:andril_mobile/features/social/zones/group_contracts/social_zone_read_repository.dart';
import 'package:andril_mobile/features/social/interests_preferences/domain/social_preferences_model.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:andril_mobile/features/social/contextual_ai/presentation/social_contextual_consent_panel.dart';

import '../../shared_core/authentication/foundation_fakes.dart';

const _peer = '01234567-89ab-cdef-0123-456789abcdef';
const _match = '11234567-89ab-cdef-0123-456789abcdef';

class _Source extends FakeSessionSource implements BackendSessionSource {
  _Source()
    : super(
        restored: const SessionEvent(
          SessionEventKind.initial,
          subject: 'adult-test-subject',
        ),
      );

  @override
  BackendCredential? get backendCredential => BackendCredential(
    'adult-test-subject',
    'controlled.jwt.token',
    emailConfirmed: true,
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
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => reply(options);
}

ResponseBody _json(int status, Object body) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: const {
    'content-type': ['application/json'],
  },
);

Map<String, Object?> _card({int age = 24}) => {
  'candidateProfileId': _peer,
  'displayName': 'Synthetic adult',
  'age': age,
  'approximateDistanceKm': null,
  'sharedLanguages': ['Tamil'],
  'sharedConnectionGoals': ['Friendship'],
  'accountId': 'not-authorized-for-display',
  'photoUrls': ['https://example.invalid/private'],
};

void main() {
  late SessionController session;
  late AndrilApiClient api;
  late SocialDiscoveryRepository repository;
  late Future<ResponseBody> Function(RequestOptions) reply;
  late bool allowed;
  late int calls;

  testWidgets(
    'first-time Filters require explicit visibility instead of enabling discovery',
    (tester) async {
      reply = (_) async => _json(404, {});
      await tester.pumpWidget(
        MaterialApp(
          home: SocialDiscoveryLanguagesHost(
            api: api,
            session: session,
            filters: true,
            authorize: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      final filters = tester.widget<SocialDiscoveryFiltersScreen>(
        find.byType(SocialDiscoveryFiltersScreen),
      );
      expect(filters.initialDiscoverable, isNull);
      expect(filters.initialMinimumDistance, 0);
      final apply = tester.widget<ElevatedButton>(
        find.widgetWithText(ElevatedButton, 'Apply Filters'),
      );
      expect(apply.onPressed, isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'live Filters initialize hidden visibility and minimum distance from owner readback',
    (tester) async {
      reply = (_) async => _json(200, {
        'discoverable': false,
        'showMe': 'All',
        'minAge': 24,
        'maxAge': 55,
        'minDistanceKm': 12,
        'maxDistanceKm': 80,
        'languages': ['Tamil'],
        'connectionGoals': ['Friendship'],
        'revision': 3,
      });
      await tester.pumpWidget(
        MaterialApp(
          home: SocialDiscoveryLanguagesHost(
            api: api,
            session: session,
            filters: true,
            authorize: () {
              if (!allowed) throw const HandoffFailure(HandoffIssue.forbidden);
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      final filters = tester.widget<SocialDiscoveryFiltersScreen>(
        find.byType(SocialDiscoveryFiltersScreen),
      );
      expect(filters.initialDiscoverable, false);
      expect(filters.initialMinimumDistance, 12);
      expect(filters.initialFilters!.languages, ['Tamil']);
      expect(calls, 1);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  test(
    'discovery draft update never submits visibility or minimum distance',
    () async {
      reply = (options) async {
        expect(options.method, 'PATCH');
        expect(options.uri.path, '/api/v1/social/matching/preferences');
        final body = jsonDecode(options.data as String) as Map;
        expect(body.containsKey('discoverable'), false);
        expect(body.containsKey('minDistanceKm'), false);
        expect(body['languages'], isEmpty);
        expect(body['connectionGoals'], isEmpty);
        return ResponseBody.fromString('', 204);
      };
      await api.patchSocialDiscoveryPreferences(
        session.backendSession!,
        showMe: 'All',
        minAge: 22,
        maxAge: 55,
        maxDistanceKm: 80,
        languages: [],
        connectionGoals: [],
        authorizeAccess: () {},
      );
    },
  );

  test(
    'matching readback retains hidden visibility and languages update sends only languages',
    () async {
      final owner = session.backendSession!;
      reply = (options) async {
        expect(options.method, 'GET');
        expect(options.uri.path, '/api/v1/social/matching/preferences');
        return _json(200, {
          'discoverable': false,
          'showMe': 'All',
          'minAge': 24,
          'maxAge': 55,
          'minDistanceKm': 12,
          'maxDistanceKm': 80,
          'languages': ['Tamil'],
          'connectionGoals': ['Friendship'],
          'revision': 3,
        });
      };
      final saved = await api.readSocialMatchingPreferences(
        owner,
        authorizeAccess: () {},
      );
      expect(saved!['discoverable'], false);
      expect(saved['minDistanceKm'], 12);
      reply = (options) async {
        expect(options.method, 'PATCH');
        expect(
          options.uri.path,
          '/api/v1/social/matching/preferences/languages',
        );
        expect(jsonDecode(options.data as String), {
          'languages': ['English'],
        });
        return ResponseBody.fromString('', 204);
      };
      await api.updateSocialDiscoveryLanguages(
        owner,
        languages: ['English'],
        authorizeAccess: () {},
      );
      final before = calls;
      await expectLater(
        api.updateSocialDiscoveryLanguages(
          owner,
          languages: [],
          authorizeAccess: () {},
        ),
        throwsA(isA<HandoffFailure>()),
      );
      expect(calls, before);
    },
  );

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
    repository = SocialDiscoveryRepository(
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

  test(
    'recovered Social list adapter accepts only authorized current scope',
    () async {
      reply = (options) async {
        expect(options.method, 'GET');
        expect(options.uri.path, '/api/v1/social/explore');
        return _json(200, const []);
      };
      final http = SocialHttp(api, session, isAuthorized: () => allowed);
      expect(await http.list(SocialEndpoint.explore), isEmpty);
      expect(calls, 1);
      allowed = false;
      await expectLater(
        http.list(SocialEndpoint.explore),
        throwsA(
          isA<HandoffFailure>().having(
            (failure) => failure.issue,
            'issue',
            HandoffIssue.forbidden,
          ),
        ),
      );
      expect(calls, 1);
    },
  );

  test(
    'recovered Social adapter rejects revoked module and invalid path ID',
    () async {
      reply = (_) async => _json(200, const []);
      final http = SocialHttp(api, session, isAuthorized: () => allowed);
      expect(
        () => http.object(SocialEndpoint.status, id: 'invalid'),
        throwsA(
          isA<HandoffFailure>().having(
            (failure) => failure.issue,
            'issue',
            HandoffIssue.badRequest,
          ),
        ),
      );
      expect(calls, 0);
      session.clearModuleAdmission('social');
      await expectLater(
        http.list(SocialEndpoint.explore),
        throwsA(
          isA<HandoffFailure>().having(
            (failure) => failure.issue,
            'issue',
            HandoffIssue.forbidden,
          ),
        ),
      );
      expect(calls, 0);
    },
  );

  test(
    'recovered Social adapter discards response after access revocation',
    () async {
      reply = (_) async {
        allowed = false;
        return _json(200, const []);
      };
      final http = SocialHttp(api, session, isAuthorized: () => allowed);
      await expectLater(
        http.list(SocialEndpoint.explore),
        throwsA(
          isA<HandoffFailure>().having(
            (failure) => failure.issue,
            'issue',
            HandoffIssue.forbidden,
          ),
        ),
      );
      expect(calls, 1);
    },
  );

  SocialInterestSelectionsRepository interests() =>
      SocialInterestSelectionsRepository(
        api: api,
        session: session,
        isAuthorized: () => allowed,
      );

  const contextualReference = SocialContextualConsentReference(
    conversationId: _peer,
    operationId: _match,
    sessionEpoch: '21234567-89ab-cdef-0123-456789abcdef',
    moduleEpoch: '31234567-89ab-cdef-0123-456789abcdef',
  );

  Map<String, Object?> acquiredOffer({
    String conversationId = _peer,
    String operationId = _match,
  }) => {
    'outcome': 'Offered',
    'state': 'AwaitingConsent',
    'revision': _peer,
    'conversationId': conversationId,
    'operationId': operationId,
    'sessionEpoch': contextualReference.sessionEpoch,
    'moduleEpoch': contextualReference.moduleEpoch,
    'noticeRevision': 'social-contextual-ai-notice-v1',
    'recommendationDescription': 'Private optional suggestions.',
    'currentConversationUseDescription': 'Only the active self-scoped context.',
  };

  test(
    'C02 recovery verifies current server scope without creating a new offer',
    () async {
      final owner = session.backendSession!;
      reply = (options) async {
        expect(options.method, 'GET');
        expect(
          options.uri.path,
          '/api/v1/social/ai/contextual/context/recover',
        );
        expect(options.headers['Cache-Control'], 'no-store');
        return _json(200, acquiredOffer()..['outcome'] = 'Status');
      };
      final recovered = await api.recoverSocialContextualConsent(
        owner,
        authorizeAccess: () {},
      );
      expect(recovered?.state, 'AwaitingConsent');
      expect(recovered?.offer?.revision, _peer);
      reply = (_) async => _json(
        200,
        acquiredOffer()
          ..['outcome'] = 'Status'
          ..['state'] = 'GrantedUnused'
          ..['noticeRevision'] = null
          ..['recommendationDescription'] = null
          ..['currentConversationUseDescription'] = null,
      );
      final granted = await api.recoverSocialContextualConsent(
        owner,
        authorizeAccess: () {},
      );
      expect(granted?.state, 'GrantedUnused');
      expect(granted?.offer, isNull);
      expect(granted?.reference.operationId, _match);
      reply = (_) async => _json(404, {'error': 'no_selected_context'});
      expect(
        await api.recoverSocialContextualConsent(owner, authorizeAccess: () {}),
        isNull,
      );
      reply = (_) async => _json(404, {});
      await expectLater(
        api.recoverSocialContextualConsent(owner, authorizeAccess: () {}),
        throwsA(isA<HandoffFailure>()),
      );
      reply = (_) async => _json(200, acquiredOffer()..['outcome'] = 'Offered');
      await expectLater(
        api.recoverSocialContextualConsent(owner, authorizeAccess: () {}),
        throwsA(isA<HandoffFailure>()),
      );
    },
  );

  test(
    'C02 recovery preserves terminal decisions and rejects late responses',
    () async {
      final owner = session.backendSession!;
      Future<SocialContextualConsentRecovery?> recover() =>
          api.recoverSocialContextualConsent(owner, authorizeAccess: () {});
      for (final state in ['Declined', 'Expired', 'Revoked']) {
        reply = (_) async => _json(
          200,
          acquiredOffer()
            ..['outcome'] = state == 'Declined' ? 'Status' : state
            ..['state'] = state
            ..['revision'] = state == 'Declined' ? _peer : null
            ..['noticeRevision'] = null
            ..['recommendationDescription'] = null
            ..['currentConversationUseDescription'] = null,
        );
        final result = await recover();
        expect(result?.state, state);
        expect(result?.offer, isNull);
        expect(result?.reference.operationId, _match);
      }
      reply = (_) async => _json(
        200,
        acquiredOffer()
          ..['outcome'] = 'Status'
          ..['state'] = 'GrantedUnused',
      );
      await expectLater(recover(), throwsA(isA<HandoffFailure>()));
      reply = (_) async {
        session.clearModuleAdmission('social');
        return _json(200, acquiredOffer()..['outcome'] = 'Status');
      };
      await expectLater(recover(), throwsA(isA<HandoffFailure>()));
      await expectLater(recover(), throwsA(isA<HandoffFailure>()));
      expect(calls, 5);
    },
  );

  test(
    'C02 explicit interrupted recovery sends no client scope or evidence',
    () async {
      final owner = session.backendSession!;
      reply = (options) async {
        expect(options.method, 'POST');
        expect(
          options.uri.path,
          '/api/v1/social/ai/contextual/context/recover',
        );
        expect(options.headers['Cache-Control'], 'no-store');
        expect(options.data, isNull);
        return _json(200, acquiredOffer()..['outcome'] = 'Status');
      };
      final restored = await api.recoverSocialContextualConsent(
        owner,
        authorizeAccess: () {},
        reconcileInterrupted: true,
      );
      expect(restored?.state, 'AwaitingConsent');
      expect(restored?.offer?.revision, _peer);
      reply = (_) async {
        session.clearModuleAdmission('social');
        return _json(200, acquiredOffer()..['outcome'] = 'Status');
      };
      await expectLater(
        api.recoverSocialContextualConsent(
          owner,
          authorizeAccess: () {},
          reconcileInterrupted: true,
        ),
        throwsA(isA<HandoffFailure>()),
      );
      await expectLater(
        api.recoverSocialContextualConsent(
          owner,
          authorizeAccess: () {},
          reconcileInterrupted: true,
        ),
        throwsA(isA<HandoffFailure>()),
      );
      expect(calls, 2);
    },
  );

  testWidgets(
    'C02 interrupted request resumes only after explicit user action',
    (tester) async {
      reply = (options) async {
        expect(options.uri.path, endsWith('/context/recover'));
        if (options.method == 'GET') {
          return _json(409, {'error': 'context_not_available'});
        }
        expect(options.method, 'POST');
        expect(options.data, isNull);
        return _json(200, acquiredOffer()..['outcome'] = 'Status');
      };
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: SocialContextualConsentPanel(
                api: api,
                session: session,
                authorizationChanges: session,
                isAuthorized: () => allowed,
              ),
            ),
          ),
        ),
      );
      expect(calls, 0);
      await tester.tap(find.byKey(const Key('c02-recover')));
      await tester.pumpAndSettle();
      expect(calls, 1);
      expect(find.byKey(const Key('c02-allow')), findsNothing);
      await tester.ensureVisible(
        find.byKey(const Key('c02-resume-interrupted')),
      );
      await tester.tap(find.byKey(const Key('c02-resume-interrupted')));
      await tester.pumpAndSettle();
      expect(calls, 2);
      expect(find.text('Your choice is required.'), findsOneWidget);
      expect(find.text('Private optional suggestions.'), findsOneWidget);
      expect(find.byKey(const Key('c02-allow')), findsOneWidget);
      expect(find.byKey(const Key('c02-not-now')), findsOneWidget);
      expect(find.byKey(const Key('c02-resume-interrupted')), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'C02 restored grant can be withdrawn without a replacement offer',
    (tester) async {
      reply = (options) async {
        if (options.uri.path.endsWith('/context/recover')) {
          return _json(
            200,
            acquiredOffer()
              ..['outcome'] = 'Status'
              ..['state'] = 'GrantedUnused'
              ..['noticeRevision'] = null
              ..['recommendationDescription'] = null
              ..['currentConversationUseDescription'] = null,
          );
        }
        expect(options.uri.path, endsWith('/consent/apply'));
        final body = jsonDecode(options.data as String);
        expect(body['action'], 'withdraw');
        expect(body['operationId'], _match);
        return _json(200, {
          'outcome': 'Withdrawn',
          'state': 'Revoked',
          'revision': _peer,
        });
      };
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: SocialContextualConsentPanel(
                api: api,
                session: session,
                authorizationChanges: session,
                isAuthorized: () => allowed,
              ),
            ),
          ),
        ),
      );
      expect(calls, 0);
      await tester.tap(find.byKey(const Key('c02-recover')));
      await tester.pumpAndSettle();
      expect(calls, 1);
      expect(find.byKey(const Key('c02-allow')), findsNothing);
      expect(find.byKey(const Key('c02-acquire')), findsNothing);
      await tester.ensureVisible(find.byKey(const Key('c02-withdraw')));
      await tester.tap(find.byKey(const Key('c02-withdraw')));
      await tester.pumpAndSettle();
      expect(calls, 2);
      expect(find.text('Permission withdrawn.'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'C02 consent panel requires explicit action and clears on admission loss',
    (tester) async {
      reply = (options) async {
        if (options.uri.path.endsWith('/context/acquire')) {
          return _json(200, acquiredOffer());
        }
        expect(options.uri.path, endsWith('/consent/decision'));
        expect(jsonDecode(options.data as String)['action'], 'not_now');
        return _json(200, {
          'outcome': 'DecisionRecorded',
          'state': 'Declined',
          'revision': _match,
        });
      };
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: SocialContextualConsentPanel(
                api: api,
                session: session,
                authorizationChanges: session,
                isAuthorized: () => allowed,
              ),
            ),
          ),
        ),
      );
      expect(calls, 0);
      expect(find.byKey(const Key('c02-allow')), findsNothing);
      await tester.tap(find.byKey(const Key('c02-acquire')));
      await tester.pumpAndSettle();
      expect(calls, 1);
      expect(find.text('Private optional suggestions.'), findsOneWidget);
      expect(find.text('Only the active self-scoped context.'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('c02-not-now')));
      await tester.tap(find.byKey(const Key('c02-not-now')));
      await tester.pumpAndSettle();
      expect(calls, 2);
      expect(
        find.text('Not now recorded. No new offer unless you request one.'),
        findsOneWidget,
      );
      expect(find.text('Request again'), findsOneWidget);
      session.clearModuleAdmission('social');
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('c02-acquire')), findsNothing);
      expect(find.byKey(const Key('c02-consent-status')), findsNothing);
      expect(calls, 2);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  test(
    'C02 acquisition and decision use server notice and no client evidence',
    () async {
      final owner = session.backendSession!;
      reply = (options) async {
        expect(options.method, 'POST');
        expect(options.headers['Authorization'], 'Bearer controlled.jwt.token');
        expect(options.headers['Cache-Control'], 'no-store');
        final body = jsonDecode(options.data as String);
        if (calls == 1) {
          expect(
            options.uri.path,
            '/api/v1/social/ai/contextual/context/acquire',
          );
          expect(body, {'requestId': _match});
          return _json(200, acquiredOffer());
        }
        expect(
          options.uri.path,
          '/api/v1/social/ai/contextual/consent/decision',
        );
        expect(body, {
          'requestId': _peer,
          'conversationId': _peer,
          'operationId': _match,
          'offerRevision': _peer,
          'noticeRevision': 'social-contextual-ai-notice-v1',
          'action': 'not_now',
        });
        return _json(200, {
          'outcome': 'DecisionRecorded',
          'state': 'Declined',
          'revision': _match,
        });
      };
      final offer = await api.acquireSocialContextualConsent(
        owner,
        requestId: _match,
        authorizeAccess: () {},
      );
      expect(offer.reference.conversationId, _peer);
      expect(offer.reference.sessionEpoch, contextualReference.sessionEpoch);
      expect(offer.recommendationDescription, 'Private optional suggestions.');
      final decision = await api.decideSocialContextualConsent(
        owner,
        offer: offer,
        action: SocialContextualConsentAction.notNow,
        requestId: _peer,
        authorizeAccess: () {},
      );
      expect(decision.state, 'Declined');
      expect(calls, 2);
    },
  );

  test(
    'C02 mock evaluation sends only owned selectors and rejects unmarked output',
    () async {
      final owner = session.backendSession!;
      reply = (options) async {
        expect(options.method, 'POST');
        expect(options.uri.path, '/api/v1/social/ai/contextual/mock/evaluate');
        expect(options.headers['Authorization'], 'Bearer controlled.jwt.token');
        expect(options.headers['Cache-Control'], 'no-store');
        expect(jsonDecode(options.data as String), {
          'conversationId': _peer,
          'operationId': _match,
        });
        return _json(200, {
          'kind': 'mock',
          'content':
              '[MOCK] Social AI test response. No live model or Social matching data were used.',
        });
      };
      final result = await api.evaluateSocialContextualMock(
        owner,
        reference: contextualReference,
        authorizeAccess: () {},
      );
      expect(result.content, startsWith('[MOCK] Social AI test response.'));
      expect(calls, 1);
      reply = (_) async =>
          _json(200, {'kind': 'mock', 'content': 'private text'});
      await expectLater(
        api.evaluateSocialContextualMock(
          owner,
          reference: contextualReference,
          authorizeAccess: () {},
        ),
        throwsA(isA<HandoffFailure>()),
      );
      reply = (_) async {
        session.clearModuleAdmission('social');
        return _json(200, {
          'kind': 'mock',
          'content': '[MOCK] Social AI test response.',
        });
      };
      await expectLater(
        api.evaluateSocialContextualMock(
          owner,
          reference: contextualReference,
          authorizeAccess: () {},
        ),
        throwsA(isA<HandoffFailure>()),
      );
      expect(calls, 3);
    },
  );

  testWidgets(
    'C02 mock result is shown only after Allow and cleared on admission loss',
    (tester) async {
      reply = (options) async {
        if (options.uri.path.endsWith('/context/acquire')) {
          return _json(200, acquiredOffer());
        }
        if (options.uri.path.endsWith('/consent/decision')) {
          return _json(200, {
            'outcome': 'DecisionRecorded',
            'state': 'GrantedUnused',
            'revision': _match,
          });
        }
        expect(options.uri.path, endsWith('/mock/evaluate'));
        return _json(200, {
          'kind': 'mock',
          'content':
              '[MOCK] Social AI test response. No live model or Social matching data were used.',
        });
      };
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: SocialContextualConsentPanel(
                api: api,
                session: session,
                mockEnabled: true,
                authorizationChanges: session,
                isAuthorized: () => allowed,
              ),
            ),
          ),
        ),
      );
      expect(find.byKey(const Key('c02-evaluate-mock')), findsNothing);
      await tester.tap(find.byKey(const Key('c02-acquire')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('c02-evaluate-mock')), findsNothing);
      await tester.ensureVisible(find.byKey(const Key('c02-allow')));
      await tester.tap(find.byKey(const Key('c02-allow')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('c02-evaluate-mock')), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('c02-evaluate-mock')));
      await tester.tap(find.byKey(const Key('c02-evaluate-mock')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('c02-mock-result')), findsOneWidget);
      expect(find.byKey(const Key('c02-evaluate-mock')), findsNothing);
      expect(calls, 3);
      session.clearModuleAdmission('social');
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('c02-mock-result')), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'C02 closing mock gate suppresses an in-flight synthetic response',
    (tester) async {
      final pending = Completer<ResponseBody>();
      final started = Completer<void>();
      reply = (options) async {
        if (options.uri.path.endsWith('/context/acquire')) {
          return _json(200, acquiredOffer());
        }
        if (options.uri.path.endsWith('/consent/decision')) {
          return _json(200, {
            'outcome': 'DecisionRecorded',
            'state': 'GrantedUnused',
            'revision': _match,
          });
        }
        expect(options.uri.path, endsWith('/mock/evaluate'));
        if (!started.isCompleted) started.complete();
        return pending.future;
      };
      Widget host(bool enabled) => MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: SocialContextualConsentPanel(
              api: api,
              session: session,
              mockEnabled: enabled,
              authorizationChanges: session,
              isAuthorized: () => allowed,
            ),
          ),
        ),
      );
      await tester.pumpWidget(host(true));
      await tester.tap(find.byKey(const Key('c02-acquire')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('c02-allow')));
      await tester.tap(find.byKey(const Key('c02-allow')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('c02-evaluate-mock')));
      await tester.tap(find.byKey(const Key('c02-evaluate-mock')));
      for (var i = 0; i < 10 && !started.isCompleted; i++) {
        await tester.pump(Duration.zero);
      }
      expect(started.isCompleted, isTrue);
      expect(calls, 3);
      await tester.pumpWidget(host(false));
      pending.complete(
        _json(200, {
          'kind': 'mock',
          'content': '[MOCK] Social AI test response.',
        }),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('c02-mock-result')), findsNothing);
      await tester.pumpWidget(host(true));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('c02-mock-result')), findsNothing);
      expect(find.byKey(const Key('c02-evaluate-mock')), findsNothing);
      expect(calls, 3);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('C02 closing mock gate removes delivered synthetic content', (
    tester,
  ) async {
    reply = (options) async {
      if (options.uri.path.endsWith('/context/acquire')) {
        return _json(200, acquiredOffer());
      }
      if (options.uri.path.endsWith('/consent/decision')) {
        return _json(200, {
          'outcome': 'DecisionRecorded',
          'state': 'GrantedUnused',
          'revision': _match,
        });
      }
      expect(options.uri.path, endsWith('/mock/evaluate'));
      return _json(200, {
        'kind': 'mock',
        'content': '[MOCK] Social AI test response.',
      });
    };
    Widget host(bool enabled) => MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: SocialContextualConsentPanel(
            api: api,
            session: session,
            mockEnabled: enabled,
            authorizationChanges: session,
            isAuthorized: () => allowed,
          ),
        ),
      ),
    );
    await tester.pumpWidget(host(true));
    await tester.tap(find.byKey(const Key('c02-acquire')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('c02-allow')));
    await tester.tap(find.byKey(const Key('c02-allow')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('c02-evaluate-mock')));
    await tester.tap(find.byKey(const Key('c02-evaluate-mock')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('c02-mock-result')), findsOneWidget);
    await tester.pumpWidget(host(false));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('c02-mock-result')), findsNothing);
    await tester.pumpWidget(host(true));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('c02-mock-result')), findsNothing);
    expect(calls, 3);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'C02 uncertain withdrawal blocks mock until withdrawal resolves',
    (tester) async {
      var withdrawals = 0;
      String? withdrawalRequest;
      reply = (options) async {
        if (options.uri.path.endsWith('/context/acquire')) {
          return _json(200, acquiredOffer());
        }
        if (options.uri.path.endsWith('/consent/decision')) {
          return _json(200, {
            'outcome': 'DecisionRecorded',
            'state': 'GrantedUnused',
            'revision': _match,
          });
        }
        if (options.uri.path.endsWith('/consent/apply')) {
          withdrawals++;
          final request =
              (jsonDecode(options.data as String)
                      as Map<String, dynamic>)['requestId']
                  as String;
          withdrawalRequest ??= request;
          expect(request, withdrawalRequest);
          if (withdrawals == 1) return _json(503, {'error': 'unavailable'});
          return _json(200, {
            'outcome': 'Withdrawn',
            'state': 'Revoked',
            'revision': _match,
          });
        }
        fail('Unexpected request: ${options.uri.path}');
      };
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: SocialContextualConsentPanel(
                api: api,
                session: session,
                mockEnabled: true,
                authorizationChanges: session,
                isAuthorized: () => allowed,
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(const Key('c02-acquire')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('c02-allow')));
      await tester.tap(find.byKey(const Key('c02-allow')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('c02-withdraw')));
      await tester.tap(find.byKey(const Key('c02-withdraw')));
      await tester.pumpAndSettle();
      final mock = tester.widget<FilledButton>(
        find.byKey(const Key('c02-evaluate-mock')),
      );
      expect(mock.onPressed, isNull);
      expect(find.text('Retry withdrawal'), findsOneWidget);
      await tester.tap(find.byKey(const Key('c02-withdraw')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('c02-evaluate-mock')), findsNothing);
      expect(withdrawals, 2);
      expect(calls, 4);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  test(
    'C02 continuation rejects changed conversation, unchanged operation or epochs',
    () async {
      final owner = session.backendSession!;
      Future<SocialContextualConsentOffer> continueContext() =>
          api.acquireSocialContextualConsent(
            owner,
            requestId: _peer,
            previous: contextualReference,
            authorizeAccess: () {},
          );
      reply = (options) async {
        expect(jsonDecode(options.data as String), {
          'requestId': _peer,
          'previousConversationId': _peer,
          'previousOperationId': _match,
        });
        return _json(
          200,
          acquiredOffer(conversationId: _match, operationId: _peer),
        );
      };
      await expectLater(continueContext(), throwsA(isA<HandoffFailure>()));
      reply = (_) async => _json(200, acquiredOffer());
      await expectLater(continueContext(), throwsA(isA<HandoffFailure>()));
      reply = (_) async => _json(
        200,
        acquiredOffer(operationId: _peer)..['moduleEpoch'] = _match,
      );
      await expectLater(continueContext(), throwsA(isA<HandoffFailure>()));
      reply = (_) async => _json(200, acquiredOffer(operationId: _peer));
      final offer = await continueContext();
      expect(offer.reference.conversationId, _peer);
      expect(offer.reference.operationId, _peer);
      expect(calls, 4);
    },
  );

  test(
    'C02 acquisition rejects recommendation content and stale notice; never replays POST',
    () async {
      final owner = session.backendSession!;
      Future<SocialContextualConsentOffer> acquire() =>
          api.acquireSocialContextualConsent(
            owner,
            requestId: _match,
            authorizeAccess: () {},
          );
      reply = (_) async =>
          _json(200, acquiredOffer()..['recommendation'] = 'forbidden');
      await expectLater(acquire(), throwsA(isA<HandoffFailure>()));
      reply = (_) async =>
          _json(200, acquiredOffer()..['noticeRevision'] = 'unknown');
      await expectLater(acquire(), throwsA(isA<HandoffFailure>()));
      reply = (_) async => _json(401, {});
      await expectLater(acquire(), throwsA(isA<HandoffFailure>()));
      expect(calls, 3);
    },
  );

  test(
    'C02 explicit decision rejects contradictory state and lost admission',
    () async {
      final owner = session.backendSession!;
      reply = (_) async => _json(200, acquiredOffer());
      final offer = await api.acquireSocialContextualConsent(
        owner,
        requestId: _match,
        authorizeAccess: () {},
      );
      Future<SocialContextualConsentResult> decline() =>
          api.decideSocialContextualConsent(
            owner,
            offer: offer,
            action: SocialContextualConsentAction.notNow,
            requestId: _peer,
            authorizeAccess: () {},
          );
      reply = (_) async => _json(200, {
        'outcome': 'AlreadyRecorded',
        'state': 'GrantedUnused',
        'revision': _peer,
      });
      await expectLater(decline(), throwsA(isA<HandoffFailure>()));
      reply = (_) async {
        session.clearModuleAdmission('social');
        return _json(200, {
          'outcome': 'DecisionRecorded',
          'state': 'Declined',
          'revision': _peer,
        });
      };
      await expectLater(decline(), throwsA(isA<HandoffFailure>()));
      await expectLater(decline(), throwsA(isA<HandoffFailure>()));
      expect(calls, 3);
    },
  );

  test('C02 consent uses exact existing apply and status contracts', () async {
    final owner = session.backendSession!;
    reply = (options) async {
      expect(options.method, 'POST');
      expect(options.headers['Authorization'], 'Bearer controlled.jwt.token');
      expect(options.headers['Cache-Control'], 'no-store');
      final body = jsonDecode(options.data as String);
      if (calls == 1) {
        expect(options.uri.path, '/api/v1/social/ai/contextual/consent/apply');
        expect(body, {
          'conversationId': _peer,
          'operationId': _match,
          'sessionEpoch': contextualReference.sessionEpoch,
          'moduleEpoch': contextualReference.moduleEpoch,
          'action': 'allow',
          'requestId': _match,
          'offerRevision': _peer,
          'evidenceId': _match,
        });
        return _json(200, {
          'outcome': 'DecisionRecorded',
          'state': 'GrantedUnused',
          'revision': _peer,
        });
      }
      expect(options.uri.path, '/api/v1/social/ai/contextual/consent/status');
      expect(body, {
        'conversationId': _peer,
        'operationId': _match,
        'sessionEpoch': contextualReference.sessionEpoch,
        'moduleEpoch': contextualReference.moduleEpoch,
      });
      return _json(200, {
        'outcome': 'Expired',
        'state': null,
        'revision': null,
      });
    };
    final decision = await api.requestSocialContextualConsent(
      owner,
      reference: contextualReference,
      action: SocialContextualConsentAction.allow,
      requestId: _match,
      offerRevision: _peer,
      evidenceId: _match,
      authorizeAccess: () {},
    );
    expect(decision.outcome, 'DecisionRecorded');
    expect(decision.state, 'GrantedUnused');
    final status = await api.requestSocialContextualConsent(
      owner,
      reference: contextualReference,
      action: SocialContextualConsentAction.status,
      authorizeAccess: () {},
    );
    expect(status.outcome, 'Expired');
    expect(status.revision, isNull);
    expect(calls, 2);
  });

  test(
    'C02 malformed evidence and cross-module admission stop dispatch',
    () async {
      final owner = session.backendSession!;
      await expectLater(
        api.requestSocialContextualConsent(
          owner,
          reference: contextualReference,
          action: SocialContextualConsentAction.allow,
          requestId: _match,
          offerRevision: _peer,
          authorizeAccess: () {},
        ),
        throwsA(isA<HandoffFailure>()),
      );
      expect(calls, 0);
      session.clearModuleAdmission('social');
      await expectLater(
        api.requestSocialContextualConsent(
          owner,
          reference: contextualReference,
          action: SocialContextualConsentAction.status,
          authorizeAccess: () {},
        ),
        throwsA(isA<HandoffFailure>()),
      );
      expect(calls, 0);
    },
  );

  test(
    'C02 rejects content and wrong action snapshots; never replays POST',
    () async {
      final owner = session.backendSession!;
      Future<SocialContextualConsentResult> apply() =>
          api.requestSocialContextualConsent(
            owner,
            reference: contextualReference,
            action: SocialContextualConsentAction.notNow,
            requestId: _match,
            offerRevision: _peer,
            evidenceId: _match,
            authorizeAccess: () {},
          );
      reply = (_) async => _json(200, {
        'outcome': 'DecisionRecorded',
        'state': 'GrantedUnused',
        'revision': _peer,
      });
      await expectLater(apply(), throwsA(isA<HandoffFailure>()));
      reply = (_) async => _json(200, {
        'outcome': 'DecisionRecorded',
        'state': 'Declined',
        'revision': _peer,
        'recommendation': 'not an authorized response field',
      });
      await expectLater(apply(), throwsA(isA<HandoffFailure>()));
      reply = (_) async => _json(401, {});
      await expectLater(apply(), throwsA(isA<HandoffFailure>()));
      expect(calls, 3);
    },
  );

  test('C02 drops consent responses after Social admission is lost', () async {
    final owner = session.backendSession!;
    reply = (_) async {
      session.clearModuleAdmission('social');
      return _json(200, {
        'outcome': 'Status',
        'state': 'GrantedUnused',
        'revision': _peer,
      });
    };
    await expectLater(
      api.requestSocialContextualConsent(
        owner,
        reference: contextualReference,
        action: SocialContextualConsentAction.status,
        authorizeAccess: () {},
      ),
      throwsA(isA<HandoffFailure>()),
    );
    expect(calls, 1);
  });

  test(
    'Interests loads catalogue and private selections; clear uses one PUT',
    () async {
      final paths = <String>[];
      reply = (options) async {
        paths.add(options.uri.path);
        expect(options.headers['Authorization'], 'Bearer controlled.jwt.token');
        if (paths.length == 1) {
          expect(options.method, 'GET');
          return _json(200, [
            {'id': _peer, 'displayName': 'Music'},
          ]);
        }
        if (paths.length == 2) {
          expect(options.method, 'GET');
          return _json(200, {
            'interestIds': [_peer],
            'revision': 3,
          });
        }
        expect(options.method, 'PUT');
        expect(jsonDecode(options.data as String), {'interestIds': []});
        return ResponseBody.fromString('', 204);
      };
      final repo = interests();
      final snapshot = await repo.load();
      expect(snapshot.catalogue.single.label, 'Music');
      expect(snapshot.interestIds, {_peer});
      expect(snapshot.revision, 3);
      await repo.save(snapshot, const []);
      expect(paths, [
        '/api/v1/social/matching/interests/catalogue',
        '/api/v1/social/matching/interests/me',
        '/api/v1/social/matching/interests/me',
      ]);
    },
  );

  test(
    'Interest load rejects duplicate IDs and stops before selection read',
    () async {
      reply = (_) async => _json(200, [
        {'id': _peer, 'displayName': 'Music'},
        {'id': _peer, 'displayName': 'Music duplicate'},
      ]);
      await expectLater(interests().load(), throwsA(isA<HandoffFailure>()));
      expect(calls, 1);
    },
  );

  test('Interest admission loss prevents subsequent private read', () async {
    reply = (_) async {
      session.clearModuleAdmission('social');
      return _json(200, [
        {'id': _peer, 'displayName': 'Music'},
      ]);
    };
    await expectLater(interests().load(), throwsA(isA<HandoffFailure>()));
    expect(calls, 1);
  });

  test(
    'Never saved is distinct from cleared and invalid IDs never write',
    () async {
      reply = (_) async => calls == 1
          ? _json(200, [
              {'id': _peer, 'displayName': 'Music'},
            ])
          : _json(200, {'interestIds': null, 'revision': 0});
      final repo = interests();
      final snapshot = await repo.load();
      expect(snapshot.interestIds, isNull);
      await expectLater(
        repo.save(snapshot, [_match]),
        throwsA(isA<HandoffFailure>()),
      );
      expect(calls, 2);
      reply = (_) async => _json(503, {'status': 503});
      await expectLater(
        repo.save(snapshot, [_peer]),
        throwsA(isA<HandoffFailure>()),
      );
      expect(calls, 3);
    },
  );

  test(
    'Social location requires consent and sends only explicit scoped coordinates',
    () async {
      final location = SocialLocationRepository(
        api: api,
        session: session,
        isAuthorized: () => allowed,
      );
      var captures = 0;
      Future<({double latitude, double longitude})> capture() async {
        captures++;
        return (latitude: 9.6, longitude: 80.0);
      }

      await expectLater(
        location.update(consent: false, capture: capture),
        throwsA(isA<HandoffFailure>()),
      );
      expect(captures, 0);
      expect(calls, 0);
      reply = (options) async {
        expect(options.method, 'PUT');
        expect(options.uri.path, '/api/v1/social/location');
        expect(jsonDecode(options.data as String), {
          'latitude': 9.6,
          'longitude': 80.0,
          'consent': true,
        });
        return ResponseBody.fromString('', 204);
      };
      await location.update(consent: true, capture: capture);
      expect(captures, 1);
      reply = (options) async {
        expect(options.method, 'DELETE');
        expect(options.uri.path, '/api/v1/social/location');
        expect(options.data, isNull);
        return ResponseBody.fromString('', 204);
      };
      await location.withdraw();
      expect(calls, 2);
      expect(captures, 1);
    },
  );

  test(
    'Social location admission loss during capture prevents dispatch',
    () async {
      final location = SocialLocationRepository(
        api: api,
        session: session,
        isAuthorized: () => allowed,
      );
      await expectLater(
        location.update(
          consent: true,
          capture: () async {
            session.clearModuleAdmission('social');
            return (latitude: 9.6, longitude: 80.0);
          },
        ),
        throwsA(isA<HandoffFailure>()),
      );
      expect(calls, 0);
    },
  );

  test(
    'C01 exact active match is rechecked before conversation creation',
    () async {
      reply = (options) async {
        if (options.method == 'GET') {
          expect(
            options.uri.path,
            '/api/v1/social/relationships/$_peer/status',
          );
          return _json(200, {
            'hasActiveMatch': true,
            'matchId': _match,
            'matchedAtUtc': '2026-12-01T10:00:00Z',
          });
        }
        expect(options.method, 'POST');
        expect(options.uri.path, '/api/v1/communication/chat/conversations');
        expect(jsonDecode(options.data as String), {
          'module': 'social',
          'conversationId': _match,
          'peerProfileId': _peer,
        });
        return _json(200, {'conversationId': _match, 'module': 'social'});
      };
      final id = await api.prepareSocialMatchConversation(
        session.backendSession!,
        matchId: _match,
        peerProfileId: _peer,
        authorizeAccess: () {},
      );
      expect(id, _match);
      expect(calls, 2);
    },
  );

  test(
    'C01 unmatched, mismatched and revoked scope cannot create chat',
    () async {
      Future<String> prepare() => api.prepareSocialMatchConversation(
        session.backendSession!,
        matchId: _match,
        peerProfileId: _peer,
        authorizeAccess: () {},
      );
      reply = (_) async => _json(200, {
        'hasActiveMatch': false,
        'matchId': null,
        'matchedAtUtc': null,
      });
      await expectLater(prepare(), throwsA(isA<HandoffFailure>()));
      reply = (_) async => _json(200, {
        'hasActiveMatch': true,
        'matchId': _peer,
        'matchedAtUtc': '2026-12-01T10:00:00Z',
      });
      await expectLater(prepare(), throwsA(isA<HandoffFailure>()));
      reply = (_) async {
        session.clearModuleAdmission('social');
        return _json(200, {
          'hasActiveMatch': true,
          'matchId': _match,
          'matchedAtUtc': '2026-12-01T10:00:00Z',
        });
      };
      await expectLater(prepare(), throwsA(isA<HandoffFailure>()));
      expect(calls, 3);
    },
  );

  test(
    'C01 rejects denied or mismatched conversation result without replay',
    () async {
      Future<String> prepare() => api.prepareSocialMatchConversation(
        session.backendSession!,
        matchId: _match,
        peerProfileId: _peer,
        authorizeAccess: () {},
      );
      reply = (options) async => options.method == 'GET'
          ? _json(200, {
              'hasActiveMatch': true,
              'matchId': _match,
              'matchedAtUtc': '2026-12-01T10:00:00Z',
            })
          : _json(403, {'status': 403});
      await expectLater(prepare(), throwsA(isA<HandoffFailure>()));
      reply = (options) async => options.method == 'GET'
          ? _json(200, {
              'hasActiveMatch': true,
              'matchId': _match,
              'matchedAtUtc': '2026-12-01T10:00:00Z',
            })
          : _json(200, {'conversationId': _peer, 'module': 'social'});
      await expectLater(prepare(), throwsA(isA<HandoffFailure>()));
      expect(calls, 4);
    },
  );

  test(
    'B01 Zone discovery and detail use only Social kind 3 and validated projection',
    () async {
      final zones = SocialZoneReadRepository(
        api: api,
        session: session,
        isAuthorized: () => allowed,
      );
      reply = (options) async {
        expect(options.method, 'GET');
        expect(options.uri.path, '/api/v1/groups/discover');
        expect(options.uri.queryParameters, {
          'module': 'social',
          'groupKind': '3',
          'search': 'Music',
          'maximum': '25',
        });
        return _json(200, [
          {
            'id': _peer,
            'module': 'social',
            'groupKind': 3,
            'name': 'Music Zone',
          },
        ]);
      };
      final cards = await zones.discover(search: 'Music');
      expect(cards.single.name, 'Music Zone');
      reply = (options) async {
        expect(options.uri.path, '/api/v1/groups/$_peer');
        expect(options.uri.queryParameters, {
          'module': 'social',
          'groupKind': '3',
        });
        return _json(200, {
          'id': _peer,
          'module': 'social',
          'groupKind': 3,
          'name': 'Music Zone',
          'description': null,
          'isDiscoverable': true,
          'visibility': 'private',
          'revision': 2,
        });
      };
      final details = await zones.details(cards.single.id);
      expect(details.description, isNull);
      expect(details.revision, 2);
    },
  );

  test(
    'B01 rejects cross-module cards and invalidates read after admission loss',
    () async {
      final zones = SocialZoneReadRepository(
        api: api,
        session: session,
        isAuthorized: () => allowed,
      );
      reply = (_) async => _json(200, [
        {
          'id': _peer,
          'module': 'learning',
          'groupKind': 1,
          'name': 'Classroom',
        },
      ]);
      await expectLater(zones.discover(), throwsA(isA<HandoffFailure>()));
      reply = (_) async {
        session.clearModuleAdmission('social');
        return _json(200, []);
      };
      await expectLater(zones.discover(), throwsA(isA<HandoffFailure>()));
      expect(calls, 2);
    },
  );

  test('B02 creates only the Social group contract and requires 201', () async {
    final zones = SocialZoneReadRepository(
      api: api,
      session: session,
      isAuthorized: () => allowed,
    );
    final dto = {
      'id': _peer,
      'module': 'social',
      'groupKind': 3,
      'name': 'Music Zone',
      'description': null,
      'isDiscoverable': false,
      'visibility': 'private',
      'revision': 1,
    };
    reply = (options) async {
      expect(options.method, 'POST');
      expect(options.uri.path, '/api/v1/groups');
      expect(jsonDecode(options.data as String), {
        'module': 'social',
        'groupKind': 3,
        'name': 'Music Zone',
        'description': null,
        'isDiscoverable': false,
        'visibility': 'private',
      });
      return _json(201, dto);
    };
    final created = await zones.create(
      name: 'Music Zone',
      description: null,
      discoverable: false,
      visibility: 'private',
    );
    expect(created.card.id, _peer);
    reply = (_) async => _json(200, dto);
    await expectLater(
      zones.create(
        name: 'Music Zone',
        description: null,
        discoverable: false,
        visibility: 'private',
      ),
      throwsA(isA<HandoffFailure>()),
    );
    expect(calls, 2);
  });

  test(
    'B02 configuration requires host evidence and uses exact revision',
    () async {
      final zones = SocialZoneReadRepository(
        api: api,
        session: session,
        isAuthorized: () => allowed,
      );
      final current = const SocialZoneDetails(
        card: SocialZoneCard(id: _peer, name: 'Music Zone'),
        description: null,
        discoverable: false,
        visibility: 'private',
        revision: 3,
      );
      var host = false;
      Future<SocialZoneDetails> save() => zones.configure(
        current: current,
        name: 'Updated Zone',
        description: null,
        discoverable: true,
        visibility: 'private',
        hasHostAuthority: () => host,
      );
      await expectLater(save(), throwsA(isA<HandoffFailure>()));
      expect(calls, 0);
      host = true;
      reply = (options) async {
        expect(options.method, 'PUT');
        expect(options.uri.path, '/api/v1/groups/$_peer/configuration');
        expect(jsonDecode(options.data as String), {
          'module': 'social',
          'groupKind': 3,
          'name': 'Updated Zone',
          'description': null,
          'isDiscoverable': true,
          'visibility': 'private',
          'expectedRevision': 3,
        });
        return _json(409, {'status': 409, 'code': 'revision_conflict'});
      };
      await expectLater(save(), throwsA(isA<HandoffFailure>()));
      expect(calls, 1);
      reply = (_) async => _json(200, {
        'id': _peer,
        'module': 'social',
        'groupKind': 3,
        'name': 'Updated Zone',
        'description': null,
        'isDiscoverable': true,
        'visibility': 'private',
        'revision': 4,
      });
      expect((await save()).revision, 4);
      expect(calls, 2);
    },
  );

  test(
    'B03 join request checks current state and submits only Social scope',
    () async {
      final zones = SocialZoneReadRepository(
        api: api,
        session: session,
        isAuthorized: () => allowed,
      );
      reply = (options) async {
        if (options.method == 'GET') {
          expect(options.uri.path, '/api/v1/groups/$_peer/participation/me');
          expect(options.uri.queryParameters, {
            'module': 'social',
            'groupKind': '3',
          });
          return _json(200, {
            'groupId': _peer,
            'module': 'social',
            'groupKind': 3,
            'state': 0,
          });
        }
        expect(options.method, 'POST');
        expect(options.uri.path, '/api/v1/groups/$_peer/join-requests');
        expect(jsonDecode(options.data as String), {
          'module': 'social',
          'groupKind': 3,
        });
        return _json(200, {
          'success': true,
          'membershipCreated': false,
          'entityRemoved': false,
        });
      };
      await zones.changeParticipation(
        _peer,
        SocialZoneParticipationOperation.requestJoin,
      );
      expect(calls, 2);
      reply = (_) async => _json(200, {
        'groupId': _peer,
        'module': 'social',
        'groupKind': 3,
        'state': 2,
      });
      expect(await zones.participation(_peer), SocialZoneParticipation.pending);
      await expectLater(
        zones.changeParticipation(
          _peer,
          SocialZoneParticipationOperation.requestJoin,
        ),
        throwsA(isA<HandoffFailure>()),
      );
      expect(calls, 4);
    },
  );

  test(
    'B03 rejects wrong group and prevents mutation following module loss',
    () async {
      final zones = SocialZoneReadRepository(
        api: api,
        session: session,
        isAuthorized: () => allowed,
      );
      reply = (_) async => _json(200, {
        'groupId': _match,
        'module': 'social',
        'groupKind': 3,
        'state': 1,
      });
      await expectLater(
        zones.participation(_peer),
        throwsA(isA<HandoffFailure>()),
      );
      reply = (_) async {
        session.clearModuleAdmission('social');
        return _json(200, {
          'groupId': _peer,
          'module': 'social',
          'groupKind': 3,
          'state': 1,
        });
      };
      await expectLater(
        zones.changeParticipation(
          _peer,
          SocialZoneParticipationOperation.leave,
        ),
        throwsA(isA<HandoffFailure>()),
      );
      expect(calls, 2);
    },
  );

  test(
    'B03 cancel and leave use canonical endpoints; false success is rejected',
    () async {
      final zones = SocialZoneReadRepository(
        api: api,
        session: session,
        isAuthorized: () => allowed,
      );
      reply = (options) async {
        if (options.method == 'GET')
          return _json(200, {
            'groupId': _peer,
            'module': 'social',
            'groupKind': 3,
            'state': 2,
          });
        expect(options.uri.path, '/api/v1/groups/$_peer/join-requests/cancel');
        expect(jsonDecode(options.data as String), {
          'module': 'social',
          'groupKind': 3,
        });
        return _json(200, {
          'success': false,
          'membershipCreated': false,
          'entityRemoved': false,
        });
      };
      await expectLater(
        zones.changeParticipation(
          _peer,
          SocialZoneParticipationOperation.cancelJoin,
        ),
        throwsA(isA<HandoffFailure>()),
      );
      reply = (options) async {
        if (options.method == 'GET')
          return _json(200, {
            'groupId': _peer,
            'module': 'social',
            'groupKind': 3,
            'state': 1,
          });
        expect(options.uri.path, '/api/v1/groups/$_peer/leave');
        return _json(200, {
          'success': true,
          'membershipCreated': false,
          'entityRemoved': true,
        });
      };
      final left = await zones.changeParticipation(
        _peer,
        SocialZoneParticipationOperation.leave,
      );
      expect(left.entityRemoved, isTrue);
      expect(calls, 4);
    },
  );

  test(
    'B04 uses opaque host requests and independently refreshes before decision',
    () async {
      final zones = SocialZoneReadRepository(
        api: api,
        session: session,
        isAuthorized: () => allowed,
      );
      reply = (options) async {
        if (options.method == 'GET') {
          expect(options.uri.path, '/api/v1/groups/$_peer/admissions');
          expect(options.uri.queryParameters, {
            'module': 'social',
            'groupKind': '3',
            'maximum': '25',
          });
          return _json(200, [
            {'requestId': _match, 'requestedAtUtc': '2026-12-01T10:00:00Z'},
          ]);
        }
        expect(options.method, 'POST');
        expect(options.uri.path, '/api/v1/groups/$_peer/admissions');
        expect(jsonDecode(options.data as String), {
          'module': 'social',
          'groupKind': 3,
          'requestId': _match,
          'approve': true,
        });
        return _json(200, {
          'success': true,
          'membershipCreated': true,
          'entityRemoved': false,
        });
      };
      final requests = await zones.pendingAdmissions(_peer);
      expect(requests.single.requestId, _match);
      await zones.decideAdmission(_peer, _match, approve: true);
      expect(calls, 3);
    },
  );

  test(
    'B04 denied host read and stale handle prevent decision dispatch',
    () async {
      final zones = SocialZoneReadRepository(
        api: api,
        session: session,
        isAuthorized: () => allowed,
      );
      reply = (_) async => _json(403, {'status': 403});
      await expectLater(
        zones.decideAdmission(_peer, _match, approve: false),
        throwsA(isA<HandoffFailure>()),
      );
      expect(calls, 1);
      reply = (_) async => _json(200, []);
      await expectLater(
        zones.decideAdmission(_peer, _match, approve: false),
        throwsA(isA<HandoffFailure>()),
      );
      expect(calls, 2);
      reply = (_) async {
        session.clearModuleAdmission('social');
        return _json(200, [
          {'requestId': _match, 'requestedAtUtc': '2026-12-01T10:00:00Z'},
        ]);
      };
      await expectLater(
        zones.decideAdmission(_peer, _match, approve: false),
        throwsA(isA<HandoffFailure>()),
      );
      expect(calls, 3);
    },
  );

  test(
    'B04 rejects unexpected identity fields and false decision success',
    () async {
      final zones = SocialZoneReadRepository(
        api: api,
        session: session,
        isAuthorized: () => allowed,
      );
      reply = (_) async => _json(200, [
        {
          'requestId': _match,
          'requestedAtUtc': '2026-12-01T10:00:00Z',
          'applicantProfileId': _peer,
        },
      ]);
      await expectLater(
        zones.pendingAdmissions(_peer),
        throwsA(isA<HandoffFailure>()),
      );
      reply = (options) async => options.method == 'GET'
          ? _json(200, [
              {'requestId': _match, 'requestedAtUtc': '2026-12-01T10:00:00Z'},
            ])
          : _json(200, {
              'success': false,
              'membershipCreated': false,
              'entityRemoved': false,
            });
      await expectLater(
        zones.decideAdmission(_peer, _match, approve: false),
        throwsA(isA<HandoffFailure>()),
      );
      expect(calls, 3);
    },
  );

  test(
    'B05 Hobbies adapter is inaccessible from Social and rejects cross-module projections',
    () async {
      final denied = HobbiesSharedGroupsRepository(
        api: api,
        session: session,
        isAuthorized: () => allowed,
      );
      await expectLater(
        denied.execute(SharedGroupOperation.discover),
        throwsA(isA<HandoffFailure>()),
      );
      expect(calls, 0);
      session.setModuleAdmission(
        owner: session.backendSession!,
        module: 'hobbies',
        authorized: true,
        setActive: true,
      );
      final clubs = HobbiesSharedGroupsRepository(
        api: api,
        session: session,
        isAuthorized: () => allowed,
      );
      reply = (options) async {
        expect(options.method, 'GET');
        expect(options.uri.path, '/api/v1/groups/discover');
        expect(options.uri.queryParameters, {
          'module': 'hobbies',
          'groupKind': '2',
          'search': '',
          'maximum': '25',
        });
        return _json(200, [
          {
            'id': _peer,
            'module': 'hobbies',
            'groupKind': 2,
            'name': 'Music Club',
          },
        ]);
      };
      final rows = await clubs.execute(SharedGroupOperation.discover) as List;
      expect(rows.single['name'], 'Music Club');
      reply = (_) async => _json(200, [
        {
          'id': _peer,
          'module': 'social',
          'groupKind': 3,
          'name': 'Wrong scope',
        },
      ]);
      await expectLater(
        clubs.execute(SharedGroupOperation.discover),
        throwsA(isA<HandoffFailure>()),
      );
      expect(calls, 2);
      session.setActiveModule('social');
      await expectLater(
        clubs.execute(SharedGroupOperation.discover),
        throwsA(isA<HandoffFailure>()),
      );
      expect(calls, 2);
    },
  );

  test(
    'B05 creation uses fixed Club kind and server-confirmed status',
    () async {
      session.setModuleAdmission(
        owner: session.backendSession!,
        module: 'hobbies',
        authorized: true,
        setActive: true,
      );
      final clubs = HobbiesSharedGroupsRepository(
        api: api,
        session: session,
        isAuthorized: () => allowed,
      );
      final dto = {
        'id': _peer,
        'module': 'hobbies',
        'groupKind': 2,
        'name': 'Music Club',
        'description': null,
        'isDiscoverable': false,
        'visibility': 'private',
        'revision': 1,
      };
      Future<Object> create() => clubs.execute(
        SharedGroupOperation.create,
        name: 'Music Club',
        discoverable: false,
        visibility: 'private',
      );
      reply = (options) async {
        expect(options.method, 'POST');
        expect(options.uri.path, '/api/v1/groups');
        expect(jsonDecode(options.data as String), {
          'module': 'hobbies',
          'groupKind': 2,
          'name': 'Music Club',
          'description': null,
          'isDiscoverable': false,
          'visibility': 'private',
        });
        return _json(201, dto);
      };
      expect((await create() as Map)['id'], _peer);
      reply = (_) async => _json(200, dto);
      await expectLater(create(), throwsA(isA<HandoffFailure>()));
      expect(calls, 2);
    },
  );

  test(
    'B05 no mutation replay after conflict or revoked Hobbies scope',
    () async {
      session.setModuleAdmission(
        owner: session.backendSession!,
        module: 'hobbies',
        authorized: true,
        setActive: true,
      );
      final clubs = HobbiesSharedGroupsRepository(
        api: api,
        session: session,
        isAuthorized: () => allowed,
      );
      reply = (options) async {
        expect(options.method, 'POST');
        expect(options.uri.path, '/api/v1/groups/$_peer/admissions');
        expect(jsonDecode(options.data as String), {
          'module': 'hobbies',
          'groupKind': 2,
          'requestId': _match,
          'approve': true,
        });
        return _json(409, {'status': 409, 'code': 'group_capacity'});
      };
      await expectLater(
        clubs.execute(
          SharedGroupOperation.decideAdmission,
          groupId: _peer,
          requestId: _match,
          approve: true,
        ),
        throwsA(isA<HandoffFailure>()),
      );
      expect(calls, 1);
      reply = (_) async {
        session.clearModuleAdmission('hobbies');
        return _json(200, []);
      };
      await expectLater(
        clubs.execute(SharedGroupOperation.admissions, groupId: _peer),
        throwsA(isA<HandoffFailure>()),
      );
      expect(calls, 2);
    },
  );

  test(
    'C01 HTTP history is bounded and scoped; send requires exact canonical creation',
    () async {
      final owner = session.backendSession!;
      reply = (options) async {
        expect(
          options.uri.path,
          '/api/v1/communication/chat/conversations/$_match/messages',
        );
        if (options.method == 'GET') {
          expect(options.uri.queryParameters, {
            'module': 'social',
            'limit': '50',
          });
          return _json(200, []);
        }
        expect(jsonDecode(options.data as String), {
          'module': 'social',
          'messageId': _peer,
          'text': 'hello',
        });
        return _json(201, {
          'module': 'social',
          'conversationId': _match,
          'messageId': _peer,
          'text': 'hello',
          'createdAtUtc': '2026-12-01T10:00:00Z',
        });
      };
      expect(
        await api.readSocialMatchMessages(
          owner,
          conversationId: _match,
          authorizeAccess: () {},
        ),
        isEmpty,
      );
      expect(
        (await api.sendSocialMatchMessage(
          owner,
          conversationId: _match,
          messageId: _peer,
          text: 'hello',
          authorizeAccess: () {},
        ))['messageId'],
        _peer,
      );
      expect(calls, 2);
    },
  );

  test(
    'C01 HTTP send does not replay after denial or accept a foreign conversation',
    () async {
      final owner = session.backendSession!;
      Future<Map<String, Object?>> send() => api.sendSocialMatchMessage(
        owner,
        conversationId: _match,
        messageId: _peer,
        text: 'hello',
        authorizeAccess: () {},
      );
      reply = (_) async => _json(401, {'status': 401});
      await expectLater(send(), throwsA(isA<HandoffFailure>()));
      reply = (_) async => _json(201, {
        'module': 'social',
        'conversationId': _peer,
        'messageId': _peer,
        'text': 'hello',
        'createdAtUtc': '2026-12-01T10:00:00Z',
      });
      await expectLater(send(), throwsA(isA<HandoffFailure>()));
      expect(calls, 2);
      session.clearModuleAdmission('social');
      await expectLater(send(), throwsA(isA<HandoffFailure>()));
      expect(calls, 2);
    },
  );

  test('Explore sends only scoped query and maps approved fields', () async {
    reply = (options) async {
      expect(options.method, 'GET');
      expect(options.uri.path, '/api/v1/social/explore');
      expect(options.uri.queryParameters, {
        'rotationOffset': '2',
        'limit': '10',
      });
      expect(options.headers['Authorization'], 'Bearer controlled.jwt.token');
      return _json(200, [_card()]);
    };
    final result = await repository.getExploreFeed(
      rotationOffset: 2,
      limit: 10,
    );
    expect(result.isSuccess, isTrue);
    expect(result.data!.single.id, _peer);
    expect(result.data!.single.age, 24);
    expect(result.data!.single.photoUrls, isEmpty);
    expect(result.data!.single.approximateDistanceKm, isNull);
  });

  test(
    'adult evidence and active module are required before dispatch',
    () async {
      allowed = false;
      expect(
        (await repository.getExploreFeed()).failureType,
        DiscoveryFailureType.unauthorized,
      );
      allowed = true;
      session.setActiveModule('learning');
      expect(
        (await repository.getExploreFeed()).failureType,
        DiscoveryFailureType.unauthorized,
      );
      expect(calls, 0);
    },
  );

  test('underage or duplicate cards never become candidates', () async {
    reply = (_) async => _json(200, [_card(age: 17)]);
    expect(
      (await repository.getExploreFeed()).failureType,
      DiscoveryFailureType.unknown,
    );
    reply = (_) async => _json(200, [_card(), _card()]);
    expect(
      (await repository.getExploreFeed()).failureType,
      DiscoveryFailureType.unknown,
    );
  });

  test('admission loss discards in-flight response', () async {
    reply = (_) async {
      session.clearModuleAdmission('social');
      return _json(200, [_card()]);
    };
    expect(
      (await repository.getExploreFeed()).failureType,
      DiscoveryFailureType.unauthorized,
    );
  });

  test('Like sends confidential interest without fabricated consent', () async {
    reply = (options) async {
      expect(options.method, 'POST');
      expect(options.uri.path, '/api/v1/social/relationships/interest');
      expect(jsonDecode(options.data as String), {
        'targetProfileId': _peer,
        'isPositive': true,
      });
      return _json(200, {
        'success': true,
        'matchCreated': true,
        'matchId': _match,
        'visibleState': 'Matched',
      });
    };
    final result = await repository.recordInterest(
      targetProfileId: _peer,
      isPositive: true,
    );
    expect(result.isSuccess, isTrue);
    expect(result.data!.matchId, _match);
  });

  test(
    'explicit disclosure obtains validated evidence before a single positive write',
    () async {
      final paths = <String>[];
      reply = (options) async {
        paths.add(options.uri.path);
        expect(options.method, 'POST');
        final body = jsonDecode(options.data as String);
        if (paths.length == 1) {
          expect(body, {
            'policyVersion': AndrilApiClient.socialDisclosurePolicy,
            'acknowledged': true,
          });
          return _json(200, {
            'acknowledgementId': _match,
            'policyVersion': AndrilApiClient.socialDisclosurePolicy,
            'acknowledgedAtUtc': '2026-12-01T12:00:00Z',
            'notice': AndrilApiClient.socialDisclosureNotice,
          });
        }
        expect(body, {
          'targetProfileId': _peer,
          'isPositive': true,
          'disclosureAcknowledgementId': _match,
          'disclosurePolicyVersion': AndrilApiClient.socialDisclosurePolicy,
        });
        return _json(200, {
          'success': true,
          'matchCreated': false,
          'matchId': null,
          'visibleState': 'PendingUnilateral',
        });
      };
      final result = await repository.recordDisclosedInterest(
        targetProfileId: _peer,
        authorizeDecision: () {},
      );
      expect(result.isSuccess, isTrue);
      expect(paths, [
        '/api/v1/social/relationships/disclosure-acknowledgements',
        '/api/v1/social/relationships/interest',
      ]);
    },
  );

  test('invalid acknowledgement never sends a like', () async {
    reply = (_) async => _json(200, {
      'acknowledgementId': _match,
      'policyVersion': 'stale-policy',
      'acknowledgedAtUtc': '2026-12-01T12:00:00Z',
      'notice': AndrilApiClient.socialDisclosureNotice,
    });
    expect(
      (await repository.recordDisclosedInterest(
        targetProfileId: _peer,
        authorizeDecision: () {},
      )).failureType,
      DiscoveryFailureType.unknown,
    );
    expect(calls, 1);
  });

  test(
    'admission loss between acknowledgement and like prevents disclosure',
    () async {
      reply = (_) async {
        session.clearModuleAdmission('social');
        return _json(200, {
          'acknowledgementId': _match,
          'policyVersion': AndrilApiClient.socialDisclosurePolicy,
          'acknowledgedAtUtc': '2026-12-01T12:00:00Z',
          'notice': AndrilApiClient.socialDisclosureNotice,
        });
      };
      expect(
        (await repository.recordDisclosedInterest(
          targetProfileId: _peer,
          authorizeDecision: () {},
        )).failureType,
        DiscoveryFailureType.unauthorized,
      );
      expect(calls, 1);
    },
  );

  test(
    'failed acknowledgement is not retried or converted into confidential like',
    () async {
      reply = (_) async => _json(503, {'status': 503});
      expect(
        (await repository.recordDisclosedInterest(
          targetProfileId: _peer,
          authorizeDecision: () {},
        )).failureType,
        DiscoveryFailureType.serviceUnavailable,
      );
      expect(calls, 1);
    },
  );

  test(
    'matching preferences commit full scoped replacement without account language mutation',
    () async {
      reply = (options) async {
        expect(options.method, 'PUT');
        expect(options.uri.path, '/api/v1/social/matching/preferences');
        expect(options.headers['Authorization'], 'Bearer controlled.jwt.token');
        expect(jsonDecode(options.data as String), {
          'discoverable': false,
          'showMe': 'All',
          'minAge': 18,
          'maxAge': 99,
          'minDistanceKm': 5,
          'maxDistanceKm': 150,
          'languages': ['Tamil'],
          'connectionGoals': ['Friendship'],
        });
        return ResponseBody.fromString('', 204);
      };
      final draft = SocialPreferencesModel(
        maxDistanceKm: 150,
        languages: ['Tamil'],
        relationshipGoals: ['Friendship'],
      );
      final saved = await repository.saveMatchingPreferences(
        draft,
        minDistanceKm: 5,
        discoverable: false,
        authorizeSave: () {},
      );
      expect(saved.isSuccess, isTrue);
      expect(saved.data, draft);
      expect(calls, 1);
    },
  );

  test(
    'invalid matching range does not dispatch; denied write is never replayed',
    () async {
      final draft = SocialPreferencesModel(maxDistanceKm: 30);
      expect(
        (await repository.saveMatchingPreferences(
          draft,
          minDistanceKm: 40,
          discoverable: false,
          authorizeSave: () {},
        )).failureType,
        DiscoveryFailureType.badRequest,
      );
      expect(calls, 0);
      reply = (_) async => _json(401, {'status': 401});
      expect(
        (await repository.saveMatchingPreferences(
          draft,
          minDistanceKm: 0,
          discoverable: true,
          authorizeSave: () {},
        )).failureType,
        DiscoveryFailureType.unauthorized,
      );
      expect(calls, 1);
    },
  );

  test(
    'matching save discards stale scope after commit acknowledgement',
    () async {
      reply = (_) async {
        session.clearModuleAdmission('social');
        return ResponseBody.fromString('', 204);
      };
      expect(
        (await repository.saveMatchingPreferences(
          SocialPreferencesModel(),
          minDistanceKm: 0,
          discoverable: false,
          authorizeSave: () {},
        )).failureType,
        DiscoveryFailureType.unauthorized,
      );
    },
  );

  test(
    'Pass cannot manufacture a match; denied mutations are not replayed',
    () async {
      reply = (_) async => _json(200, {
        'success': true,
        'matchCreated': true,
        'matchId': _match,
        'visibleState': 'Matched',
      });
      expect(
        (await repository.recordInterest(
          targetProfileId: _peer,
          isPositive: false,
        )).failureType,
        DiscoveryFailureType.unknown,
      );
      reply = (_) async => _json(401, {'status': 401});
      expect(
        (await repository.recordInterest(
          targetProfileId: _peer,
          isPositive: true,
        )).failureType,
        DiscoveryFailureType.unauthorized,
      );
      expect(calls, 2);
    },
  );

  test(
    'evaluates live C02 contextual recommendation and enforces no-store and admission',
    () async {
      const conv = '11111111-1111-4111-8111-111111111111';
      const op = '22222222-2222-4222-8222-222222222222';
      const sess = '33333333-3333-4333-8333-333333333333';
      const mod = '44444444-4444-4444-8444-444444444444';
      const rev = '55555555-5555-4555-8555-555555555555';
      const att = '66666666-6666-4666-8666-666666666666';
      const ref = SocialContextualConsentReference(
        conversationId: conv,
        operationId: op,
        sessionEpoch: sess,
        moduleEpoch: mod,
      );
      reply = (_) async => _json(200, {'delivered': true, 'suppressed': false});
      final ok = await api.evaluateSocialContextualRecommendation(
        session.backendSession!,
        reference: ref,
        consentRevision: rev,
        attemptId: att,
        authorizeAccess: () {},
      );
      expect(ok.delivered, isTrue);
      expect(ok.suppressed, isFalse);

      reply = (_) async => _json(503, {'title': 'unavailable'});
      await expectLater(
        api.evaluateSocialContextualRecommendation(
          session.backendSession!,
          reference: ref,
          consentRevision: rev,
          attemptId: att,
          authorizeAccess: () {},
        ),
        throwsA(
          isA<HandoffFailure>().having(
            (e) => e.issue,
            'issue',
            HandoffIssue.unavailable,
          ),
        ),
      );

      reply = (_) async {
        session.clearModuleAdmission('social');
        return _json(200, {'delivered': true, 'suppressed': false});
      };
      await expectLater(
        api.evaluateSocialContextualRecommendation(
          session.backendSession!,
          reference: ref,
          consentRevision: rev,
          attemptId: att,
          authorizeAccess: () {},
        ),
        throwsA(
          isA<HandoffFailure>().having(
            (e) => e.issue,
            'issue',
            HandoffIssue.forbidden,
          ),
        ),
      );
    },
  );

  testWidgets(
    'SocialContextualConsentPanel invokes evaluateSocialContextualRecommendation after Allow',
    (tester) async {
      const consentRev = '77777777-7777-4777-8777-777777777777';
      final seenPaths = <String>[];
      reply = (r) async {
        seenPaths.add(r.uri.path);
        return switch (r.uri.path) {
          '/api/v1/social/ai/contextual/context/acquire' => _json(
            200,
            acquiredOffer(),
          ),
          '/api/v1/social/ai/contextual/consent/decision' => _json(200, {
            'outcome': 'DecisionRecorded',
            'state': 'GrantedUnused',
            'revision': consentRev,
          }),
          '/api/v1/social/ai/contextual/recommendations/evaluate' => _json(
            200,
            {'delivered': true, 'suppressed': false},
          ),
          _ => _json(404, {}),
        };
      };
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: SocialContextualConsentPanel(
                api: api,
                session: session,
                liveEvaluationEnabled: true,
                authorizationChanges: session,
                isAuthorized: () => true,
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(const Key('c02-acquire')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('c02-allow')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('c02-evaluate-live')), findsOneWidget);
      await tester.tap(find.byKey(const Key('c02-evaluate-live')));
      await tester.pumpAndSettle();
      expect(seenPaths, [
        '/api/v1/social/ai/contextual/context/acquire',
        '/api/v1/social/ai/contextual/consent/decision',
        '/api/v1/social/ai/contextual/recommendations/evaluate',
      ]);
      expect(find.text('Synthetic suggestion delivered.'), findsOneWidget);
    },
  );
}
