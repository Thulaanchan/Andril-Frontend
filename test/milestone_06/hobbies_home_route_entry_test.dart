import 'dart:typed_data';

import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/features/hobbies/andril_map/data/repositories/http_hobbies_map_flight_points_repository.dart';
import 'package:andril_mobile/features/hobbies/connections/data/repositories/http_hobbies_community_repository.dart';
import 'package:andril_mobile/features/hobbies/home/screens/hobbies_home_route_entry.dart';
import 'package:andril_mobile/features/hobbies/home/screens/hobbies_home_screen.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../shared_core/authentication/foundation_fakes.dart';

class _HobbiesSessionSource extends FakeSessionSource
    implements BackendSessionSource {
  _HobbiesSessionSource()
      : super(
          restored: const SessionEvent(
            SessionEventKind.initial,
            subject: 'hobbies-home-subject',
          ),
        );

  @override
  BackendCredential? get backendCredential => BackendCredential(
        'hobbies-home-subject',
        'controlled.jwt.token',
        emailConfirmed: true,
        expiresAtUtc: DateTime.now().toUtc().add(const Duration(hours: 1)),
      );

  @override
  Future<void> refreshBackendCredential(BackendCredential rejected) async {}
}

class _Adapter implements HttpClientAdapter {
  _Adapter(this.handler);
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

  setUp(() async {
    session = SessionController(_HobbiesSessionSource());
    await session.start();
    session.setModuleAdmission(
      owner: session.backendSession!,
      module: 'hobbies',
      authorized: true,
      setActive: true,
    );
  });

  testWidgets('loads authoritative flight points and discovery preview', (
    tester,
  ) async {
    final api = AndrilApiClient(
      AppConfig.fromValues(
        environment: 'testing',
        supabaseUrl: 'https://synthetic.supabase.co',
        publicKey: 'sb_publishable_synthetic',
        apiBaseUrl: 'https://api.example.invalid',
      ),
      session,
      adapter: _Adapter((options) async {
        if (options.path.contains('flight-points/balance')) {
          return ResponseBody.fromString(
            '{"netBalance":99}',
            200,
            headers: const {
              'content-type': ['application/json'],
            },
          );
        }
        if (options.path.contains('/people')) {
          return ResponseBody.fromString(
            '{"people":[{"profileId":"11111111-1111-4111-8111-111111111111","displayName":"Ada","activityStyle":"Chess","interests":["Chess"]}]}',
            200,
            headers: const {
              'content-type': ['application/json'],
            },
          );
        }
        return ResponseBody.fromString('{}', 404);
      }),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: HobbiesHomeRouteEntry(
          mapRepositoryBuilder: () => HttpHobbiesMapFlightPointsRepository(
            sessionController: session,
            apiClient: api,
          ),
          communityRepositoryBuilder: () => HttpHobbiesCommunityRepository(
            sessionController: session,
            apiClient: api,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.byType(HobbiesHomeScreen), findsOneWidget);
    expect(find.text('Ada'), findsOneWidget);
    expect(find.text('Unable to load Hobbies home.'), findsNothing);
  });
}