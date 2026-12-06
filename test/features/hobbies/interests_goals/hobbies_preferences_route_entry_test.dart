import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/features/hobbies/connections/data/repositories/http_hobbies_community_repository.dart';
import 'package:andril_mobile/features/hobbies/interests_goals/presentation/screens/hobbies_preferences_screen.dart';
import 'package:andril_mobile/features/hobbies/interests_goals/presentation/widgets/hobbies_preferences_route_entry.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../shared_core/authentication/foundation_fakes.dart';

class _SessionSource extends FakeSessionSource implements BackendSessionSource {
  _SessionSource()
      : super(
          restored: const SessionEvent(
            SessionEventKind.initial,
            subject: 'hobbies-pref-subject',
          ),
        );

  @override
  BackendCredential? get backendCredential => BackendCredential(
        'hobbies-pref-subject',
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

ResponseBody _jsonResponse(int statusCode, Object body) =>
    ResponseBody.fromBytes(
      Uint8List.fromList(utf8.encode(jsonEncode(body))),
      statusCode,
      headers: const <String, List<String>>{
        'content-type': ['application/json; charset=utf-8'],
      },
    );

void main() {
  testWidgets('HobbiesPreferencesRouteEntry loads ready state from HTTP',
      (tester) async {
    final session = SessionController(_SessionSource());
    await session.start();
    session.setModuleAdmission(
      owner: session.backendSession!,
      module: 'hobbies',
      authorized: true,
      setActive: true,
    );
    final api = AndrilApiClient(
      AppConfig.fromValues(
        environment: 'testing',
        supabaseUrl: 'https://synthetic.supabase.co',
        publicKey: 'sb_publishable_synthetic',
        apiBaseUrl: 'https://api.example.invalid',
      ),
      session,
      adapter: _TestAdapter((_) async => _jsonResponse(200, {
            'interests': ['pottery'],
            'activityStyle': 'solo',
            'isDiscoverableForConnections': true,
            'revision': 2,
            'updatedAtUtc': '2026-12-01T10:00:00Z',
          })),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: HobbiesPreferencesRouteEntry(
          repositoryBuilder: () => HttpHobbiesCommunityRepository(
            sessionController: session,
            apiClient: api,
          ),
          onBack: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    final screen = tester.widget<HobbiesPreferencesScreen>(
      find.byType(HobbiesPreferencesScreen),
    );
    expect(screen.screenState, HobbiesPreferencesScreenState.ready);
    expect(screen.initialPreferences.selectedInterestIds, ['pottery']);
    expect(screen.initialPreferences.revision, 2);
    api.close();
    session.dispose();
  });

  testWidgets('HobbiesPreferencesRouteEntry shows accessDenied on 403',
      (tester) async {
    final session = SessionController(_SessionSource());
    await session.start();
    session.setModuleAdmission(
      owner: session.backendSession!,
      module: 'hobbies',
      authorized: true,
      setActive: true,
    );
    final api = AndrilApiClient(
      AppConfig.fromValues(
        environment: 'testing',
        supabaseUrl: 'https://synthetic.supabase.co',
        publicKey: 'sb_publishable_synthetic',
        apiBaseUrl: 'https://api.example.invalid',
      ),
      session,
      adapter: _TestAdapter((_) async => _jsonResponse(403, {'status': 403})),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: HobbiesPreferencesRouteEntry(
          repositoryBuilder: () => HttpHobbiesCommunityRepository(
            sessionController: session,
            apiClient: api,
          ),
          onBack: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('hobbies_preferences_provisional_banner')), findsNothing);
    expect(find.byKey(const Key('hobbies_preferences_save_button')), findsNothing);
    api.close();
    session.dispose();
  });
}
