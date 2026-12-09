// Local Android acceptance fixtures. No authentication or server success is simulated in production.
import 'dart:convert';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:geolocator/geolocator.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:andril_mobile/app/themes/hobbies/hobbies_theme.dart';
import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/features/hobbies/gallery/data/datasources/http_hobbies_gallery_data_source.dart';
import 'package:andril_mobile/features/hobbies/gallery/presentation/widgets/hobbies_gallery_owner_route_entry.dart';
import 'package:andril_mobile/features/hobbies/andril_map/domain/entities/hobbies_map_attraction.dart';
import 'package:andril_mobile/features/hobbies/andril_map/presentation/screens/hobbies_map_camera_capture_screen.dart';
import 'package:andril_mobile/features/hobbies/flight_points/domain/entities/hobbies_flight_point_transaction.dart';
import 'package:andril_mobile/features/hobbies/flight_points/presentation/screens/hobbies_flight_points_overview_screen.dart';

import '../../test/shared_core/authentication/foundation_fakes.dart';

class _Session extends FakeSessionSource implements BackendSessionSource {
  _Session()
    : super(
        restored: const SessionEvent(
          SessionEventKind.initial,
          subject: 'isolated-review',
        ),
      );
  @override
  BackendCredential get backendCredential => BackendCredential(
    'isolated-review',
    'synthetic.test.token',
    emailConfirmed: true,
    expiresAtUtc: DateTime.now().toUtc().add(const Duration(hours: 1)),
  );
  @override
  Future<void> refreshBackendCredential(BackendCredential rejected) async {}
}

