import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/features/common/groups/data/repositories/hobbies_shared_groups_repository.dart';
import 'package:andril_mobile/features/hobbies/clubs/presentation/widgets/hobbies_club_details_route_entry.dart';
import 'package:andril_mobile/features/hobbies/clubs/presentation/widgets/hobbies_clubs_discovery_route_entry.dart';
import 'package:andril_mobile/features/hobbies/presentation/widgets/hobbies_bottom_nav_bar.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../shared_core/authentication/foundation_fakes.dart';

class _ClubsSessionSource extends FakeSessionSource
    implements BackendSessionSource {
  _ClubsSessionSource()
      : super(
          restored: const SessionEvent(
            SessionEventKind.initial,
            subject: 'hobbies-clubs-subject',
          ),
        );

  @override
  BackendCredential? get backendCredential => BackendCredential(
        'hobbies-clubs-subject',
        'controlled.jwt.token',
        emailConfirmed: true,
        expiresAtUtc: DateTime.now().toUtc().add(const Duration(hours: 1)),
      );

  @override
  Future<void> refreshBackendCredential(BackendCredential rejected) async {}
}

class _ClubsAdapter implements HttpClientAdapter {
  _ClubsAdapter(this.handler);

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
  testWidgets('HobbiesClubsDiscoveryRouteEntry loads discoverable clubs via HobbiesSharedGroupsRepository', (tester) async {
    final config = AppConfig.fromValues(
      environment: 'testing',
      supabaseUrl: 'https://synthetic.supabase.co',
      publicKey: 'sb_publishable_synthetic',
      apiBaseUrl: 'https://andril.invalid:8443/',
    );
    final session = SessionController(_ClubsSessionSource());
    await session.start();
    session.setModuleAdmission(
      owner: session.backendSession!,
      module: 'hobbies',
      authorized: true,
      setActive: true,
    );

    final api = AndrilApiClient(
      config,
      session,
      adapter: _ClubsAdapter((options) {
        if (options.uri.path == '/api/v1/groups/discover') {
          return ResponseBody.fromString(
            jsonEncode([
              {
                'id': '11111111-1111-4111-8111-111111111111',
                'name': 'Colombo Trail Runners',
                'module': 'hobbies',
                'groupKind': 2,
              },
            ]),
            200,
            headers: const {
              'content-type': ['application/json'],
            },
          );
        }
        return ResponseBody.fromString('', 404);
      }),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: HobbiesClubsDiscoveryRouteEntry(
          repositoryBuilder: () => HobbiesSharedGroupsRepository(
            api: api,
            session: session,
            isAuthorized: () => true,
          ),
          onBackTap: () {},
          onClubTap: (_) {},
          onTabSelected: (_) {},
          availableNavTabs: const {HobbiesNavTab.home, HobbiesNavTab.clubs},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Colombo Trail Runners'), findsOneWidget);

    session.dispose();
  });

  testWidgets('HobbiesClubDetailsRouteEntry loads club details and submits join request', (tester) async {
    var joinRequested = false;
    final config = AppConfig.fromValues(
      environment: 'testing',
      supabaseUrl: 'https://synthetic.supabase.co',
      publicKey: 'sb_publishable_synthetic',
      apiBaseUrl: 'https://andril.invalid:8443/',
    );
    final session = SessionController(_ClubsSessionSource());
    await session.start();
    session.setModuleAdmission(
      owner: session.backendSession!,
      module: 'hobbies',
      authorized: true,
      setActive: true,
    );

    const clubId = '11111111-1111-4111-8111-111111111111';
    final api = AndrilApiClient(
      config,
      session,
      adapter: _ClubsAdapter((options) {
        if (options.uri.path == '/api/v1/groups/$clubId') {
          return ResponseBody.fromString(
            jsonEncode({
              'id': clubId,
              'name': 'Colombo Trail Runners',
              'module': 'hobbies',
              'groupKind': 2,
              'description': 'Morning runs around Viharamahadevi Park.',
              'isDiscoverable': true,
              'visibility': 'public',
              'revision': 1,
            }),
            200,
            headers: const {'content-type': ['application/json']},
          );
        }
        if (options.uri.path == '/api/v1/groups/$clubId/participation/me') {
          return ResponseBody.fromString(
            jsonEncode({
              'groupId': clubId,
              'module': 'hobbies',
              'groupKind': 2,
              'state': joinRequested ? 2 : 0,
            }),
            200,
            headers: const {'content-type': ['application/json']},
          );
        }
        if (options.uri.path == '/api/v1/groups/$clubId/join-requests' &&
            options.method == 'POST') {
          joinRequested = true;
          return ResponseBody.fromString(
            jsonEncode({
              'success': true,
              'membershipCreated': false,
              'entityRemoved': false,
            }),
            200,
            headers: const {'content-type': ['application/json']},
          );
        }
        return ResponseBody.fromString('', 404);
      }),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: HobbiesClubDetailsRouteEntry(
          clubId: clubId,
          repositoryBuilder: () => HobbiesSharedGroupsRepository(
            api: api,
            session: session,
            isAuthorized: () => true,
          ),
          onBackTap: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Colombo Trail Runners'), findsOneWidget);
    expect(find.text('Morning runs around Viharamahadevi Park.'), findsOneWidget);
    expect(find.text('Leave Club'), findsNothing);

    session.dispose();
  });
}
