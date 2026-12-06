import 'dart:convert';
import 'dart:typed_data';

import 'package:andril_mobile/app/router/hobbies_router.dart';
import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/features/hobbies/andril_map/data/repositories/http_hobbies_map_flight_points_repository.dart';
import 'package:andril_mobile/features/hobbies/andril_map/presentation/widgets/hobbies_map_browse_route_entry.dart';
import 'package:andril_mobile/features/hobbies/home/screens/hobbies_home_screen.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../shared_core/authentication/foundation_fakes.dart';

const _attrId = '33333333-3333-4333-8333-333333333333';

class _SessionSource extends FakeSessionSource implements BackendSessionSource {
  _SessionSource()
      : super(
          restored: const SessionEvent(
            SessionEventKind.initial,
            subject: 'hobbies-map-subject',
          ),
        );

  @override
  BackendCredential? get backendCredential => BackendCredential(
        'hobbies-map-subject',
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
  testWidgets('HobbiesMapBrowseRouteEntry loads attractions from HTTP',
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
      adapter: _TestAdapter((_) async => _jsonResponse(200, [
            {
              'attractionId': _attrId,
              'name': 'Galle Fort Lighthouse',
              'category': 'Heritage',
              'description': 'Historic coastal lighthouse.',
              'latitude': 6.0247,
              'longitude': 80.2194,
              'distanceMeters': 120.0,
              'isFirstExplorerRewardAvailable': true,
              'contributorCount': 0,
            },
          ])),
    );
    final repo = HttpHobbiesMapFlightPointsRepository(
      apiClient: api,
      sessionController: session,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: HobbiesMapBrowseRouteEntry(
          repositoryBuilder: () => repo,
          onAttractionTap: (_) {},
          onSubmissionsTap: () {},
          onBackTap: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Heritage'), findsWidgets);

    await tester.pumpWidget(const SizedBox.shrink());
    session.dispose();
  });

  testWidgets('HobbiesMapBrowseRouteEntry shows accessDenied on 403',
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
      adapter: _TestAdapter((_) async => _jsonResponse(403, {})),
    );
    final repo = HttpHobbiesMapFlightPointsRepository(
      apiClient: api,
      sessionController: session,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: HobbiesMapBrowseRouteEntry(
          repositoryBuilder: () => repo,
          onAttractionTap: (_) {},
          onSubmissionsTap: () {},
          onBackTap: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('hobbies_map_access_denied_state')),
        findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    session.dispose();
  });

  testWidgets(
      'createHobbiesRouter enables HobbiesHomeScreen.onMapTap when mapRepositoryBuilder is provided',
      (tester) async {
    final session = SessionController(_SessionSource());
    await session.start();
    final api = AndrilApiClient(
      AppConfig.fromValues(
        environment: 'testing',
        supabaseUrl: 'https://synthetic.supabase.co',
        publicKey: 'sb_publishable_synthetic',
        apiBaseUrl: 'https://api.example.invalid',
      ),
      session,
      adapter: _TestAdapter((_) async => _jsonResponse(200, {'items': []})),
    );
    final repo = HttpHobbiesMapFlightPointsRepository(
      apiClient: api,
      sessionController: session,
    );
    final router = createHobbiesRouter(
      accessPolicy: const _AuthorizedHobbiesPolicy(),
      mapRepositoryBuilder: () => repo,
      initialLocation: HobbiesRoutes.home,
    );

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    final home = tester.widget<HobbiesHomeScreen>(find.byType(HobbiesHomeScreen));
    expect(home.onMapTap, isNotNull);
    home.onMapTap!();
    await tester.pumpAndSettle();

    expect(find.byType(HobbiesMapBrowseRouteEntry), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    router.dispose();
    session.dispose();
  });
}

class _AuthorizedHobbiesPolicy implements HobbiesAccessPolicy {
  const _AuthorizedHobbiesPolicy();
  @override
  bool get isAuthenticated => true;
  @override
  bool get isHobbiesActivated => true;
}
