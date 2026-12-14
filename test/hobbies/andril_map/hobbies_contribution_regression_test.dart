import 'dart:async';

import 'package:andril_mobile/features/hobbies/andril_map/domain/entities/hobbies_map_attraction.dart';
import 'package:andril_mobile/features/hobbies/andril_map/domain/policies/hobbies_map_contribution_policy.dart';
import 'package:andril_mobile/features/hobbies/andril_map/presentation/screens/hobbies_map_camera_capture_screen.dart';
import 'package:andril_mobile/features/hobbies/andril_map/presentation/screens/hobbies_map_contribution_form_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _place = HobbiesMapAttraction(
  id: 'test-attraction',
  name: 'Test attraction',
  category: 'Nature',
  description: 'Synthetic test attraction',
  latitude: 0,
  longitude: 0,
  distanceMeters: 25,
);

void main() {
  group('Map submission evidence', () {
    String? validate({
      double? distance = 100,
      double? accuracy = 30,
      int seconds = 120,
      String caption = 'A short description',
    }) => HobbiesMapContributionPolicy.validateSubmission(
      elapsedSeconds: seconds,
      accuracyMeters: accuracy,
      distanceMeters: distance,
      capturedViaLiveCamera: true,
      caption: caption,
    );

    test('accepts the inclusive approved boundaries', () {
      expect(validate(), isNull);
    });
    for (final value in <double?>[
      null,
      -1,
      double.nan,
      double.infinity,
      100.01,
    ]) {
      test('rejects invalid proximity $value', () {
        expect(validate(distance: value), isNotNull);
      });
    }
    for (final value in <double?>[
      null,
      -1,
      double.nan,
      double.infinity,
      30.01,
    ]) {
      test('rejects invalid GPS accuracy $value', () {
        expect(validate(accuracy: value), isNotNull);
      });
    }
    test('requires a nonblank short description', () {
      expect(validate(caption: ' \n '), contains('short description'));
    });
    test('rejects negative elapsed time and expired captures', () {
      expect(validate(seconds: -1), isNotNull);
      expect(validate(seconds: 121), isNotNull);
    });
  });

  testWidgets('missing capture provider never forwards fabricated evidence', (
    tester,
  ) async {
    var captured = false;
    await tester.pumpWidget(
      MaterialApp(
        home: HobbiesMapCameraCaptureScreen(
          attraction: _place,
          gpsAccuracyMeters: 10,
          isCameraPermissionGranted: true,
          onPhotoCaptured:
              ({required capturedTokenOrPath, required elapsedSeconds}) {
                captured = true;
              },
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('hobbies_map_camera_shutter_btn')));
    await tester.pump();
    expect(captured, isFalse);
    expect(find.textContaining('currently unavailable'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('capture errors can be retried and only one photo is forwarded', (
    tester,
  ) async {
    var attempts = 0;
    final refs = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: HobbiesMapCameraCaptureScreen(
          attraction: _place,
          gpsAccuracyMeters: 10,
          isCameraPermissionGranted: true,
          liveCaptureProvider: () {
            attempts++;
            if (attempts == 1) throw StateError('private provider detail');
            return 'synthetic-fresh-camera-reference';
          },
          onPhotoCaptured:
              ({required capturedTokenOrPath, required elapsedSeconds}) {
                refs.add(capturedTokenOrPath);
              },
        ),
      ),
    );
    final shutter = find.byKey(const Key('hobbies_map_camera_shutter_btn'));
    await tester.tap(shutter);
    await tester.pump();
    expect(find.textContaining('private provider detail'), findsNothing);
    expect(find.byKey(const Key('hobbies_map_camera_error')), findsOneWidget);
    await tester.tap(shutter);
    await tester.pump();
    await tester.tap(shutter);
    await tester.pump();
    expect(attempts, 2);
    expect(refs, ['synthetic-fresh-camera-reference']);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('empty capture evidence is never forwarded', (tester) async {
    var captured = false;
    await tester.pumpWidget(
      MaterialApp(
        home: HobbiesMapCameraCaptureScreen(
          attraction: _place,
          gpsAccuracyMeters: 10,
          isCameraPermissionGranted: true,
          liveCaptureProvider: () => '  ',
          onPhotoCaptured:
              ({required capturedTokenOrPath, required elapsedSeconds}) {
                captured = true;
              },
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('hobbies_map_camera_shutter_btn')));
    await tester.pump();
    expect(captured, isFalse);
    expect(find.byKey(const Key('hobbies_map_camera_error')), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('late asynchronous capture cannot bypass session expiry', (
    tester,
  ) async {
    final result = Completer<String>();
    var captured = false;
    await tester.pumpWidget(
      MaterialApp(
        home: HobbiesMapCameraCaptureScreen(
          attraction: _place,
          gpsAccuracyMeters: 10,
          isCameraPermissionGranted: true,
          liveCaptureProvider: () => result.future,
          onPhotoCaptured:
              ({required capturedTokenOrPath, required elapsedSeconds}) {
                captured = true;
              },
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('hobbies_map_camera_shutter_btn')));
    await tester.pump(const Duration(seconds: 120));
    result.complete('synthetic-late-photo');
    await tester.pump();
    expect(captured, isFalse);
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'review rejects blank description and retries failed submission',
    (tester) async {
      var attempts = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: HobbiesMapContributionFormScreen(
            attraction: _place,
            capturedPhotoRef: 'synthetic-live-reference',
            elapsedSeconds: 20,
            gpsAccuracyMeters: 10,
            onSubmit: (_) {
              attempts++;
              throw StateError('private transport detail');
            },
          ),
        ),
      );
      final submit = find.byKey(const Key('hobbies_map_form_submit_btn'));
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pump();
      expect(attempts, 0);
      expect(find.textContaining('Add a short description'), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('hobbies_map_form_caption_field')),
        'A quiet view',
      );
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pump();
      expect(attempts, 1);
      expect(find.textContaining('Unable to submit'), findsOneWidget);
      expect(find.textContaining('private transport detail'), findsNothing);
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pump();
      expect(attempts, 2);
    },
  );
  testWidgets('pending submission sends once and waits for server acceptance', (
    tester,
  ) async {
    final result = Completer<bool>();
    var attempts = 0;
    var retakes = 0;
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(navigatorKey: navigator, home: const Scaffold()),
    );
    unawaited(
      navigator.currentState!.push<void>(
        MaterialPageRoute<void>(
          builder: (_) => HobbiesMapContributionFormScreen(
            attraction: _place,
            capturedPhotoRef: 'synthetic-live-reference',
            elapsedSeconds: 20,
            gpsAccuracyMeters: 10,
            onRetake: () => retakes++,
            onSubmit: (_) {
              attempts++;
              return result.future;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final caption = find.byKey(const Key('hobbies_map_form_caption_field'));
    await tester.enterText(caption, 'A quiet view');
    final submit = find.byKey(const Key('hobbies_map_form_submit_btn'));
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pump();
    await tester.tap(submit);
    await tester.pump();
    expect(attempts, 1);
    final retake = find.byKey(const Key('hobbies_map_form_retake_btn'));
    await tester.ensureVisible(retake);
    await tester.tap(retake);
    await tester.pump();
    expect(retakes, 0);
    expect(tester.widget<TextField>(caption).readOnly, isTrue);
    expect(find.byType(BackButton), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(caption, findsOneWidget);
    expect(find.textContaining('accepted for admin review'), findsNothing);
    result.complete(true);
    await tester.pump();
    expect(find.textContaining('accepted for admin review'), findsOneWidget);
    expect(tester.widget<ElevatedButton>(retake).onPressed, isNotNull);
    expect(tester.widget<TextField>(caption).readOnly, isFalse);
    expect(find.byType(BackButton), findsOneWidget);
    expect(attempts, 1);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(caption, findsNothing);
  });
}
