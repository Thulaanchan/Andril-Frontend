import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:andril_mobile/app/bootstrap/authenticated_hobbies_boundary.dart';
import 'package:andril_mobile/app/bootstrap/authenticated_learning_boundary.dart';
import 'package:andril_mobile/app/bootstrap/authenticated_social_boundary.dart';
import 'package:andril_mobile/app/router/routes/social/social_router.dart';
import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/shared_core/account/account_handoff_controller.dart';
import 'package:andril_mobile/shared_core/account/data/account_repository.dart';
import 'package:andril_mobile/shared_core/account/data/module_profile_binding.dart';
import 'package:andril_mobile/shared_core/module_profile_setup/data/repositories/api_module_profile_repository.dart';
import 'package:andril_mobile/shared_core/module_profile_setup/domain/models/module_profile_draft.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../authentication/foundation_fakes.dart';

const _accountJson = {
  'accountId': '10213243-5465-7687-98a9-bacbdcedfe0f',
  'createdAtUtc': '2026-11-22T03:00:00+00:00',
  'updatedAtUtc': '2026-11-22T03:00:00+00:00',
};

const _progressJson = {
  'identityVerified': true,
  'accountInitialized': true,
  'demographicsComplete': true,
  'currentPoliciesAccepted': true,
  'starterModuleSelected': true,
  'privateProfileComplete': true,
};

Map<String, Object?> _statusJson(String module) => {
      'nextStep': 'profile_setup',
      'progress': _progressJson,
      'selectedModule': module,
      'blockingDependency': null,
      'onboardingComplete': true,
      'moduleHomeAuthorized': false,
    };

Map<String, Object?> _profileJson(
  String module, {
  String profileId = '20213243-5465-7687-98a9-bacbdcedfe0f',
  String displayName = 'AndrilMember',
}) =>
    {
      'profileId': profileId,
      'module': module,
      'displayName': displayName,
      'bio': 'Verified member bio',
      'visibility': 'private',
      'createdAtUtc': '2026-11-22T03:05:00+00:00',
    };

AppConfig _testConfig() => AppConfig.fromValues(
      environment: 'development',
      supabaseUrl: 'https://synthetic.supabase.co',
      publicKey: 'sb_publishable_synthetic',
      apiBaseUrl: 'https://andril.invalid:8443/',
    );

ResponseBody _jsonResponse(int status, Object? payload) =>
    ResponseBody.fromString(
      payload == null ? '' : jsonEncode(payload),
      status,
      headers: const {
        'content-type': ['application/json'],
      },
    );

class _FakeBackendSource extends FakeSessionSource
    implements BackendSessionSource {
  _FakeBackendSource()
      : super(
          restored: const SessionEvent(SessionEventKind.initial, subject: 'U1'),
        );

  @override
  BackendCredential? backendCredential = BackendCredential(
    'U1',
    'fake.jwt.token',
    emailConfirmed: true,
    expiresAtUtc: DateTime.now().toUtc().add(const Duration(hours: 1)),
  );

  @override
  Future<void> refreshBackendCredential(BackendCredential rejected) async {}
}

