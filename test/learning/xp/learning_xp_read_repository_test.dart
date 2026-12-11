import 'dart:convert';
import 'dart:typed_data';

import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/features/learning/xp/data/learning_xp_read_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../shared_core/authentication/foundation_fakes.dart';

class _SessionSource extends FakeSessionSource
    implements BackendSessionSource {
  _SessionSource()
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

class _XpAdapter implements HttpClientAdapter {
  _XpAdapter(this.handler);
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

void main() {
  late SessionController session;
  late AndrilApiClient api;

  setUp(() async {
    session = SessionController(_SessionSource());
    await session.start();
  });

  test('Available maps Total Progress and Entries without fabrication', () async {
    api = AndrilApiClient(
      AppConfig.fromValues(
        environment: 'testing',
        supabaseUrl: 'https://synthetic.supabase.co',
        publicKey: 'sb_publishable_synthetic',
        apiBaseUrl: 'https://api.example.invalid',
      ),
      session,
      adapter: _XpAdapter((options) async {
        return ResponseBody.fromString(
          jsonEncode({
            'outcome': 'Available',
            'total': 42,
            'progress': {
              'total': 21,
              'level': 'Explorer',
              'achievements': ['First pact'],
            },
            'entries': [
              {
                'id': '11111111-1111-4111-8111-111111111111',
                'amount': 7,
                'creditedAtUtc': '2026-01-01T00:00:00Z',
              },
            ],
          }),
          200,
          headers: const {
            'content-type': ['application/json'],
          },
        );
      }),
    );
    final backend = session.backendSession!;
    final result = await LearningXpReadRepository(api).load(backend);
    expect(result.outcome, LearningXpLoadOutcome.ready);
    expect(result.snapshot?.balance, 42);
    expect(result.snapshot?.levelLabel, 'Explorer');
    expect(result.snapshot?.achievements, ['First pact']);
    expect(result.snapshot?.recentActivity.first, contains('7 XP'));
  });

  test('Denied maps to accessDenied', () async {
    api = AndrilApiClient(
      AppConfig.fromValues(
        environment: 'testing',
        supabaseUrl: 'https://synthetic.supabase.co',
        publicKey: 'sb_publishable_synthetic',
        apiBaseUrl: 'https://api.example.invalid',
      ),
      session,
      adapter: _XpAdapter((_) async => ResponseBody.fromString(
            '{"outcome":"Denied"}',
            403,
            headers: const {
              'content-type': ['application/json'],
            },
          )),
    );
    final result =
        await LearningXpReadRepository(api).load(session.backendSession!);
    expect(result.outcome, LearningXpLoadOutcome.accessDenied);
    expect(result.snapshot, isNull);
  });
}