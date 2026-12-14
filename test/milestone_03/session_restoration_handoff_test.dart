import 'dart:convert';

import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/shared_core/account/account_handoff_controller.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../shared_core/authentication/foundation_fakes.dart';

const _account = {
  'accountId': '10213243-5465-7687-98a9-bacbdcedfe0f',
  'createdAtUtc': '2026-11-22T03:00:00+00:00',
  'updatedAtUtc': '2026-11-22T03:00:00+00:00',
};

class _Source extends FakeSessionSource implements BackendSessionSource {
  _Source()
      : super(
          restored: const SessionEvent(
            SessionEventKind.initial,
            subject: 'restoration-subject',
          ),
        );

  @override
  BackendCredential? backendCredential = const BackendCredential(
    'restoration-subject',
    'fake.jwt.token',
    emailConfirmed: true,
  );

  int refreshAttempts = 0;

  @override
  Future<void> refreshBackendCredential(BackendCredential rejected) async {
    refreshAttempts++;
  }
}

class _Adapter implements HttpClientAdapter {
  _Adapter(this.onFetch);
  final Future<ResponseBody> Function(RequestOptions) onFetch;
  final calls = <RequestOptions>[];

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls.add(options);
    return onFetch(options);
  }
}

ResponseBody _json(int status, Object? body) => ResponseBody.fromString(
      body == null ? '' : jsonEncode(body),
      status,
      headers: const {
        'content-type': ['application/json'],
      },
    );

void main() {
  test('handoff load terminates local session when backend rejects credentials',
      () async {
    final source = _Source();
    final session = SessionController(source);
    await session.start();
    expect(session.phase, SessionPhase.signedIn);

    final api = AndrilApiClient(
      AppConfig.fromValues(
        environment: 'testing',
        supabaseUrl: 'https://synthetic.supabase.co',
        publicKey: 'sb_publishable_synthetic',
        apiBaseUrl: 'https://api.example.invalid',
      ),
      session,
      adapter: _Adapter((_) async => _json(401, null)),
    );
    final handoff = AccountHandoffController(
      session,
      api,
      synchronizeTrustedSession: false,
    );
    addTearDown(handoff.dispose);

    await handoff.retry();

    expect(source.refreshAttempts, 1);
    expect(session.phase, SessionPhase.signedOut);
    expect(session.backendSession, isNull);
    expect(handoff.account, isNull);
  });

  test('network failure on account load surfaces unavailable without signing out',
      () async {
    final source = _Source();
    final session = SessionController(source);
    await session.start();
    final api = AndrilApiClient(
      AppConfig.fromValues(
        environment: 'testing',
        supabaseUrl: 'https://synthetic.supabase.co',
        publicKey: 'sb_publishable_synthetic',
        apiBaseUrl: 'https://api.example.invalid',
      ),
      session,
      adapter: _Adapter(
        (r) => throw DioException(
          requestOptions: r,
          type: DioExceptionType.connectionError,
        ),
      ),
    );
    final handoff = AccountHandoffController(session, api);
    addTearDown(handoff.dispose);
    await handoff.retry();

    expect(session.phase, SessionPhase.signedIn);
    expect(handoff.failure?.issue, HandoffIssue.unavailable);
  });

  test('successful me + onboarding restores handoff state', () async {
    final source = _Source();
    final session = SessionController(source);
    await session.start();
    final api = AndrilApiClient(
      AppConfig.fromValues(
        environment: 'testing',
        supabaseUrl: 'https://synthetic.supabase.co',
        publicKey: 'sb_publishable_synthetic',
        apiBaseUrl: 'https://api.example.invalid',
      ),
      session,
      adapter: _Adapter((r) async => switch (r.uri.path) {
            '/api/v1/account/me' => _json(200, _account),
            '/api/v1/onboarding/status' => _json(200, {
                'nextStep': 'initialize_account',
                'progress': {
                  'identityVerified': true,
                  'accountInitialized': false,
                  'demographicsComplete': false,
                  'currentPoliciesAccepted': false,
                  'starterModuleSelected': false,
                  'privateProfileComplete': false,
                },
                'selectedModule': null,
                'blockingDependency': null,
                'onboardingComplete': false,
                'moduleHomeAuthorized': false,
              }),
            _ => _json(404, null),
          }),
    );
    final handoff = AccountHandoffController(session, api);
    addTearDown(handoff.dispose);
    await handoff.retry();

    expect(handoff.account?.accountId, _account['accountId']);
    expect(handoff.status?.nextStep, 'initialize_account');
    expect(handoff.failure, isNull);
  });
}