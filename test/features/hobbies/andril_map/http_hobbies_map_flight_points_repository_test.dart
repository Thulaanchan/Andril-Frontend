import 'dart:convert';
import 'dart:typed_data';

import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/features/hobbies/andril_map/data/repositories/http_hobbies_map_flight_points_repository.dart';
import 'package:andril_mobile/features/hobbies/flight_points/domain/entities/hobbies_flight_point_transaction.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:andril_mobile/features/hobbies/flight_points/presentation/widgets/hobbies_flight_points_route_entry.dart';
import 'package:andril_mobile/features/hobbies/flight_points/presentation/screens/hobbies_flight_points_history_screen.dart';

import '../../../shared_core/authentication/foundation_fakes.dart';

const _attractionId = '11111111-1111-4111-8111-111111111111';
const _captureId = '22222222-2222-4222-8222-222222222222';
const _contribId = '33333333-3333-4333-8333-333333333333';

class _HobbiesSessionSource extends FakeSessionSource
    implements BackendSessionSource {
  _HobbiesSessionSource()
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
  ) => handler(options);
}

ResponseBody _jsonResponse(int statusCode, Object? body) {
  final headers = statusCode == 204
      ? <String, List<String>>{}
      : const <String, List<String>>{
          'content-type': ['application/json; charset=utf-8'],
        };
  final bytes = statusCode == 204
      ? Uint8List(0)
      : Uint8List.fromList(utf8.encode(jsonEncode(body)));
  return ResponseBody.fromBytes(bytes, statusCode, headers: headers);
}

Future<SessionController> _createAuthorizedHobbiesSession({
  String activeModule = 'hobbies',
}) async {
  final source = _HobbiesSessionSource();
  final controller = SessionController(source);
  await controller.start();
  controller.setModuleAdmission(
    owner: controller.backendSession!,
    module: activeModule,
    authorized: true,
    setActive: true,
  );
  return controller;
}

AppConfig _testConfig() => AppConfig.fromValues(
  environment: 'testing',
  supabaseUrl: 'https://synthetic.supabase.co',
  publicKey: 'sb_publishable_synthetic',
  apiBaseUrl: 'https://api.example.invalid',
);

