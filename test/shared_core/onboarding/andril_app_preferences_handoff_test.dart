import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:andril_mobile/app/andril_app.dart';
import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/features/social/interests_preferences/presentation/social_preferences_screen.dart';
import 'package:andril_mobile/shared_core/account/account_handoff_controller.dart';
import 'package:andril_mobile/shared_core/onboarding/presentation/screens/onboarding_flow_coordinator.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../authentication/foundation_fakes.dart';

class _SignedInSource extends FakeSessionSource
    implements BackendSessionSource {
  _SignedInSource()
    : super(
        restored: const SessionEvent(SessionEventKind.initial, subject: 'A'),
      );

  @override
  BackendCredential? backendCredential = const BackendCredential(
    'A',
    'fake.a.token',
    emailConfirmed: true,
  );

  @override
  Future<void> refreshBackendCredential(BackendCredential rejected) async {}
}

class _OnboardingAdapter implements HttpClientAdapter {
  static const accountId = '10213243-5465-7687-98a9-bacbdcedfe0f';

  ResponseBody _response(int status, Object? body) => ResponseBody.fromString(
    body == null ? '' : jsonEncode(body),
    status,
    headers: const {
      'content-type': ['application/json'],
    },
  );

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    switch (options.uri.path) {
      case '/api/v1/account/me':
        return _response(200, {
          'accountId': accountId,
          'createdAtUtc': '2026-11-22T03:00:00+00:00',
          'updatedAtUtc': '2026-11-22T03:00:00+00:00',
        });
      case '/api/v1/onboarding/status':
        return _response(200, {
          'nextStep': 'profile_setup',
          'progress': {
            'identityVerified': true,
            'accountInitialized': true,
            'demographicsComplete': true,
            'currentPoliciesAccepted': true,
            'starterModuleSelected': true,
            'privateProfileComplete': false,
          },
          'selectedModule': 'social',
          'blockingDependency': null,
          'onboardingComplete': false,
          'moduleHomeAuthorized': false,
        });
      case '/api/v1/account/starter-module':
        return _response(200, {
          'modules': [
            {'module': 'social', 'ageEligible': true},
          ],
          'membership': {'module': 'social', 'socialOptIn': true},
        });
      default:
        return _response(503, null);
    }
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  testWidgets(
    'real AndrilApp composition opens the guarded Social Preferences route',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final source = _SignedInSource();
      final session = SessionController(source);
      final adapter = _OnboardingAdapter();
      final config = AppConfig.fromValues(
        environment: 'testing',
        supabaseUrl: 'https://synthetic.supabase.co',
        publicKey: 'sb_publishable_synthetic',
        apiBaseUrl: 'https://andril.invalid',
      );
      AccountHandoffController? handoff;
      await tester.pumpWidget(
        AndrilApp(
          initialize: () async {
            await session.start();
            return session;
          },
          createHandoff: (controller) => handoff = AccountHandoffController(
            controller,
            AndrilApiClient(config, controller, adapter: adapter),
            loadExtendedModuleBindings: true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(handoff?.socialAdultEligible, isTrue);
      expect(handoff?.socialOptedIn, isTrue);
      final coordinator = tester.widget<OnboardingFlowCoordinator>(
        find.byType(OnboardingFlowCoordinator),
      );
      expect(coordinator.openModulePreferences, isNotNull);
      expect(
        await coordinator.openModulePreferences!(
          'learning',
          '/social/preferences',
        ),
        isFalse,
      );

      final navigation = coordinator.openModulePreferences!(
        'social',
        '/social/preferences',
      );
      await tester.pumpAndSettle();
      expect(find.byType(SocialPreferencesScreen), findsOneWidget);
      expect(
        find.text(
          'Preferences could not be loaded. Saving is unavailable right now.',
        ),
        findsOneWidget,
      );

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(await navigation, isFalse);
      expect(find.byType(OnboardingFlowCoordinator), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await source.signals.close();
    },
  );
}
