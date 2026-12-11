import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:andril_mobile/app/andril_app.dart';
import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/shared_core/account/account_handoff_controller.dart';
import 'package:andril_mobile/shared_core/module_activation/data/repositories/api_starter_module_repository.dart';
import 'package:andril_mobile/shared_core/module_activation/presentation/screens/starter_module_selection_screen.dart';
import 'package:andril_mobile/shared_core/module_profile_setup/presentation/screens/hobbies_welcome_screen.dart';
import 'package:andril_mobile/shared_core/module_profile_setup/presentation/screens/learning_welcome_screen.dart';
import 'package:andril_mobile/shared_core/module_profile_setup/presentation/screens/social_welcome_screen.dart';
import 'package:andril_mobile/shared_core/privacy/data/repositories/api_eligibility_repository.dart';
import 'package:andril_mobile/shared_core/privacy/domain/entities/gender_type.dart';
import 'package:andril_mobile/shared_core/privacy/screens/eligibility_policies_screen.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _TestSessionSource implements SessionSource, BackendSessionSource {
  _TestSessionSource({this.credential});

  final StreamController<SessionEvent> signals =
      StreamController<SessionEvent>.broadcast();
  BackendCredential? credential;

  @override
  Future<SessionEvent> restore() async => credential == null
      ? const SessionEvent(SessionEventKind.initial)
      : SessionEvent(SessionEventKind.initial, subject: credential!.subject);

  @override
  Future<SessionResolution> resolve(SessionEvent event,
          {bool? recovery}) async =>
      SessionResolution(credential?.subject, recovery: recovery ?? false);

  @override
  Stream<SessionEvent> get events => signals.stream;

  @override
  BackendCredential? get backendCredential => credential;

  @override
  Future<void> refreshBackendCredential(BackendCredential rejected) async {}
}

class _RecordedCall {
  _RecordedCall(this.method, this.path, this.body);
  final String method;
  final String path;
  final Map<String, Object?>? body;
}

