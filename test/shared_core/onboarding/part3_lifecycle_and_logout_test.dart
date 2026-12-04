import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/shared_core/account/account_handoff_controller.dart';
import 'package:andril_mobile/shared_core/authentication/domain/canonical_logout_service.dart';
import 'package:andril_mobile/shared_core/onboarding/domain/module_admission_repository.dart';
import 'package:andril_mobile/shared_core/onboarding/domain/onboarding_status_repository.dart';
import 'package:andril_mobile/shared_core/settings/screens/main_account_settings_screen.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../authentication/foundation_fakes.dart';

const _accountA = {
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

Map<String, Object?> _statusJson(
  String? module, {
  String nextStep = 'onboarding_complete',
  bool onboardingComplete = true,
  bool moduleHomeAuthorized = true,
  String? blockingDependency,
}) =>
    {
      'nextStep': nextStep,
      'progress': _progress,
      'selectedModule': module,
      'blockingDependency': blockingDependency,
      'onboardingComplete': onboardingComplete,
      'moduleHomeAuthorized': moduleHomeAuthorized,
    };

Map<String, Object?> _admissionJson(
  String module, {
  bool admitted = true,
  bool onboardingComplete = true,
  bool moduleHomeAuthorized = true,
  String nextStep = 'onboarding_complete',
  String? blockingDependency,
}) =>
    {
      'module': module,
      'admitted': admitted,
      'onboardingComplete': onboardingComplete,
      'moduleHomeAuthorized': moduleHomeAuthorized,
      'nextStep': nextStep,
      'blockingDependency': blockingDependency,
    };

Map<String, Object?> _profileJson(String module, String profileId) => {
      'profileId': profileId,
      'module': module,
      'displayName': 'Member_$module',
      'bio': 'Verified bio',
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
  _FakeBackendSource({String subject = 'A'})
      : super(
          restored: SessionEvent(SessionEventKind.initial, subject: subject),
        ) {
    backendCredential = BackendCredential(
      subject,
      'fake.jwt.$subject',
      emailConfirmed: true,
      expiresAtUtc: DateTime.now().toUtc().add(const Duration(hours: 1)),
    );
  }

  @override
  BackendCredential? backendCredential;

  @override
  Future<void> refreshBackendCredential(BackendCredential rejected) async {}

  void signInAs(String subject) {
    backendCredential = BackendCredential(
      subject,
      'fake.jwt.$subject',
      emailConfirmed: true,
      expiresAtUtc: DateTime.now().toUtc().add(const Duration(hours: 1)),
    );
    signals.add(SessionEvent(SessionEventKind.signedIn, subject: subject));
  }

  void signOut() {
    backendCredential = null;
    signals.add(const SessionEvent(SessionEventKind.signedOut));
  }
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

Future<(_FakeBackendSource, SessionController, AndrilApiClient)> _createEnv(
  Future<ResponseBody> Function(RequestOptions options) handler, {
  String subject = 'A',
}) async {
  final source = _FakeBackendSource(subject: subject);
  final session = SessionController(source);
  await session.start();
  final api = AndrilApiClient(
    _testConfig(),
    session,
    adapter: _CallbackAdapter(handler),
  );
  return (source, session, api);
}

void main() {
  group('Part 2 Contract Reconciliation — DTOs & Admission Repository', () {
    test(
        'OnboardingStatus accepts valid true/false and rejects inconsistent or malformed payloads',
        () {
      final validTrue = OnboardingStatus.fromJson(_statusJson('learning'));
      expect(validTrue.moduleHomeAuthorized, isTrue);
      expect(validTrue.nextStep, 'onboarding_complete');

      final validFalse = OnboardingStatus.fromJson(
        _statusJson(
          'hobbies',
          nextStep: 'complete_module_setup',
          onboardingComplete: false,
          moduleHomeAuthorized: false,
          blockingDependency: 'hobbies_profile_bio',
        ),
      );
      expect(validFalse.moduleHomeAuthorized, isFalse);
      expect(validFalse.blockingDependency, 'hobbies_profile_bio');

      final unknownStep = OnboardingStatus.fromJson(
        _statusJson(
          'social',
          nextStep: 'future_step',
          onboardingComplete: false,
          moduleHomeAuthorized: false,
          blockingDependency: 'future_blocker',
        ),
      );
      expect(unknownStep.setupEvidence, SetupEvidence.unknown);

      expect(
        () => OnboardingStatus.fromJson(
          _statusJson(
            'learning',
            onboardingComplete: false,
            moduleHomeAuthorized: true,
          ),
        ),
        throwsA(isA<HandoffFailure>()),
      );
    });

    test(
        'ModuleHomeAdmission validates module match, required fields, and consistent flags',
        () async {
      final (_, session, api) = await _createEnv((options) async {
        if (options.uri.path ==
            '/api/v1/onboarding/modules/hobbies/admission') {
          return _jsonResponse(200, _admissionJson('hobbies'));
        }
        return _jsonResponse(404, {'title': 'Not Found'});
      });
      addTearDown(() {
        api.close();
        session.dispose();
      });

      final repo = ModuleAdmissionRepository(api, session);
      final admission = await repo.checkAdmission(
        module: 'hobbies',
        owner: session.backendSession!,
        accountId: 'acc-1',
        profileId: 'prof-h',
      );
      expect(admission.isAuthorized, isTrue);
      expect(
        admission.isValidFor(
          session: session,
          expectedModule: 'hobbies',
          expectedAccountId: 'acc-1',
          expectedProfileId: 'prof-h',
        ),
        isTrue,
      );
      expect(
        admission.isValidFor(
          session: session,
          expectedModule: 'learning',
          expectedAccountId: 'acc-1',
          expectedProfileId: 'prof-h',
        ),
        isFalse,
      );

      expect(
        () => ModuleHomeAdmission.fromJson(
          _admissionJson('learning'),
          expectedModule: 'hobbies',
          owner: session.backendSession!,
          accountId: 'acc-1',
          profileId: 'prof-h',
        ),
        throwsA(isA<HandoffFailure>()),
      );

      expect(
        () => ModuleHomeAdmission.fromJson(
          _admissionJson(
            'hobbies',
            admitted: false,
            moduleHomeAuthorized: true,
          ),
          expectedModule: 'hobbies',
          owner: session.backendSession!,
          accountId: 'acc-1',
          profileId: 'prof-h',
        ),
        throwsA(isA<HandoffFailure>()),
      );
    });
  });

  group(
      'Part 3 — Module Lifecycle, Switching (All 6 Directions), Isolation & Stale Guards',
      () {
    test(
        'supports all 6 directed switches, activation, reactivation, deactivation, and Social consent guard',
        () async {
      final states = <String, ({String state, int? rev})>{
        'learning': (state: 'active', rev: 1),
        'hobbies': (state: 'neverActivated', rev: null),
        'social': (state: 'inactive', rev: 2),
      };
      var socialOptedIn = false;
      final idempotencyKeys = <String>[];

      final (_, session, api) = await _createEnv((options) async {
        final path = options.uri.path;
        if (path == '/api/v1/account/me') {
          return _jsonResponse(200, _accountA);
        }
        if (path == '/api/v1/onboarding/status') {
          return _jsonResponse(200, _statusJson('learning'));
        }
        if (path == '/api/v1/account/modules/status') {
          return _jsonResponse(200, {
            'learning': {
              'state': states['learning']!.state,
              if (states['learning']!.rev != null)
                'revision': states['learning']!.rev,
            },
            'hobbies': {
              'state': states['hobbies']!.state,
              if (states['hobbies']!.rev != null)
                'revision': states['hobbies']!.rev,
            },
            'social': {
              'state': states['social']!.state,
              if (states['social']!.rev != null)
                'revision': states['social']!.rev,
            },
          });
        }
        if (path == '/api/v1/account/modules/hobbies/activate') {
          idempotencyKeys.add(options.headers['Idempotency-Key'] as String);
          states['hobbies'] = (state: 'active', rev: 1);
          return _jsonResponse(200, {
            'module': 'hobbies',
            'state': 'active',
            'revision': 1,
            'outcome': 'activated',
          });
        }
        if (path == '/api/v1/account/modules/social/reactivate') {
          idempotencyKeys.add(options.headers['Idempotency-Key'] as String);
          final body =
              jsonDecode(options.data as String) as Map<String, Object?>;
          if (body['socialOptIn'] == true) {
            socialOptedIn = true;
          }
          states['social'] = (state: 'active', rev: 3);
          return _jsonResponse(200, {
            'module': 'social',
            'state': 'active',
            'revision': 3,
            'outcome': 'reactivated',
          });
        }
        if (path == '/api/v1/account/modules/hobbies/deactivate') {
          idempotencyKeys.add(options.headers['Idempotency-Key'] as String);
          states['hobbies'] = (state: 'inactive', rev: 2);
          return _jsonResponse(200, {
            'module': 'hobbies',
            'state': 'inactive',
            'revision': 2,
            'outcome': 'deactivated',
          });
        }
        if (path == '/api/v1/account/starter-module') {
          return _jsonResponse(200, {
            'modules': [
              {'module': 'social', 'ageEligible': true},
            ],
            'membership': {'module': 'social', 'socialOptIn': socialOptedIn},
          });
        }
        if (path == '/api/v1/account/profiles/learning') {
          return _jsonResponse(
            200,
            _profileJson('learning', '11111111-1111-4111-8111-111111111111'),
          );
        }
        if (path == '/api/learning/home') {
          return _jsonResponse(200, {
            'profileId': '11111111-1111-4111-8111-111111111111',
            'goals': ['Learn Dart'],
            'availableModules': ['learning'],
          });
        }
        if (path == '/api/v1/account/profiles/hobbies') {
          return _jsonResponse(
            200,
            _profileJson('hobbies', '22222222-2222-4222-8222-222222222222'),
          );
        }
        if (path == '/api/v1/account/profiles/social') {
          return _jsonResponse(
            200,
            _profileJson('social', '33333333-3333-4333-8333-333333333333'),
          );
        }
        if (path.startsWith('/api/v1/onboarding/modules/') &&
            path.endsWith('/admission')) {
          final mod = path.split('/')[5];
          return _jsonResponse(200, _admissionJson(mod));
        }
        return _jsonResponse(404, {'title': 'Not Found'});
      });

      final handoff = AccountHandoffController(
        session,
        api,
        loadExtendedModuleBindings: true,
      );
      addTearDown(() {
        handoff.dispose();
        api.close();
        session.dispose();
      });

      await handoff.retry();
      expect(handoff.activeModule, 'learning');
      expect(handoff.isModuleHomeAuthorized('learning'), isTrue);

      // 1. Learning -> Hobbies (first-time activation)
      final r1 = await handoff.switchModule('hobbies');
      expect(r1.status, ModuleSwitchStatus.authorized);
      expect(handoff.activeModule, 'hobbies');
      expect(handoff.isModuleHomeAuthorized('hobbies'), isTrue);
      // Previous module not deactivated
      expect(states['learning']!.state, 'active');

      // 2. Hobbies -> Social (reactivation with explicit opt-in)
      final r2 = await handoff.switchModule('social', socialOptIn: true);
      expect(r2.status, ModuleSwitchStatus.authorized);
      expect(handoff.activeModule, 'social');
      expect(handoff.isModuleHomeAuthorized('social'), isTrue);

      // 3. Social -> Learning
      final r3 = await handoff.switchModule('learning');
      expect(r3.status, ModuleSwitchStatus.authorized);
      expect(handoff.activeModule, 'learning');

      // 4. Learning -> Social
      final r4 = await handoff.switchModule('social');
      expect(r4.status, ModuleSwitchStatus.authorized);
      expect(handoff.activeModule, 'social');

      // 5. Social -> Hobbies
      final r5 = await handoff.switchModule('hobbies');
      expect(r5.status, ModuleSwitchStatus.authorized);
      expect(handoff.activeModule, 'hobbies');

      // 6. Hobbies -> Learning
      final r6 = await handoff.switchModule('learning');
      expect(r6.status, ModuleSwitchStatus.authorized);
      expect(handoff.activeModule, 'learning');

      // Deactivate Hobbies (preserves Learning and Social)
      final deactivated = await handoff.deactivateModule('hobbies');
      expect(deactivated, isTrue);
      expect(handoff.hobbiesProfile, isNull);
      expect(handoff.isModuleHomeAuthorized('hobbies'), isFalse);
      expect(handoff.isModuleHomeAuthorized('learning'), isTrue);
      expect(idempotencyKeys.length, 3);
      expect(idempotencyKeys.toSet().length, 3);
    });

    test(
        'concurrent switch discards stale response and does not overwrite newer target',
        () async {
      final slowHobbies = Completer<ResponseBody>();
      final (_, session, api) = await _createEnv((options) async {
        final path = options.uri.path;
        if (path == '/api/v1/account/me') return _jsonResponse(200, _accountA);
        if (path == '/api/v1/onboarding/status') {
          return _jsonResponse(200, _statusJson('learning'));
        }
        if (path == '/api/v1/account/modules/status') {
          return _jsonResponse(200, {
            'learning': {'state': 'active', 'revision': 1},
            'hobbies': {'state': 'active', 'revision': 1},
            'social': {'state': 'neverActivated'},
          });
        }
        if (path == '/api/v1/account/profiles/learning') {
          return _jsonResponse(
            200,
            _profileJson('learning', '11111111-1111-4111-8111-111111111111'),
          );
        }
        if (path == '/api/learning/home') {
          return _jsonResponse(200, {
            'profileId': '11111111-1111-4111-8111-111111111111',
            'goals': ['Learn'],
            'availableModules': ['learning'],
          });
        }
        if (path == '/api/v1/account/profiles/hobbies') {
          return slowHobbies.future;
        }
        if (path.startsWith('/api/v1/onboarding/modules/') &&
            path.endsWith('/admission')) {
          return _jsonResponse(200, _admissionJson(path.split('/')[5]));
        }
        return _jsonResponse(404, {'title': 'Not Found'});
      });

      final handoff = AccountHandoffController(
        session,
        api,
        loadExtendedModuleBindings: true,
      );
      addTearDown(() {
        handoff.dispose();
        api.close();
        session.dispose();
      });
      await handoff.retry();

      final firstSwitch = handoff.switchModule('hobbies');
      await Future<void>.delayed(const Duration(milliseconds: 10));
      final secondSwitch = handoff.switchModule('learning');
      slowHobbies.complete(
        _jsonResponse(
          200,
          _profileJson('hobbies', '22222222-2222-4222-8222-222222222222'),
        ),
      );

      final r1 = await firstSwitch;
      final r2 = await secondSwitch;
      expect(r1.status, ModuleSwitchStatus.unavailable);
      expect(r2.status, ModuleSwitchStatus.authorized);
      expect(handoff.activeModule, 'learning');
    });
  });

  group(
    'Part 3 — Secure Logout, Backend Revocation, Standing Check & Re-Login',
    () {
      test(
          'CanonicalLogoutService revokes backend session, signs out provider, and clears admissions; offline failure still locks app',
          () async {
        var revokeCalls = 0;
        var currentCalls = 0;
        var providerSignOutCalls = 0;
        final (source, session, api) = await _createEnv((options) async {
          if (options.uri.path == '/api/v1/account/sessions/current') {
            currentCalls++;
            return _jsonResponse(200, {'valid': true, 'revision': 7});
          }
          if (options.uri.path == '/api/v1/account/sessions/revoke') {
            revokeCalls++;
            expect(options.headers['Idempotency-Key'], isNotEmpty);
            final body =
                jsonDecode(options.data as String) as Map<String, Object?>;
            expect(body['operation'], 'revoke');
            expect(body['expectedRevision'], 7);
            return _jsonResponse(200, {
              'sessionId': '44444444-4444-4444-8444-444444444444',
              'operation': 'revoke',
              'revision': 8,
            });
          }
          return _jsonResponse(404, {'title': 'Not Found'});
        });
        addTearDown(() {
          api.close();
          session.dispose();
        });

        session.setModuleAdmission(
          owner: session.backendSession!,
          module: 'learning',
          authorized: true,
          setActive: true,
        );
        expect(session.isModuleHomeAuthorized('learning'), isTrue);

        final logoutService = CanonicalLogoutService(
          session: session,
          api: api,
          onProviderSignOut: () async {
            providerSignOutCalls++;
            source.signOut();
            await Future<void>.delayed(Duration.zero);
          },
        );

        final res = await logoutService.logout();
        expect(res.localSignedOut, isTrue);
        expect(res.remoteRevoked, isTrue);
        expect(res.providerSignedOut, isTrue);
        expect(revokeCalls, 1);
        expect(currentCalls, 1);
        expect(providerSignOutCalls, 1);
        expect(session.phase, SessionPhase.signedOut);
        expect(session.isModuleHomeAuthorized('learning'), isFalse);

        // Re-login as different account B
        source.signInAs('B');
        await Future<void>.delayed(Duration.zero);
        expect(session.phase, SessionPhase.signedIn);
        expect(session.subject, 'B');
        expect(session.isModuleHomeAuthorized('learning'), isFalse);

        // Offline / failing remote revocation still terminates local session
        final offlineLogout = CanonicalLogoutService(
          session: session,
          api: null,
          onProviderSignOut: () async => throw Exception('offline'),
        );
        final offlineRes = await offlineLogout.logout();
        expect(offlineRes.localSignedOut, isTrue);
        expect(offlineRes.remoteRevoked, isFalse);
        expect(session.phase, SessionPhase.signedOut);
      });

      test(
        'logout fails closed when current session has no authority revision',
        () async {
          var revokeCalls = 0;
          final (_, session, api) = await _createEnv((options) async {
            if (options.uri.path == '/api/v1/account/sessions/current') {
              return _jsonResponse(200, {'valid': true});
            }
            if (options.uri.path == '/api/v1/account/sessions/revoke') {
              revokeCalls++;
            }
            return _jsonResponse(404, {'title': 'Not Found'});
          });
          addTearDown(() {
            api.close();
            session.dispose();
          });

          final result = await CanonicalLogoutService(
            session: session,
            api: api,
          ).logout();
          expect(result.localSignedOut, isTrue);
          expect(result.remoteRevoked, isFalse);
          expect(revokeCalls, 0);
        },
      );

      test(
        'verifyCurrentSessionStanding terminates local session on 401/403',
        () async {
          final (_, session, api) = await _createEnv((options) async {
            if (options.uri.path == '/api/v1/account/sessions/current') {
              return _jsonResponse(403, {
                'title': 'Session is no longer valid.',
              });
            }
            return _jsonResponse(404, {'title': 'Not Found'});
          });
          addTearDown(() {
            api.close();
            session.dispose();
          });

          final service = CanonicalLogoutService(session: session, api: api);
          final valid = await service.verifyCurrentSessionStanding();
          expect(valid, isFalse);
          expect(session.phase, SessionPhase.signedOut);
        },
      );

      test('unavailable or malformed standing never establishes authorization',
          () async {
        for (final response in <ResponseBody>[
          _jsonResponse(503, {'title': 'Session authority unavailable.'}),
          _jsonResponse(404, {'title': 'Not Found'}),
          _jsonResponse(200, {'valid': true}),
        ]) {
          final (_, session, api) = await _createEnv((options) async {
            if (options.uri.path == '/api/v1/account/sessions/current') {
              return response;
            }
            return _jsonResponse(404, {'title': 'Not Found'});
          });
          final result = await CanonicalLogoutService(session: session, api: api)
              .verifyCurrentSessionStanding();
          expect(result, isFalse);
          expect(session.phase, SessionPhase.signedIn);
          expect(session.moduleHomeAuthorized, isFalse);
          api.close();
          session.dispose();
        }
      });

      test('well-formed positive standing is verified without granting a module',
          () async {
        final (_, session, api) = await _createEnv((options) async {
          if (options.uri.path == '/api/v1/account/sessions/current') {
            return _jsonResponse(200, {
              'sessionId': '44444444-4444-4444-8444-444444444444',
              'valid': true,
              'revision': 7,
            });
          }
          return _jsonResponse(404, {'title': 'Not Found'});
        });
        addTearDown(() {
          api.close();
          session.dispose();
        });
        expect(await CanonicalLogoutService(session: session, api: api)
            .verifyCurrentSessionStanding(), isTrue);
        expect(session.moduleHomeAuthorized, isFalse);
      });

      testWidgets(
        'MainAccountSettingsScreen logout confirmation invokes CanonicalLogoutService and locks session',
        (tester) async {
          late _FakeBackendSource source;
          late SessionController session;
          late AndrilApiClient api;
          await tester.runAsync(() async {
            final env = await _createEnv((options) async {
              if (options.uri.path == '/api/v1/account/sessions/revoke') {
                return _jsonResponse(200, {
                  'sessionId': '44444444-4444-4444-8444-444444444444',
                  'operation': 'revoke',
                  'revision': 1,
                });
              }
              return _jsonResponse(200, {});
            });
            source = env.$1;
            session = env.$2;
            api = env.$3;
          });
          addTearDown(() {
            api.close();
            session.dispose();
          });

          final logoutService = CanonicalLogoutService(
            session: session,
            api: api,
            onProviderSignOut: () async => source.signOut(),
          );

          await tester.pumpWidget(
            MaterialApp(
              home: MainAccountSettingsScreen(
                session: session,
                logoutService: logoutService,
              ),
            ),
          );
          await tester.pump();

          await tester.scrollUntilVisible(
            find.text('Log Out'),
            200,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.tap(find.text('Log Out'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 50));

          expect(find.text('Log Out of ANDRIL?'), findsOneWidget);

          await tester.tap(find.byKey(const ValueKey('logout-confirm-button')));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 50));
          await tester.pump();

          expect(session.phase, SessionPhase.signedOut);
        },
      );
    },
  );
}
