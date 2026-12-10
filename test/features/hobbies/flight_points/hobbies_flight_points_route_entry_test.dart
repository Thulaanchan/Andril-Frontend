import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/features/hobbies/andril_map/data/repositories/http_hobbies_map_flight_points_repository.dart';
import 'package:andril_mobile/features/hobbies/flight_points/presentation/widgets/hobbies_flight_points_route_entry.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../shared_core/authentication/foundation_fakes.dart';

class _SessionSource extends FakeSessionSource implements BackendSessionSource {
  _SessionSource()
    : super(
        restored: const SessionEvent(
          SessionEventKind.initial,
          subject: 'hobbies-fp-subject',
        ),
      );

  @override
  BackendCredential? get backendCredential => BackendCredential(
    'hobbies-fp-subject',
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
    'HobbiesFlightPointsRouteEntry loads summary and history from HTTP',
    (tester) async {
      final session = SessionController(_SessionSource());
      await session.start();
      session.setModuleAdmission(
        owner: session.backendSession!,
        module: 'hobbies',
        authorized: true,
        setActive: true,
      );
      var balance = 45;
      final api = AndrilApiClient(
        AppConfig.fromValues(
          environment: 'testing',
          supabaseUrl: 'https://synthetic.supabase.co',
          publicKey: 'sb_publishable_synthetic',
          apiBaseUrl: 'https://api.example.invalid',
        ),
        session,
        adapter: _TestAdapter((options) async {
          if (options.uri.path.endsWith('/history')) {
            return _jsonResponse(200, {
              'items': [
                {
                  'entryId': '44444444-4444-4444-8444-444444444444',
                  'title': 'First Explorer',
                  'attractionName': 'Galle Fort',
                  'pointsDelta': 15,
                  'entryType': 'firstExplorerBonus',
                  'createdAtUtc': '2026-12-01T12:00:00Z',
                },
              ],
            });
          }
          return _jsonResponse(200, {'netBalance': balance});
        }),
      );
      final repo = HttpHobbiesMapFlightPointsRepository(
        apiClient: api,
        sessionController: session,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: HobbiesFlightPointsRouteEntry(
            repositoryBuilder: () => repo,
            onExploreMapTap: () {},
            onViewHistoryTap: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('45'), findsWidgets);
      expect(find.text('First Explorer'), findsOneWidget);
      balance = 50;
      await tester.tap(find.byTooltip('Refresh Flight Points'));
      await tester.pumpAndSettle();
      expect(find.textContaining('50'), findsWidgets);
      expect(find.textContaining('45'), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      session.dispose();
    },
  );

  for (final status in [401, 403]) {
    testWidgets(
      'HobbiesFlightPointsRouteEntry shows accessDenied on HTTP $status',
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
          adapter: _TestAdapter((_) async => _jsonResponse(status, {})),
        );
        final repo = HttpHobbiesMapFlightPointsRepository(
          apiClient: api,
          sessionController: session,
        );

        await tester.pumpWidget(
          MaterialApp(
            home: HobbiesFlightPointsRouteEntry(
              repositoryBuilder: () => repo,
              onExploreMapTap: () {},
              onViewHistoryTap: () {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('hobbies_fp_access_denied_state')),
          findsOneWidget,
        );

        await tester.pumpWidget(const SizedBox.shrink());
        session.dispose();
      },
    );
  }

  testWidgets(
    'history retries the failed offset and hides the ledger on denial',
    (tester) async {
      final session = SessionController(_SessionSource());
      await session.start();
      session.setModuleAdmission(
        owner: session.backendSession!,
        module: 'hobbies',
        authorized: true,
        setActive: true,
      );
      final offsets = <int>[];
      final pageFailure = Completer<ResponseBody>();
      final api = AndrilApiClient(
        AppConfig.fromValues(
          environment: 'testing',
          supabaseUrl: 'https://synthetic.supabase.co',
          publicKey: 'sb_publishable_synthetic',
          apiBaseUrl: 'https://api.example.invalid',
        ),
        session,
        adapter: _TestAdapter((options) async {
          expect(options.uri.path, '/api/v1/hobbies/flight-points/history');
          final offset = int.parse(options.uri.queryParameters['offset']!);
          expect(options.uri.queryParameters['limit'], '20');
          offsets.add(offset);
          if (offset == 20 &&
              offsets.where((value) => value == 20).length == 1) {
            return pageFailure.future;
          }
          if (offset == 40) {
            return _jsonResponse(403, {});
          }
          return _jsonResponse(200, {
            'items': [
              for (var i = offset; i < offset + 20; i++)
                {
                  'ledgerEntryId': 'entry-$i',
                  'contributionId': 'contribution-$i',
                  'title': 'Entry $i',
                  'pointsDelta': 5,
                  'entryType': 1,
                  'rewardType': 1,
                  'createdAtUtc': '2026-12-01T12:00:00Z',
                },
            ],
          });
        }),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: HobbiesFlightPointsHistoryRouteEntry(
            repositoryBuilder: () => HttpHobbiesMapFlightPointsRepository(
              apiClient: api,
              sessionController: session,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Entry 0'), findsOneWidget);

      await tester.tap(find.byTooltip('Refresh Flight Points history'));
      await tester.pumpAndSettle();
      expect(offsets, [0, 0]);
      expect(find.text('Entry 0'), findsOneWidget);

      await tester.tap(find.text('Load more'));
      await tester.pump();
      expect(find.text('Entry 0'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(find.text('Load more'), findsNothing);
      pageFailure.complete(_jsonResponse(503, {}));
      await tester.pumpAndSettle();
      expect(find.text('Entry 0'), findsOneWidget);
      expect(
        find.text('Unable to load more Flight Points history.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(offsets, [0, 0, 20, 20]);
      expect(find.text('Entry 0'), findsOneWidget);

      await tester.tap(find.text('Load more'));
      await tester.pumpAndSettle();
      expect(offsets, [0, 0, 20, 20, 40]);
      expect(find.text('Entry 0'), findsNothing);
      expect(find.text('Retry'), findsNothing);
      expect(
        find.text(
          'Access to Flight Points ledger requires an active Hobbies profile.',
        ),
        findsOneWidget,
      );

      await tester.pumpWidget(const SizedBox.shrink());
      session.dispose();
    },
  );
}