void main() {
  test(
    'Map media uses owner-scoped upload, verification and cleanup',
    () async {
      final session = await _createAuthorizedHobbiesSession();
      final owner = session.backendSession!;
      final calls = <String>[];
      const photos = '/api/v1/hobbies/map/capture-sessions/$_captureId/photos';
      final jpeg = Uint8List.fromList([0xff, 0xd8, 0xff, 0xd9]);
      final api = AndrilApiClient(
        _testConfig(),
        session,
        adapter: _TestAdapter((request) async {
          final path = request.uri.path;
          calls.add('${request.method} $path');
          expect(request.uri.queryParameters, {'attractionId': _attractionId});
          if (path == photos) {
            expect(request.contentType, 'image/jpeg');
            expect(request.data, orderedEquals(jpeg));
            return _jsonResponse(200, {
              'mediaId': _contribId,
              'captureChallenge': _attractionId,
              'uploadExpiresAtUtc': '2026-12-10T12:00:00Z',
            });
          }
          return _jsonResponse(204, null);
        }),
      );
      addTearDown(session.dispose);
      addTearDown(api.close);
      final receipt = await api.uploadHobbiesMapCapturePhoto(
        owner,
        captureSessionId: _captureId,
        attractionId: _attractionId,
        jpeg: jpeg,
      );
      expect(receipt.mediaId, _contribId);
      await api.completeHobbiesMapCapturePhoto(
        owner,
        captureSessionId: _captureId,
        attractionId: _attractionId,
        mediaId: receipt.mediaId,
      );
      await api.deleteUncommittedHobbiesMapCapturePhoto(
        owner,
        captureSessionId: _captureId,
        attractionId: _attractionId,
        mediaId: receipt.mediaId,
      );
      session.setModuleAdmission(
        owner: owner,
        module: 'hobbies',
        authorized: false,
        setActive: false,
      );
      await expectLater(
        api.uploadHobbiesMapCapturePhoto(
          owner,
          captureSessionId: _captureId,
          attractionId: _attractionId,
          jpeg: jpeg,
        ),
        throwsA(isA<HandoffFailure>()),
      );
      expect(calls, [
        'POST $photos',
        'POST $photos/$_contribId/complete',
        'DELETE $photos/$_contribId',
      ]);
    },
  );

  group('HttpHobbiesMapFlightPointsRepository', () {
    test('does not apply moderation status for another contribution', () async {
      final session = await _createAuthorizedHobbiesSession();
      final api = AndrilApiClient(
        _testConfig(),
        session,
        adapter: _TestAdapter(
          (_) async => _jsonResponse(200, {
            'contributionId': _attractionId,
            'moderationStatus': 'Approved',
          }),
        ),
      );
      addTearDown(session.dispose);
      addTearDown(api.close);
      final repo = HttpHobbiesMapFlightPointsRepository(
        apiClient: api,
        sessionController: session,
      );
      await expectLater(
        repo.getContributionModerationStatus(_contribId),
        throwsA(
          isA<HandoffFailure>().having(
            (failure) => failure.issue,
            'issue',
            HandoffIssue.invalidResponse,
          ),
        ),
      );
    });

    test('rejects Map rows without valid coordinates', () async {
      final session = await _createAuthorizedHobbiesSession();
      var row = <String, Object?>{'longitude': 80.0};
      final api = AndrilApiClient(
        _testConfig(),
        session,
        adapter: _TestAdapter(
          (_) async => _jsonResponse(200, [
            {'attractionId': _attractionId, 'name': 'Lighthouse', ...row},
          ]),
        ),
      );
      addTearDown(session.dispose);
      addTearDown(api.close);
      final repo = HttpHobbiesMapFlightPointsRepository(
        apiClient: api,
        sessionController: session,
      );
      for (final invalid in [
        {'longitude': 80.0},
        {'latitude': 91.0, 'longitude': 80.0},
        {'latitude': 6.0, 'longitude': 181.0},
      ]) {
        row = invalid;
        await expectLater(
          repo.discoverAttractions(),
          throwsA(
            isA<HandoffFailure>().having(
              (failure) => failure.issue,
              'issue',
              HandoffIssue.invalidResponse,
            ),
          ),
        );
      }
    });

    test(
      'executes capture session, attraction discovery, contribution, and status',
      () async {
        final session = await _createAuthorizedHobbiesSession();
        final calls = <String>[];
        final api = AndrilApiClient(
          _testConfig(),
          session,
          adapter: _TestAdapter((options) async {
            calls.add('${options.method} ${options.uri.path}');
            if (options.uri.path == '/api/v1/hobbies/map/capture-sessions') {
              return _jsonResponse(200, {
                'sessionId': _captureId,
                'attractionId': _attractionId,
                'startedAtUtc': '2026-12-01T10:00:00Z',
              });
            }
            if (options.uri.path.endsWith('/complete')) {
              return _jsonResponse(204, null);
            }
            if (options.uri.path == '/api/v1/hobbies/map/attractions') {
              return _jsonResponse(200, [
                {
                  'id': _attractionId,
                  'name': 'Temple of the Tooth',
                  'category': 'Heritage',
                  'description': 'Historic landmark',
                  'latitude': 7.2936,
                  'longitude': 80.6413,
                },
              ]);
            }
            if (options.uri.path == '/api/v1/hobbies/map/contributions') {
              final body = options.data;
              expect(body is String ? jsonDecode(body) : body, {
                'attractionId': _attractionId,
                'captureSessionId': _captureId,
                'latitude': 7.2936,
                'longitude': 80.6413,
                'accuracyMeters': 10.0,
                'capturedAtUtc': '2026-12-01T10:01:00.000Z',
                'privatePhotoStorageObjectKey': 'fixture-private-reference',
                'description': 'Morning mist',
              });
              return _jsonResponse(200, {
                'outcome': 'Created',
                'contributionId': _contribId,
              });
            }
            return _jsonResponse(200, {
              'contributionId': _contribId,
              'moderationStatus': 'Pending',
            });
          }),
        );
        final repo = HttpHobbiesMapFlightPointsRepository(
          sessionController: session,
          apiClient: api,
        );

        final started = await repo.startCaptureSession(_attractionId);
        expect(started['sessionId'], _captureId);
        await repo.completeCaptureSession(
          _captureId,
          attractionId: _attractionId,
        );

        final attractions = await repo.discoverAttractions();
        expect(attractions, hasLength(1));
        expect(attractions.single.name, 'Temple of the Tooth');

        final submitted = await repo.submitContribution(
          attractionId: _attractionId,
          captureSessionId: _captureId,
          latitude: 7.2936,
          longitude: 80.6413,
          accuracyMeters: 10.0,
          capturedAtUtc: DateTime.utc(2026, 12, 1, 10, 1),
          privatePhotoStorageObjectKey: 'fixture-private-reference',
          description: 'Morning mist',
        );
        expect(submitted['contributionId'], _contribId);

        final status = await repo.getContributionModerationStatus(_contribId);
        expect(status, 'Pending');

        expect(calls, [
          'POST /api/v1/hobbies/map/capture-sessions',
          'POST /api/v1/hobbies/map/capture-sessions/$_captureId/complete',
          'GET /api/v1/hobbies/map/attractions',
          'POST /api/v1/hobbies/map/contributions',
          'GET /api/v1/hobbies/map/contributions/$_contribId',
        ]);
        api.close();
        session.dispose();
      },
    );

    test('reads flight points balance, history, and claims reward', () async {
      final session = await _createAuthorizedHobbiesSession();
      final calls = <String>[];
      final api = AndrilApiClient(
        _testConfig(),
        session,
        adapter: _TestAdapter((options) async {
          calls.add('${options.method} ${options.uri.path}');
          if (options.uri.path == '/api/v1/hobbies/flight-points/balance') {
            return _jsonResponse(200, {'netBalance': 15});
          }
          if (options.uri.path == '/api/v1/hobbies/flight-points/history') {
            return _jsonResponse(200, {
              'items': [
                {
                  'id': 'tx-1',
                  'type': 'FirstExplorerBonus',
                  'pointsDelta': 15,
                  'title': 'First Explorer',
                  'description': 'Temple visit',
                  'createdAtUtc': '2026-12-01T10:05:00Z',
                  'contributionId': _contribId,
                },
              ],
            });
          }
          return _jsonResponse(200, {
            'outcome': 'Granted',
            'pointsAwarded': 15,
            'includesFirstExplorerBonus': true,
            'netBalance': 15,
          });
        }),
      );
      final repo = HttpHobbiesMapFlightPointsRepository(
        sessionController: session,
        apiClient: api,
      );

      final summary = await repo.getFlightPointsSummary();
      expect(summary.currentBalance, 15);
      expect(summary.isAuthoritative, isTrue);

      final history = await repo.getFlightPointsHistory();
      expect(history, hasLength(1));
      expect(
        history.single.type,
        HobbiesFlightPointTransactionType.firstExplorerBonus,
      );

      final claim = await repo.claimContributionReward(
        _contribId,
        attractionId: _attractionId,
      );
      expect(claim['pointsAwarded'], 15);
      expect(calls, [
        'GET /api/v1/hobbies/flight-points/balance',
        'GET /api/v1/hobbies/flight-points/history',
        'POST /api/v1/hobbies/flight-points/contributions/$_contribId/claim',
      ]);
      api.close();
      session.dispose();
    });

    test(
      'canonical runtime ledger separates bonus, reversal and unavailable aggregate metrics',
      () async {
        final session = await _createAuthorizedHobbiesSession();
        final api = AndrilApiClient(
          _testConfig(),
          session,
          adapter: _TestAdapter((options) async {
            if (options.uri.path.endsWith('/balance'))
              return _jsonResponse(200, {'netBalance': 5});
            return _jsonResponse(200, {
              'items': [
                {
                  'ledgerEntryId': _captureId,
                  'contributionId': _contribId,
                  'attractionId': _attractionId,
                  'entryType': 1,
                  'rewardType': 2,
                  'pointsDelta': 10,
                  'createdAtUtc': '2026-12-01T10:00:00Z',
                },
                {
                  'ledgerEntryId': _attractionId,
                  'contributionId': _contribId,
                  'attractionId': _attractionId,
                  'entryType': 2,
                  'rewardType': 2,
                  'pointsDelta': -10,
                  'createdAtUtc': '2026-12-02T10:00:00Z',
                },
              ],
            });
          }),
        );
        final repo = HttpHobbiesMapFlightPointsRepository(
          sessionController: session,
          apiClient: api,
        );
        final summary = await repo.getFlightPointsSummary();
        expect(summary.currentBalance, 5);
        expect(summary.lifetimeEarned, isNull);
        expect(summary.approvedPlacesCount, isNull);
        final history = await repo.getFlightPointsHistory();
        expect(history.first.id, _captureId);
        expect(
          history.first.type,
          HobbiesFlightPointTransactionType.firstExplorerBonus,
        );
        expect(
          history.last.type,
          HobbiesFlightPointTransactionType.fraudReversal,
        );
        expect(history.last.pointsDelta, -10);
        api.close();
        session.dispose();
      },
    );

    testWidgets(
      'ledger history loads further pages without inventing totals or repeating entries',
      (tester) async {
        final session = await _createAuthorizedHobbiesSession();
        final offsets = <int>[];
        final api = AndrilApiClient(
          _testConfig(),
          session,
          adapter: _TestAdapter((options) async {
            final offset = int.parse(options.uri.queryParameters['offset']!);
            offsets.add(offset);
            return _jsonResponse(200, {
              'items': offset == 0
                  ? List.generate(
                      20,
                      (index) => {
                        'ledgerEntryId':
                            '${(index + 1).toString().padLeft(8, '0')}-1111-4111-8111-111111111111',
                        'contributionId': _contribId,
                        'attractionId': _attractionId,
                        'entryType': 1,
                        'rewardType': 1,
                        'pointsDelta': 5,
                        'createdAtUtc': '2026-12-01T10:00:00Z',
                      },
                    )
                  : [],
            });
          }),
        );
        final repo = HttpHobbiesMapFlightPointsRepository(
          sessionController: session,
          apiClient: api,
        );
        await tester.pumpWidget(
          MaterialApp(
            home: HobbiesFlightPointsHistoryRouteEntry(
              repositoryBuilder: () => repo,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Load more'), findsOneWidget);
        await tester.tap(find.text('Load more'));
        await tester.pumpAndSettle();
        expect(offsets, [0, 20]);
        expect(
          tester
              .widget<HobbiesFlightPointsHistoryScreen>(
                find.byType(HobbiesFlightPointsHistoryScreen),
              )
              .transactions,
          hasLength(20),
        );
        expect(find.text('Load more'), findsNothing);
        await tester.pumpWidget(const SizedBox());
        api.close();
        session.dispose();
      },
    );
  });
}
