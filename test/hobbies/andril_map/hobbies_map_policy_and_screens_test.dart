import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:andril_mobile/features/hobbies/andril_map/data/mapbox/hobbies_mapbox_config.dart';
import 'package:andril_mobile/features/hobbies/andril_map/domain/entities/hobbies_map_attraction.dart';
import 'package:andril_mobile/features/hobbies/andril_map/domain/entities/hobbies_map_contribution.dart';
import 'package:andril_mobile/features/hobbies/andril_map/domain/policies/hobbies_map_contribution_policy.dart';
import 'package:andril_mobile/features/hobbies/andril_map/presentation/screens/hobbies_map_browse_screen.dart';
import 'package:andril_mobile/features/hobbies/andril_map/presentation/screens/hobbies_map_camera_capture_screen.dart';
import 'package:andril_mobile/features/hobbies/andril_map/presentation/screens/hobbies_map_contribution_form_screen.dart';
import 'package:andril_mobile/features/hobbies/andril_map/presentation/screens/hobbies_map_place_details_screen.dart';
import 'package:andril_mobile/features/hobbies/andril_map/presentation/screens/hobbies_map_under_review_screen.dart';
import 'package:andril_mobile/features/hobbies/andril_map/presentation/screens/hobbies_my_map_submissions_screen.dart';

