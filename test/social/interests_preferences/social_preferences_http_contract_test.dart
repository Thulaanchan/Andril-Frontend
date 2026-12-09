import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/features/social/interests_preferences/data/social_preferences_repository.dart';
import 'package:andril_mobile/features/social/interests_preferences/domain/social_preferences_model.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../shared_core/authentication/foundation_fakes.dart';

class _TestBackendSource extends FakeSessionSource
    implements BackendSessionSource {
  _TestBackendSource()
      : super(
          restored: const SessionEvent(
            SessionEventKind.initial,
            subject: 'social-pref-subject',
          ),
        );

  @override
  BackendCredential? get backendCredential => BackendCredential(
        'social-pref-subject',
        'controlled.jwt.token',
        emailConfirmed: true,
        expiresAtUtc: DateTime.now().toUtc().add(const Duration(hours: 1)),
      );

  @override
  Future<void> refreshBackendCredential(BackendCredential rejected) async {}
}

class _CaptureAdapter implements HttpClientAdapter {
  _CaptureAdapter(this.handler);

  final ResponseBody Function(RequestOptions options) handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  test('SocialPreferencesRepository patches and verifies matching preferences via PATCH /api/v1/social/matching/preferences', () async {
    final requests = <RequestOptions>[];
    final adapter = _CaptureAdapter((options) {
      requests.add(options);
      if (options.method == 'PATCH') {
        return ResponseBody.fromString('', 204);
      }
      if (options.method == 'GET') {
        return ResponseBody.fromString(
          jsonEncode({
            'discoverable': false,
            'showMe': 'All',
            'minAge': 21,
            'maxAge': 35,
            'minDistanceKm': 5,
            'maxDistanceKm': 40,
            'languages': ['English', 'Tamil'],
            'connectionGoals': ['Friendship'],
            'revision': 2,
          }),
          200,
          headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
        );
      }
      return ResponseBody.fromString('', 405);
    });
    final config = AppConfig.fromValues(
      environment: 'testing',
      supabaseUrl: 'https://synthetic.supabase.co',
      publicKey: 'sb_publishable_synthetic',
      apiBaseUrl: 'https://andril.invalid:8443/',
    );
    final session = SessionController(_TestBackendSource());
    await session.start();
    session.setModuleAdmission(
      owner: session.backendSession!,
      module: 'social',
      authorized: true,
      setActive: true,
    );

    final api = AndrilApiClient(config, session, adapter: adapter);
    final repo = SocialPreferencesRepository(
      sessionController: session,
      apiClient: api,
    );

    final draft = SocialPreferencesModel(
      selectedInterests: const {'music', 'coffee'},
      minAge: 21,
      maxAge: 35,
      maxDistanceKm: 40,
      relationshipGoals: const ['Friendship'],
      languages: const ['English', 'Tamil'],
      showMe: 'Everyone',
    );

    final result = await repo.updatePreferences(draft);
    expect(result.isSuccess, isTrue);
    expect(requests.map((request) => request.method), ['PATCH', 'GET']);
    expect(requests.map((request) => request.uri.path),
        everyElement('/api/v1/social/matching/preferences'));
    final captured = requests.first;
    final body = captured.data is String
        ? jsonDecode(captured.data as String) as Map<String, dynamic>
        : captured.data as Map<String, dynamic>;
    expect(body.containsKey('discoverable'), isFalse);
    expect(body.containsKey('minDistanceKm'), isFalse);
    expect(body['showMe'], 'All');
    expect(body['minAge'], 21);
    expect(body['maxAge'], 35);
    expect(body['maxDistanceKm'], 40);
    expect(body['languages'], ['English', 'Tamil']);
    expect(body['connectionGoals'], ['Friendship']);

    repo.dispose();
    session.dispose();
  });

  test('SocialPreferencesRepository fails closed when active module is not social', () async {
    var called = false;
    final adapter = _CaptureAdapter((_) {
      called = true;
      return ResponseBody.fromString('', 204);
    });
    final config = AppConfig.fromValues(
      environment: 'testing',
      supabaseUrl: 'https://synthetic.supabase.co',
      publicKey: 'sb_publishable_synthetic',
      apiBaseUrl: 'https://andril.invalid:8443/',
    );
    final session = SessionController(_TestBackendSource());
    await session.start();
    session.setModuleAdmission(
      owner: session.backendSession!,
      module: 'learning',
      authorized: true,
      setActive: true,
    );

    final api = AndrilApiClient(config, session, adapter: adapter);
    final repo = SocialPreferencesRepository(
      sessionController: session,
      apiClient: api,
    );

    final result = await repo.updatePreferences(
      SocialPreferencesModel(selectedInterests: const {'music'}),
    );
    expect(result.isFailure, isTrue);
    expect(result.failureType, SocialPreferencesFailureType.unauthorized);
    expect(called, isFalse);

    repo.dispose();
    session.dispose();
  });
}