class _CallbackAdapter implements HttpClientAdapter {
  _CallbackAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;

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

Future<(SessionController, AndrilApiClient)> _createSessionAndClient(
  Future<ResponseBody> Function(RequestOptions options) handler,
) async {
  final source = _FakeBackendSource();
  final session = SessionController(source);
  await session.start();
  final api = AndrilApiClient(
    _testConfig(),
    session,
    adapter: _CallbackAdapter(handler),
  );
  return (session, api);
}

Future<void> _pumpFrame(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

void main() {
  group('ApiModuleProfileRepository', () {
    test('submits profile, checks display name, loads locations, and reads profile',
        () async {
      final calls = <String>[];
      final (session, api) = await _createSessionAndClient((options) async {
        calls.add('${options.method} ${options.uri.path}?${options.uri.query}');
        if (options.method == 'POST' &&
            options.uri.path == '/api/v1/account/profiles/hobbies/submit') {
          final raw = options.data;
          final data = raw is String
              ? jsonDecode(raw) as Map<String, Object?>
              : raw as Map<String, Object?>;
          expect(data['displayName'], 'CraftExplorer');
          expect(data['bio'], 'Pottery & sketching');
          expect(data['locationCity'], 'Colombo');
          return _jsonResponse(200, {
            ..._profileJson('hobbies', displayName: 'CraftExplorer'),
            'handoffRoute': '/hobbies/preferences',
          });
        }
        if (options.method == 'GET' &&
            options.uri.path == '/api/v1/account/profiles/hobbies') {
          return _jsonResponse(
            200,
            _profileJson('hobbies', displayName: 'CraftExplorer'),
          );
        }
        if (options.method == 'GET' &&
            options.uri.path ==
                '/api/v1/account/profiles/hobbies/display-name/availability') {
          expect(options.uri.queryParameters['name'], 'CraftExplorer');
          return _jsonResponse(200, {'available': true});
        }
        if (options.method == 'GET' &&
            options.uri.path == '/api/v1/account/locations') {
          return _jsonResponse(200, [
            {'city': 'Colombo'},
            {'name': 'Kandy'},
          ]);
        }
        return _jsonResponse(404, {'title': 'Not Found'});
      });
      addTearDown(session.dispose);
      addTearDown(api.close);

      final repo = ApiModuleProfileRepository(api, session);
      final submitResult = await repo.submitProfile(
        const ModuleProfileDraft(
          moduleId: 'hobbies',
          displayName: 'CraftExplorer',
          aboutMe: 'Pottery & sketching',
          location: 'Colombo',
        ),
      );
      expect(submitResult.isSuccess, isTrue);
      expect(submitResult.nextRoute, '/hobbies/preferences');

      final fetched = await repo.getProfile('hobbies');
      expect(fetched, isNotNull);
      expect(fetched!.displayName, 'CraftExplorer');
      expect(fetched.aboutMe, 'Verified member bio');

      final available =
          await repo.checkDisplayNameAvailability('hobbies', 'CraftExplorer');
      expect(available, isTrue);

      final locations = await repo.loadProfileLocations();
      expect(locations, ['Colombo', 'Kandy']);
      expect(calls.length, 4);
    });

    test('maps 409 conflict and 400 validation errors to user-safe failures',
        () async {
      var nextStatus = 409;
      final (session, api) = await _createSessionAndClient((options) async {
        return _jsonResponse(nextStatus, {'title': 'Validation error'});
      });
      addTearDown(session.dispose);
      addTearDown(api.close);

      final repo = ApiModuleProfileRepository(api, session);
      final conflict = await repo.submitProfile(
        const ModuleProfileDraft(moduleId: 'social', displayName: 'TakenName'),
      );
      expect(conflict.isSuccess, isFalse);
      expect(conflict.errorMessage, contains('already in use'));

      nextStatus = 400;
      final badRequest = await repo.submitProfile(
        const ModuleProfileDraft(moduleId: 'social', displayName: 'x'),
      );
      expect(badRequest.isSuccess, isFalse);
      expect(badRequest.errorMessage, contains('check your display name'));
    });
  });

  group('ModuleProfileBinding & AccountHandoffController', () {
    test('rejects mismatched module or invalid UUID in ModuleProfileBinding',
        () async {
      final (session, api) = await _createSessionAndClient(
        (_) async => _jsonResponse(200, _accountJson),
      );
      addTearDown(session.dispose);
      addTearDown(api.close);

      final account = Account.fromJson(_accountJson);
      final owner = session.backendSession!;

      expect(
        () => ModuleProfileBinding.fromJson(
          _profileJson('learning'),
          expectedModule: 'hobbies',
          owner: owner,
          account: account,
        ),
        throwsA(isA<HandoffFailure>()),
      );

      expect(
        () => ModuleProfileBinding.fromJson(
          _profileJson('hobbies', profileId: 'not-a-uuid'),
          expectedModule: 'hobbies',
          owner: owner,
          account: account,
        ),
        throwsA(isA<HandoffFailure>()),
      );

      final valid = ModuleProfileBinding.fromJson(
        _profileJson('hobbies'),
        expectedModule: 'hobbies',
        owner: owner,
        account: account,
      );
      expect(valid.module, 'hobbies');
      expect(valid.isCurrent(session), isTrue);
    });

    test('loads hobbiesProfile when selectedModule is hobbies', () async {
      final (session, api) = await _createSessionAndClient((options) async {
        switch (options.uri.path) {
          case '/api/v1/account/me':
            return _jsonResponse(200, _accountJson);
          case '/api/v1/onboarding/status':
            return _jsonResponse(200, _statusJson('hobbies'));
          case '/api/v1/account/profiles/hobbies':
            return _jsonResponse(200, _profileJson('hobbies'));
          default:
            return _jsonResponse(404, {'title': 'Not Found'});
        }
      });
      addTearDown(session.dispose);

      final handoff = AccountHandoffController(
        session,
        api,
        loadExtendedModuleBindings: true,
      );
      addTearDown(handoff.dispose);
      await handoff.retry();

      expect(handoff.failure, isNull);
      expect(handoff.hobbiesProfile, isNotNull);
      expect(handoff.hobbiesProfile!.module, 'hobbies');
      expect(handoff.learningHome, isNull);
      expect(handoff.socialProfile, isNull);
    });

    test('loads socialProfile and starter-module eligibility when selectedModule is social',
        () async {
      final (session, api) = await _createSessionAndClient((options) async {
        switch (options.uri.path) {
          case '/api/v1/account/me':
            return _jsonResponse(200, _accountJson);
          case '/api/v1/onboarding/status':
            return _jsonResponse(200, _statusJson('social'));
          case '/api/v1/account/profiles/social':
            return _jsonResponse(200, _profileJson('social'));
          case '/api/v1/account/starter-module':
            return _jsonResponse(200, {
              'modules': [
                {'module': 'social', 'ageEligible': true},
              ],
              'membership': {'module': 'social', 'socialOptIn': true},
            });
          default:
            return _jsonResponse(404, {'title': 'Not Found'});
        }
      });
      addTearDown(session.dispose);

      final handoff = AccountHandoffController(
        session,
        api,
        loadExtendedModuleBindings: true,
      );
      addTearDown(handoff.dispose);
      await handoff.retry();

      expect(handoff.failure, isNull);
      expect(handoff.socialProfile, isNotNull);
      expect(handoff.socialAdultEligible, isTrue);
      expect(handoff.socialOptedIn, isTrue);
      expect(handoff.hobbiesProfile, isNull);
      expect(handoff.learningHome, isNull);
    });
  });

  group('Module Boundaries, Fail-Closed Guards, Isolation & Resumption', () {
    testWidgets(
        'AuthenticatedHobbiesBoundary fails closed when moduleHomeAuthorized is false and opens when authorized',
        (tester) async {
      late SessionController session;
      late AndrilApiClient api;
      late AccountHandoffController handoff;
      await tester.runAsync(() async {
        final pair = await _createSessionAndClient((options) async {
          final path = options.uri.path;
          if (path.contains('flight-points/balance')) {
            return _jsonResponse(200, {'currentBalance': 120});
          }
          if (path.contains('/hobbies/people')) {
            return _jsonResponse(200, {'people': []});
          }
          switch (path) {
            case '/api/v1/account/me':
              return _jsonResponse(200, _accountJson);
            case '/api/v1/onboarding/status':
              return _jsonResponse(200, _statusJson('hobbies'));
            case '/api/v1/account/profiles/hobbies':
              return _jsonResponse(200, _profileJson('hobbies'));
            default:
              return _jsonResponse(404, {'title': 'Not Found'});
          }
        });
        session = pair.$1;
        api = pair.$2;
        handoff = AccountHandoffController(
          session,
          api,
          loadExtendedModuleBindings: true,
        );
        await handoff.retry();
      });
      addTearDown(() async {
        api.close();
        handoff.dispose();
        session.dispose();
      });

      await tester.pumpWidget(
        MaterialApp(
          home: AuthenticatedHobbiesBoundary(
            session: session,
            handoff: handoff,
            onboardingHome: const Text('ONBOARDING_FALLBACK'),
          ),
        ),
      );
      await _pumpFrame(tester);
      expect(find.textContaining('setup required'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      final owner = session.backendSession!;
      session.setActiveModule('hobbies');
      session.setModuleAdmission(
        owner: owner,
        module: 'hobbies',
        authorized: true,
        setActive: true,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: AuthenticatedHobbiesBoundary(
            session: session,
            handoff: handoff,
            onboardingHome: const Text('ONBOARDING_FALLBACK'),
            isHomeAuthorized: (_, __) => true,
          ),
        ),
      );
      await _pumpFrame(tester);
      expect(find.text('Access Restricted'), findsNothing);
      expect(find.text('ONBOARDING_FALLBACK'), findsNothing);
    });

    testWidgets(
        'AuthenticatedSocialBoundary enforces 18+, opt-in, and backend moduleHomeAuthorized',
        (tester) async {
      var ageEligible = false;
      var socialOptIn = false;
      late SessionController session;
      late AndrilApiClient api;
      late AccountHandoffController handoff;
      await tester.runAsync(() async {
        final pair = await _createSessionAndClient((options) async {
          switch (options.uri.path) {
            case '/api/v1/account/me':
              return _jsonResponse(200, _accountJson);
            case '/api/v1/onboarding/status':
              return _jsonResponse(200, _statusJson('social'));
            case '/api/v1/account/profiles/social':
              return _jsonResponse(200, _profileJson('social'));
            case '/api/v1/account/starter-module':
              return _jsonResponse(200, {
                'modules': [
                  {'module': 'social', 'ageEligible': ageEligible},
                ],
                'membership': {'module': 'social', 'socialOptIn': socialOptIn},
              });
            default:
              return _jsonResponse(404, {'title': 'Not Found'});
          }
        });
        session = pair.$1;
        api = pair.$2;
        handoff = AccountHandoffController(
          session,
          api,
          loadExtendedModuleBindings: true,
        );
        await handoff.retry();
      });
      addTearDown(() async {
        api.close();
        handoff.dispose();
        session.dispose();
      });

      await tester.pumpWidget(
        MaterialApp(
          home: AuthenticatedSocialBoundary(
            session: session,
            handoff: handoff,
            onboardingHome: const Text('ONBOARDING_FALLBACK'),
            isHomeAuthorized: (_, __) => true,
          ),
        ),
      );
      await _pumpFrame(tester);
      expect(find.byType(SocialAccessDeniedScreen), findsOneWidget);

      ageEligible = true;
      socialOptIn = true;
      await tester.runAsync(() => handoff.retry());
      await tester.pumpWidget(
        MaterialApp(
          home: AuthenticatedSocialBoundary(
            session: session,
            handoff: handoff,
            onboardingHome: const Text('ONBOARDING_FALLBACK'),
          ),
        ),
      );
      await _pumpFrame(tester);
      expect(find.byType(SocialAccessDeniedScreen), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        MaterialApp(
          home: AuthenticatedSocialBoundary(
            session: session,
            handoff: handoff,
            onboardingHome: const Text('ONBOARDING_FALLBACK'),
            isHomeAuthorized: (_, __) => true,
          ),
        ),
      );
      await _pumpFrame(tester);
      expect(find.byType(SocialAccessDeniedScreen), findsNothing);
      expect(find.text('ONBOARDING_FALLBACK'), findsNothing);
    });

    testWidgets(
        'Cross-module isolation blocks Hobbies/Social/Learning boundaries on mismatched module',
        (tester) async {
      late SessionController session;
      late AndrilApiClient api;
      late AccountHandoffController handoff;
      await tester.runAsync(() async {
        final pair = await _createSessionAndClient((options) async {
          switch (options.uri.path) {
            case '/api/v1/account/me':
              return _jsonResponse(200, _accountJson);
            case '/api/v1/onboarding/status':
              return _jsonResponse(200, _statusJson('hobbies'));
            case '/api/v1/account/profiles/hobbies':
              return _jsonResponse(200, _profileJson('hobbies'));
            default:
              return _jsonResponse(404, {'title': 'Not Found'});
          }
        });
        session = pair.$1;
        api = pair.$2;
        handoff = AccountHandoffController(
          session,
          api,
          loadExtendedModuleBindings: true,
        );
        await handoff.retry();
      });
      addTearDown(() async {
        api.close();
        handoff.dispose();
        session.dispose();
      });

      await tester.pumpWidget(
        MaterialApp(
          home: AuthenticatedSocialBoundary(
            session: session,
            handoff: handoff,
            onboardingHome: const Text('SOCIAL_REJECTED_TO_ONBOARDING'),
            isHomeAuthorized: (_, __) => true,
          ),
        ),
      );
      await _pumpFrame(tester);
      expect(find.text('SOCIAL_REJECTED_TO_ONBOARDING'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          home: AuthenticatedLearningBoundary(
            session: session,
            handoff: handoff,
            onboardingHome: const Text('LEARNING_REJECTED_TO_ONBOARDING'),
          ),
        ),
      );
      await _pumpFrame(tester);
      expect(find.text('LEARNING_REJECTED_TO_ONBOARDING'), findsOneWidget);
    });
  });
}