void main() {
  const HobbiesMapAttraction testPlace = HobbiesMapAttraction(
    id: 'place_1',
    name: 'Emerald Lookout',
    category: 'Scenic',
    description: 'Panoramic forest lookout point.',
    latitude: 6.9271,
    longitude: 79.8612,
    distanceMeters: 42.0,
    isFirstExplorerRewardAvailable: true,
    approvedPhotoUrls: <String>['https://cdn.example.test/lookout.jpg'],
  );

  group('HobbiesMapContributionPolicy (HOB-03 / LOC-03)', () {
    test('enforces 120s window, 100m proximity, and 30m GPS accuracy', () {
      expect(HobbiesMapContributionPolicy.maxCaptureWindowSeconds, 120);
      expect(HobbiesMapContributionPolicy.maxProximityMeters, 100.0);
      expect(HobbiesMapContributionPolicy.maxGpsAccuracyMeters, 30.0);
      expect(HobbiesMapContributionPolicy.requiresLiveInAppCameraOnly, isTrue);

      final valid = HobbiesMapContributionPolicy.evaluateEligibility(
        distanceMeters: 42.0,
        accuracyMeters: 12.0,
        isCameraPermissionGranted: true,
      );
      expect(valid.isEligible, isTrue);

      final tooFar = HobbiesMapContributionPolicy.evaluateEligibility(
        distanceMeters: 105.0,
        accuracyMeters: 12.0,
        isCameraPermissionGranted: true,
      );
      expect(tooFar.isEligible, isFalse);
      expect(tooFar.isProximityValid, isFalse);

      final weakGps = HobbiesMapContributionPolicy.evaluateEligibility(
        distanceMeters: 42.0,
        accuracyMeters: 35.0,
        isCameraPermissionGranted: true,
      );
      expect(weakGps.isEligible, isFalse);
      expect(weakGps.isGpsAccuracyValid, isFalse);
    });

    test('rejects gallery substitutes and >120s expired captures', () {
      expect(
        HobbiesMapContributionPolicy.validateSubmission(
          elapsedSeconds: 45,
          accuracyMeters: 10.0,
          distanceMeters: 50.0,
          capturedViaLiveCamera: false,
          caption: 'Sunset view',
        ),
        contains('Gallery uploads are not allowed'),
      );

      expect(
        HobbiesMapContributionPolicy.validateSubmission(
          elapsedSeconds: 121,
          accuracyMeters: 10.0,
          distanceMeters: 50.0,
          capturedViaLiveCamera: true,
          caption: 'Sunset view',
        ),
        contains('120 seconds'),
      );
    });
  });

  group('HobbiesMapboxConfig security', () {
    test('rejects secret sk.* tokens and redacts tokens in error text', () {
      const blocked = HobbiesMapboxConfig(
        accessToken:
            'sk.'
            'forbidden_server_secret',
      );
      expect(blocked.isSecretTokenRejected, isTrue);
      expect(blocked.hasValidPublicToken, isFalse);
      expect(
        blocked.resolvedProviderMode,
        HobbiesMapProviderMode.fallbackVector,
      );
      expect(blocked.initialRuntimeStatus, HobbiesMapboxRuntimeStatus.blocked);

      const publicCfg = HobbiesMapboxConfig(
        accessToken:
            'pk.'
            'valid_public_token_example',
      );
      expect(publicCfg.hasValidPublicToken, isTrue);
      expect(publicCfg.resolvedProviderMode, HobbiesMapProviderMode.mapboxLive);

      final sanitized = HobbiesMapboxConfig.sanitizeMapErrorMessage(
        '401 Unauthorized for token pk.'
        'abc123.xyz',
      );
      expect(sanitized, isNot(contains('abc123')));
    });
  });

  group('Andril Map screens', () {
    testWidgets('Browse screen fails closed when unavailable', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: HobbiesMapBrowseScreen(
            state: HobbiesMapBrowseState.unavailable,
          ),
        ),
      );
      expect(find.byType(HobbiesMapBrowseScreen), findsOneWidget);
      expect(find.textContaining('Emerald Lookout'), findsNothing);
    });

    testWidgets(
      'Place details blocks contribution when outside 100m proximity',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: HobbiesMapPlaceDetailsScreen(
              attraction: HobbiesMapAttraction(
                id: testPlace.id,
                name: testPlace.name,
                category: testPlace.category,
                description: testPlace.description,
                latitude: testPlace.latitude,
                longitude: testPlace.longitude,
                distanceMeters: 185.0,
              ),
              gpsAccuracyMeters: 10.0,
              isCameraPermissionGranted: true,
              onStartLiveCapture: () {},
            ),
          ),
        );

        await tester.tap(find.byKey(const Key('hobbies_map_contribute_btn')));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsOneWidget);
      },
    );

    testWidgets(
      'Camera capture shows 2-minute countdown and UnderReview grants 0 FP',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: HobbiesMapCameraCaptureScreen(
              attraction: testPlace,
              distanceMeters: 30.0,
              gpsAccuracyMeters: 10.0,
              liveCaptureProvider: () => 'live_cam_ref_001',
              onPhotoCaptured:
                  ({required capturedTokenOrPath, required elapsedSeconds}) {},
            ),
          ),
        );
        expect(find.textContaining('02:00'), findsOneWidget);

        await tester.pumpWidget(
          const MaterialApp(
            home: HobbiesMapContributionFormScreen(
              attraction: testPlace,
              capturedPhotoRef: 'live_cam_ref_001',
              elapsedSeconds: 30,
              distanceMeters: 30.0,
              gpsAccuracyMeters: 10.0,
            ),
          ),
        );
        expect(find.byType(HobbiesMapContributionFormScreen), findsOneWidget);
        expect(
          find.textContaining('server determines any reward'),
          findsOneWidget,
        );
        expect(find.textContaining('FP on Approval'), findsNothing);

        await tester.pumpWidget(
          MaterialApp(
            home: HobbiesMapUnderReviewScreen(
              attraction: testPlace,
              contribution: HobbiesMapContribution(
                id: 'sub_1',
                attractionId: testPlace.id,
                attractionName: testPlace.name,
                caption: 'Morning mist',
                submittedAt: DateTime(2026, 12, 1),
                status: HobbiesMapContributionStatus.pending,
                awardedFlightPoints: 0,
                capturedGpsLat: testPlace.latitude,
                capturedGpsLng: testPlace.longitude,
                gpsAccuracyMeters: 10.0,
              ),
            ),
          ),
        );
        expect(find.textContaining('Pending'), findsWidgets);
        expect(find.textContaining('0 FP'), findsOneWidget);
        expect(find.textContaining('Expected reward'), findsNothing);

        await tester.pumpWidget(
          const MaterialApp(
            home: HobbiesMyMapSubmissionsScreen(
              state: HobbiesMapSubmissionsState.empty,
              submissions: <HobbiesMapContribution>[],
            ),
          ),
        );
        expect(find.byType(HobbiesMyMapSubmissionsScreen), findsOneWidget);
      },
    );

    testWidgets(
      'camera never forwards an unavailable capture as a live photo',
      (tester) async {
        var captured = false;
        await tester.pumpWidget(
          MaterialApp(
            home: HobbiesMapCameraCaptureScreen(
              attraction: testPlace,
              distanceMeters: 30,
              gpsAccuracyMeters: 10,
              isCameraPermissionGranted: true,
              onPhotoCaptured:
                  ({required capturedTokenOrPath, required elapsedSeconds}) {
                    captured = true;
                  },
            ),
          ),
        );
        await tester.tap(
          find.byKey(const Key('hobbies_map_camera_shutter_btn')),
        );
        await tester.pump();
        expect(captured, isFalse);
        expect(
          find.text('Live camera capture is currently unavailable.'),
          findsOneWidget,
        );
        expect(find.text('--:--'), findsOneWidget);
      },
    );

    testWidgets('completed capture cannot be reused without a new session', (
      tester,
    ) async {
      var captures = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: HobbiesMapCameraCaptureScreen(
            attraction: testPlace,
            distanceMeters: 30,
            gpsAccuracyMeters: 10,
            isCameraPermissionGranted: true,
            liveCaptureProvider: () => 'live_cam_ref_002',
            onPhotoCaptured:
                ({required capturedTokenOrPath, required elapsedSeconds}) {
                  captures++;
                },
          ),
        ),
      );
      final shutter = find.byKey(const Key('hobbies_map_camera_shutter_btn'));
      await tester.tap(shutter);
      await tester.pump();
      expect(captures, 1);
      await tester.tap(shutter);
      await tester.pump();
      expect(captures, 1);
      expect(
        find.text('Live camera capture is currently unavailable.'),
        findsOneWidget,
      );
    });

    testWidgets('map submission needs server acceptance and allows retry', (
      tester,
    ) async {
      var attempts = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: HobbiesMapContributionFormScreen(
            attraction: testPlace,
            capturedPhotoRef: 'trusted_live_capture',
            elapsedSeconds: 20,
            distanceMeters: 30,
            gpsAccuracyMeters: 10,
            onSubmit: (_) async => ++attempts == 2,
          ),
        ),
      );
      await tester.enterText(
        find.byKey(const Key('hobbies_map_form_caption_field')),
        'A fresh view of the attraction',
      );
      final submit = find.byKey(const Key('hobbies_map_form_submit_btn'));
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pump();
      expect(
        find.text('Contribution could not be submitted. Please try again.'),
        findsOneWidget,
      );
      expect(attempts, 1);
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pump();
      expect(find.textContaining('accepted for admin review'), findsOneWidget);
      expect(attempts, 2);
      expect(tester.widget<ElevatedButton>(submit).onPressed, isNull);
    });
  });
}