class _Adapter implements HttpClientAdapter {
  @override
  void close({bool force = false}) {}
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) async {
    final Object body;
    var status = 200;
    if (options.method == 'POST') {
      status = 503;
      body = {'status': 503};
    } else if (options.uri.path.endsWith('/access')) {
      body = {
        'mediaId': '11111111-1111-4111-8111-111111111111',
        'signedUrl': 'https://storage.example.invalid/synthetic',
        'expiresAtUtc': '2000-01-01T00:00:00Z',
      };
    } else {
      body = [
        {
          'id': '11111111-1111-4111-8111-111111111111',
          'title': 'Isolated private photo fixture',
          'description': 'Synthetic metadata only',
          'category': 'Pottery',
          'mediaType': 'image/jpeg',
          'createdAtUtc': '2026-12-01T00:00:00Z',
          'isPrivate': true,
          'isCover': true,
        },
      ];
    }
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        'content-type': ['application/json'],
      },
    );
  }
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('unresolved Gallery and Flight Points Android states', (
    tester,
  ) async {
    final session = SessionController(_Session());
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
      adapter: _Adapter(),
    );
    final source = HttpHobbiesGalleryDataSource(
      sessionController: session,
      apiClient: api,
    );
    await tester.pumpWidget(
      MaterialApp(
        key: UniqueKey(),
        theme: HobbiesTheme.lightTheme,
        home: HobbiesGalleryOwnerRouteEntry(sourceBuilder: () => source),
      ),
    );
    await tester.pumpAndSettle();
    await binding.convertFlutterSurfaceToImage();
    await tester.pump();
    await binding.takeScreenshot('post359_gallery_owner_synthetic');
    await tester.tap(find.text('Isolated private photo fixture'));
    await tester.pumpAndSettle();
    await binding.takeScreenshot('post359_gallery_expired_grant_synthetic');
    await tester.pumpWidget(
      MaterialApp(
        key: UniqueKey(),
        theme: HobbiesTheme.lightTheme,
        home: Scaffold(
          body: Center(
            child: HobbiesGalleryUploadDialog(
              source: source,
              pickPhoto: () async => (await rootBundle.load(
                'assets/images/hobbies/home/gallery_painting.jpg',
              )).buffer.asUint8List(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await binding.takeScreenshot('post359_gallery_upload_select_synthetic');
    await tester.tap(find.text('Choose photo'));
    await tester.pumpAndSettle();
    await binding.takeScreenshot('post359_gallery_upload_ready_synthetic');
    await tester.tap(find.text('Upload'));
    await tester.pumpAndSettle();
    await binding.takeScreenshot('post359_gallery_upload_retry_synthetic');
    session.setModuleAdmission(
      owner: session.backendSession!,
      module: 'hobbies',
      authorized: false,
    );
    await tester.pumpAndSettle();
    await binding.takeScreenshot('post359_gallery_upload_denied_synthetic');
    await tester.pumpWidget(
      MaterialApp(
        key: UniqueKey(),
        theme: HobbiesTheme.lightTheme,
        home: const HobbiesFlightPointsOverviewScreen(
          state: HobbiesFlightPointsState.ready,
          summary: HobbiesFlightPointsSummary(
            currentBalance: 15,
            lifetimeEarned: null,
            approvedPlacesCount: null,
          ),
          recentTransactions: [],
        ),
      ),
    );
    await tester.pumpAndSettle();
    await binding.takeScreenshot(
      'post359_flight_points_no_inferred_metrics_synthetic',
    );
    expect(find.textContaining('Lifetime:'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    api.close();
    session.dispose();
  });

  testWidgets(
    'native Android camera and GPS at isolated emulator coordinates',
    (tester) async {
      final nativeFix = await tester.runAsync(
        () => Geolocator.getCurrentPosition(
          locationSettings: AndroidSettings(
            forceLocationManager: true,
            accuracy: LocationAccuracy.best,
            timeLimit: const Duration(seconds: 12),
          ),
        ).timeout(const Duration(seconds: 15)),
      );
      expect(nativeFix, isNotNull);
      expect(nativeFix!.accuracy, inInclusiveRange(0, 30));
      expect(
        Geolocator.distanceBetween(
          nativeFix.latitude,
          nativeFix.longitude,
          6.9271,
          79.8612,
        ),
        lessThanOrEqualTo(100),
      );
      debugPrint('M3_GPS_NATIVE_FIX_VERIFIED');
      String? captured;
      double? distance;
      double? accuracy;
      int? elapsed;
      await tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          theme: HobbiesTheme.lightTheme,
          home: HobbiesMapCameraCaptureScreen(
            attraction: const HobbiesMapAttraction(
              id: '11111111-1111-4111-8111-111111111111',
              name: 'Isolated emulator coordinate fixture',
              category: 'Test fixture',
              description: '',
              latitude: 6.9271,
              longitude: 79.8612,
            ),
            useDeviceCamera: true,
            onVerifiedPhotoCaptured:
                ({
                  required capturedPath,
                  required elapsedSeconds,
                  required distanceMeters,
                  required gpsAccuracyMeters,
                }) {
                  captured = capturedPath;
                  distance = distanceMeters;
                  accuracy = gpsAccuracyMeters;
                  elapsed = elapsedSeconds;
                },
          ),
        ),
      );
      for (
        var i = 0;
        i < 40 && find.byType(CameraPreview).evaluate().isEmpty;
        i++
      ) {
        await _nativeDelay(tester, const Duration(milliseconds: 500));
        await tester.pump();
      }
      expect(find.byType(CameraPreview), findsOneWidget);
      await binding.convertFlutterSurfaceToImage();
      await tester.pump();
      await binding.takeScreenshot('post359_native_camera_emulator_fixture');
      await tester.tap(find.byKey(const Key('hobbies_map_camera_shutter_btn')));
      for (var i = 0; i < 40 && captured == null; i++) {
        await _nativeDelay(tester, const Duration(milliseconds: 500));
        await tester.pump();
      }
      if (captured == null)
        await binding.takeScreenshot('post359_native_capture_failure');
      expect(captured, isNotNull);
      expect(distance, lessThanOrEqualTo(100));
      expect(accuracy, inInclusiveRange(0, 30));
      expect(elapsed, lessThan(120));
      final photo = File(captured!);
      expect(await photo.exists(), isTrue);
      final bytes = await photo.readAsBytes();
      expect(bytes.take(2), orderedEquals([255, 216]));
      await tester.pumpWidget(const SizedBox());
      await photo.delete();
    },
  );
}

Future<void> _nativeDelay(WidgetTester tester, Duration duration) async {
  await tester.runAsync(() => Future<void>.delayed(duration));
}
