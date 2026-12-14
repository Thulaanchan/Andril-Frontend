import 'package:andril_mobile/features/hobbies/discovery/presentation/screens/hobbies_people_discovery_screen.dart';
import 'dart:convert';
import 'dart:typed_data';

import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/app/router/hobbies_router.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/features/hobbies/connections/data/repositories/http_hobbies_community_repository.dart';
import 'package:andril_mobile/features/hobbies/discovery/presentation/widgets/hobbies_people_discovery_route_entry.dart';
import 'package:andril_mobile/features/hobbies/presentation/widgets/hobbies_bottom_nav_bar.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../shared_core/authentication/foundation_fakes.dart';

const _peerId = '22222222-2222-4222-8222-222222222222';
const _ownerId = '11111111-1111-4111-8111-111111111111';
const _requestId = '33333333-3333-4333-8333-333333333333';

class _HobbiesPolicy implements HobbiesAccessPolicy {
  const _HobbiesPolicy(this.session);

  final SessionController session;

  @override
  bool get isAuthenticated => session.phase == SessionPhase.signedIn;

  @override
  bool get isHobbiesActivated => session.isModuleHomeAuthorized('hobbies');
}

class _SessionSource extends FakeSessionSource implements BackendSessionSource {
  _SessionSource()
    : super(
        restored: const SessionEvent(
          SessionEventKind.initial,
          subject: 'hobbies-disc-subject',
        ),
      );

  @override
  BackendCredential? get backendCredential => BackendCredential(
    'hobbies-disc-subject',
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
  ) => handler(options);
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
  testWidgets(
    'Discovery opens a scoped profile with server-confirmed actions',
    (tester) async {
      final session = SessionController(_SessionSource());
      await session.start();
      final owner = session.backendSession!;
      session.setModuleAdmission(
        owner: owner,
        module: 'hobbies',
        authorized: true,
        setActive: true,
      );
      var pending = false;
      var sends = 0;
      final api = AndrilApiClient(
        AppConfig.fromValues(
          environment: 'testing',
          supabaseUrl: 'https://synthetic.supabase.co',
          publicKey: 'sb_publishable_synthetic',
          apiBaseUrl: 'https://api.example.invalid',
        ),
        session,
        adapter: _TestAdapter((request) async {
          const dto = {
            'id': _requestId,
            'peerProfileId': _peerId,
            'status': 1,
            'isRequester': true,
            'revision': 1,
            'updatedAtUtc': '2026-12-01T12:00:00Z',
          };
          switch ((request.method, request.uri.path)) {
            case ('GET', '/api/v1/hobbies/people'):
              return _jsonResponse(200, {
                'people': [
                  {
                    'profileId': _peerId,
                    'displayName': 'Scoped peer',
                    'interests': ['Trails'],
                  },
                ],
              });
            case ('GET', '/api/v1/hobbies/connections'):
              return _jsonResponse(200, {
                'connections': [if (pending) dto],
              });
            case ('POST', '/api/v1/hobbies/connections'):
              sends++;
              pending = true;
              return _jsonResponse(200, dto);
            default:
              return _jsonResponse(404, {});
          }
        }),
      );
      final repo = HttpHobbiesCommunityRepository(
        apiClient: api,
        sessionController: session,
      );
      final router = createHobbiesRouter(
        accessPolicy: _HobbiesPolicy(session),
        initialLocation: HobbiesRoutes.peopleDiscovery,
        communityRepositoryBuilder: () => repo,
        currentHobbiesUserIdResolver: () => _ownerId,
        refreshListenable: session,
      );
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Scoped peer'));
      await tester.pumpAndSettle();
      expect(find.text('Member Profile'), findsOneWidget);
      expect(find.text('Scoped peer'), findsOneWidget);

      await tester.tap(find.byKey(const Key('hobbies_visitor_connect_btn')));
      await tester.pumpAndSettle();
      expect(sends, 1);
      expect(find.text('Request Sent (Cancel)'), findsOneWidget);

      router.go(HobbiesRoutes.visitorProfileLocation(_requestId));
      await tester.pumpAndSettle();
      expect(find.text('Scoped peer'), findsNothing);
      expect(
        find.byKey(const Key('hobbies_visitor_unavailable_state')),
        findsOneWidget,
      );

      router.go(HobbiesRoutes.visitorProfileLocation(_peerId));
      await tester.pumpAndSettle();
      expect(find.text('Scoped peer'), findsOneWidget);
      session.setModuleAdmission(
        owner: owner,
        module: 'hobbies',
        authorized: false,
        setActive: false,
      );
      await tester.pumpAndSettle();
      expect(find.text('Scoped peer'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
      router.dispose();
      api.close();
      session.dispose();
    },
  );

  testWidgets('HobbiesPeopleDiscoveryRouteEntry loads people from HTTP', (
    tester,
  ) async {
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
      adapter: _TestAdapter(
        (_) async => _jsonResponse(200, {
          'people': [
            {
              'profileId': _peerId,
              'displayName': 'Nivetha Raj',
              'activityStyle': 'Hiking',
              'interests': ['Trails', 'Camping'],
            },
          ],
        }),
      ),
    );
    final repo = HttpHobbiesCommunityRepository(
      apiClient: api,
      sessionController: session,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: HobbiesPeopleDiscoveryRouteEntry(
          repositoryBuilder: () => repo,
          onPersonTap: (_) {},
          onConnectionsTap: () {},
          onBackTap: () {},
          onTabSelected: (_) {},
          availableNavTabs: const {HobbiesNavTab.home, HobbiesNavTab.explore},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Nivetha Raj'), findsOneWidget);
    expect(
      tester
          .widget<HobbiesPeopleDiscoveryScreen>(
            find.byType(HobbiesPeopleDiscoveryScreen),
          )
          .initialPeople!
          .single
          .isVerified,
      isFalse,
    );
    expect(find.text('Hiking'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    session.dispose();
  });

  testWidgets('HobbiesPeopleDiscoveryRouteEntry shows error on 403', (
    tester,
  ) async {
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
    final repo = HttpHobbiesCommunityRepository(
      apiClient: api,
      sessionController: session,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: HobbiesPeopleDiscoveryRouteEntry(
          repositoryBuilder: () => repo,
          onPersonTap: (_) {},
          onConnectionsTap: () {},
          onBackTap: () {},
          onTabSelected: (_) {},
          availableNavTabs: const {HobbiesNavTab.home, HobbiesNavTab.explore},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Access denied for Hobbies discovery.'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    session.dispose();
  });
}