class _MockAdapter implements HttpClientAdapter {
  late ResponseBody Function(RequestOptions options) onRequest;
  final List<_RecordedCall> calls = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    Map<String, Object?>? parsedBody;
    if (requestStream != null) {
      final bytes = <int>[];
      await for (final chunk in requestStream) {
        bytes.addAll(chunk);
      }
      if (bytes.isNotEmpty) {
        parsedBody = jsonDecode(utf8.decode(bytes)) as Map<String, Object?>;
      }
    }
    calls.add(_RecordedCall(options.method, options.uri.path, parsedBody));
    return onRequest(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(int statusCode, Object? body) {
  return ResponseBody.fromString(
    body == null ? '' : jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: ['application/json'],
    },
  );
}

AppConfig _testConfig({String? googleId, String? redirect}) =>
    AppConfig.fromValues(
      environment: 'development',
      supabaseUrl: 'https://demo.supabase.co',
      publicKey: 'sb_publishable_demo_key_123',
      apiBaseUrl: 'https://api.andril.example',
      googleServerClientId: googleId,
      authRedirectUrl: redirect,
    );

BackendCredential _validCredential() => BackendCredential(
      'sub-user-1',
      'header.payload.signature',
      emailConfirmed: true,
      expiresAtUtc: DateTime.now().toUtc().add(const Duration(hours: 1)),
    );

const _accountPayload = {
  'accountId': '11111111-1111-4111-8111-111111111111',
  'createdAtUtc': '2026-11-01T00:00:00Z',
  'updatedAtUtc': '2026-11-01T00:00:00Z',
};

const _policiesPayload = {
  'documents': {
    'terms': {
      'version': '2026.11',
      'url': 'https://andril.example/terms',
      'language': 'en',
    },
    'privacy': {
      'version': '2026.11',
      'url': 'https://andril.example/privacy',
      'language': 'en',
    },
    'communityGuidelines': {
      'version': '2026.11',
      'url': 'https://andril.example/guidelines',
      'language': 'en',
    },
  },
  'termsAgreed': false,
  'privacyAcknowledged': false,
  'requiredActionsComplete': false,
  'history': [],
};

void main() {
  group('AppConfig optional Part 1 fields', () {
    test('accepts valid optional googleServerClientId and authRedirectUrl', () {
      final cfg = _testConfig(
        googleId: '12345.apps.googleusercontent.com',
        redirect: 'andril://auth/callback',
      );
      expect(cfg.googleServerClientId, '12345.apps.googleusercontent.com');
      expect(cfg.authRedirectUrl.toString(), 'andril://auth/callback');
    });

    test('rejects invalid authRedirectUrl scheme', () {
      expect(
        () => _testConfig(redirect: 'http://insecure.example/callback'),
        throwsA(isA<ConfigurationException>()),
      );
    });
  });

  group('ApiEligibilityRepository', () {
    test('loads HTTPS policy documents and submits eligibility + policies',
        () async {
      final source = _TestSessionSource(credential: _validCredential());
      final session = SessionController(source);
      await session.start();
      addTearDown(() async {
        session.dispose();
        await source.signals.close();
      });

      final adapter = _MockAdapter()
        ..onRequest = (req) {
          switch (req.uri.path) {
            case '/api/v1/account/policies/status':
              return _jsonResponse(200, _policiesPayload);
            case '/api/v1/account/eligibility':
              return _jsonResponse(200, {
                'hasSubmission': true,
                'evaluatedOnUtc': '2026-12-01',
                'ageEligibility': {
                  'learning': true,
                  'hobbies': true,
                  'social': true,
                },
              });
            case '/api/v1/account/policies/acknowledgments':
              return _jsonResponse(200, {
                ..._policiesPayload,
                'termsAgreed': true,
                'privacyAcknowledged': true,
                'requiredActionsComplete': true,
              });
            default:
              return _jsonResponse(404, null);
          }
        };

      final repo = ApiEligibilityRepository(
        AndrilApiClient(_testConfig(), session, adapter: adapter),
        session,
      );

      expect(await repo.checkPolicyAvailability(), isTrue);
      final result = await repo.submitEligibility(
        dateOfBirth: DateTime(2000, 5, 10),
        gender: GenderType.preferNotToSay,
        termsAccepted: true,
        privacyAccepted: true,
      );

      expect(result.isEligible, isTrue);
      expect(result.isSocialEligible, isTrue);
      expect(result.nextStep, 'starter_selection');

      final ackCall = adapter.calls.firstWhere(
          (c) => c.path == '/api/v1/account/policies/acknowledgments');
      expect(ackCall.body?['actions'], [
        {'action': 'terms_agreed', 'version': '2026.11'},
        {'action': 'privacy_acknowledged', 'version': '2026.11'},
      ]);
    });

    test('denies under-16 user without acknowledging policies', () async {
      final source = _TestSessionSource(credential: _validCredential());
      final session = SessionController(source);
      await session.start();
      addTearDown(() async {
        session.dispose();
        await source.signals.close();
      });

      final adapter = _MockAdapter()
        ..onRequest = (req) {
          if (req.uri.path == '/api/v1/account/policies/status') {
            return _jsonResponse(200, _policiesPayload);
          }
          if (req.uri.path == '/api/v1/account/eligibility') {
            return _jsonResponse(200, {
              'hasSubmission': true,
              'evaluatedOnUtc': '2026-12-01',
              'ageEligibility': {
                'learning': false,
                'hobbies': false,
                'social': false,
              },
            });
          }
          throw StateError('Unexpected call: ${req.uri.path}');
        };

      final repo = ApiEligibilityRepository(
        AndrilApiClient(_testConfig(), session, adapter: adapter),
        session,
      );
      final result = await repo.submitEligibility(
        dateOfBirth: DateTime(2014, 1, 1),
        gender: GenderType.other,
        termsAccepted: true,
        privacyAccepted: true,
      );

      expect(result.isEligible, isFalse);
      expect(result.isSocialEligible, isFalse);
      expect(result.nextStep, 'age_ineligible');
    });
  });

  group('ApiStarterModuleRepository', () {
    test('reads 3 modules and omits socialOptIn for learning/hobbies',
        () async {
      final source = _TestSessionSource(credential: _validCredential());
      final session = SessionController(source);
      await session.start();
      addTearDown(() async {
        session.dispose();
        await source.signals.close();
      });

      final adapter = _MockAdapter()
        ..onRequest = (req) {
          if (req.method == 'GET') {
            return _jsonResponse(200, {
              'demographicsComplete': true,
              'requiredPoliciesComplete': true,
              'modules': [
                {
                  'module': 'learning',
                  'ageEligible': true,
                  'requiresSocialOptIn': false,
                  'canSelect': true,
                },
                {
                  'module': 'hobbies',
                  'ageEligible': true,
                  'requiresSocialOptIn': false,
                  'canSelect': true,
                },
                {
                  'module': 'social',
                  'ageEligible': false,
                  'requiresSocialOptIn': true,
                  'canSelect': false,
                },
              ],
              'membership': null,
              'nextStep': 'select_starter',
            });
          }
          return _jsonResponse(200, {
            'demographicsComplete': true,
            'requiredPoliciesComplete': true,
            'modules': [],
            'membership': {
              'module': 'learning',
              'activatedAtUtc': '2026-12-01T00:00:00Z',
              'socialOptIn': false,
            },
            'nextStep': 'profile_setup',
          });
        };

      final repo = ApiStarterModuleRepository(
        AndrilApiClient(_testConfig(), session, adapter: adapter),
        session,
      );

      final modules = await repo.getAvailableModules();
      expect(modules.length, 3);
      expect(
          modules.firstWhere((m) => m.id == 'social').isAgeEligible, isFalse);

      final selected = await repo.selectStarterModule(moduleId: 'learning');
      expect(selected.isSuccess, isTrue);
      expect(selected.selectedModuleId, 'learning');
      expect(selected.nextStep, 'profile_setup');

      final postCall = adapter.calls.firstWhere((c) => c.method == 'POST');
      expect(postCall.body, {'module': 'learning'});
    });

    test('rejects unknown module and unconsented social before dispatch',
        () async {
      final source = _TestSessionSource(credential: _validCredential());
      final session = SessionController(source);
      await session.start();
      addTearDown(() async {
        session.dispose();
        await source.signals.close();
      });

      final adapter = _MockAdapter()
        ..onRequest = (_) => throw StateError('Should not dispatch');
      final repo = ApiStarterModuleRepository(
        AndrilApiClient(_testConfig(), session, adapter: adapter),
        session,
      );

      final unknown = await repo.selectStarterModule(moduleId: 'admin');
      expect(unknown.isSuccess, isFalse);

      final unconsentedSocial = await repo.selectStarterModule(
        moduleId: 'social',
        socialConsentConfirmed: false,
      );
      expect(unconsentedSocial.isSuccess, isFalse);
      expect(adapter.calls, isEmpty);
    });
  });

  group('AndrilApp returning-user onboarding resume', () {
    for (final scenario in [
      (
        name: 'resumes demographics/policies at EligibilityPoliciesScreen',
        nextStep: 'complete_demographics',
        selectedModule: null,
        expectedWidget: EligibilityPoliciesScreen,
      ),
      (
        name: 'resumes starter selection at StarterModuleSelectionScreen',
        nextStep: 'select_starter',
        selectedModule: null,
        expectedWidget: StarterModuleSelectionScreen,
      ),
      (
        name: 'resumes learning profile_setup at LearningWelcomeScreen',
        nextStep: 'profile_setup',
        selectedModule: 'learning',
        expectedWidget: LearningWelcomeScreen,
      ),
      (
        name: 'resumes hobbies profile_setup at HobbiesWelcomeScreen',
        nextStep: 'profile_setup',
        selectedModule: 'hobbies',
        expectedWidget: HobbiesWelcomeScreen,
      ),
      (
        name: 'resumes social profile_setup at SocialWelcomeScreen',
        nextStep: 'profile_setup',
        selectedModule: 'social',
        expectedWidget: SocialWelcomeScreen,
      ),
    ]) {
      testWidgets(scenario.name, (tester) async {
        final source = _TestSessionSource(credential: _validCredential());
        final session = SessionController(source);
        final adapter = _MockAdapter()
          ..onRequest = (req) {
            switch (req.uri.path) {
              case '/api/v1/account/me':
                return _jsonResponse(200, _accountPayload);
              case '/api/v1/onboarding/status':
                return _jsonResponse(200, {
                  'nextStep': scenario.nextStep,
                  'progress': {
                    'identityVerified': true,
                    'accountInitialized': true,
                    'demographicsComplete':
                        scenario.nextStep != 'complete_demographics',
                    'currentPoliciesAccepted':
                        scenario.nextStep != 'complete_demographics',
                    'starterModuleSelected': scenario.selectedModule != null,
                    'privateProfileComplete': false,
                  },
                  'selectedModule': scenario.selectedModule,
                  'blockingDependency': null,
                  'onboardingComplete': false,
                  'moduleHomeAuthorized': false,
                });
              case '/api/v1/account/policies/status':
                return _jsonResponse(200, _policiesPayload);
              case '/api/v1/account/starter-module':
                return _jsonResponse(200, {
                  'demographicsComplete': true,
                  'requiredPoliciesComplete': true,
                  'modules': [
                    {
                      'module': 'learning',
                      'ageEligible': true,
                      'requiresSocialOptIn': false,
                      'canSelect': true,
                    },
                    {
                      'module': 'hobbies',
                      'ageEligible': true,
                      'requiresSocialOptIn': false,
                      'canSelect': true,
                    },
                    {
                      'module': 'social',
                      'ageEligible': false,
                      'requiresSocialOptIn': true,
                      'canSelect': false,
                    },
                  ],
                  'membership': null,
                  'nextStep': 'select_starter',
                });
              default:
                return _jsonResponse(404, null);
            }
          };

        await tester.pumpWidget(AndrilApp(
          initialize: () async {
            await session.start();
            return session;
          },
          createHandoff: (s, {AppConfig? config}) => AccountHandoffController(
            s,
            AndrilApiClient(_testConfig(), s, adapter: adapter),
          ),
        ));
        await tester.pumpAndSettle();

        expect(find.byType(scenario.expectedWidget), findsOneWidget);
        expect(session.moduleHomeAuthorized, isFalse);

        await tester.pumpWidget(const SizedBox());
        await source.signals.close();
      });
    }
  });
}
