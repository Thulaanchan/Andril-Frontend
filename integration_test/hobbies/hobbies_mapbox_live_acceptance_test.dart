import 'dart:convert';
import 'dart:io';
// Native Mapbox acceptance is separate from Flutter surface screenshot conversion.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' as mapbox;
import 'package:andril_mobile/app/themes/hobbies/hobbies_theme.dart';
import 'package:andril_mobile/features/hobbies/andril_map/domain/entities/hobbies_map_attraction.dart';
import 'package:andril_mobile/features/hobbies/andril_map/data/mapbox/hobbies_mapbox_config.dart';
import 'package:andril_mobile/features/hobbies/andril_map/presentation/widgets/hobbies_live_map_surface.dart';
import 'package:andril_mobile/features/hobbies/andril_map/presentation/screens/hobbies_map_place_details_screen.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.shouldPropagateDevicePointerEvents = true;
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  testWidgets('live Android Mapbox tiles, zoom, pan, native marker and details', (
    tester,
  ) async {
    final config = HobbiesMapboxConfig.fromEnvironment();
    expect(
      config.hasValidPublicToken,
      isTrue,
      reason:
          'Approved public test configuration required; token is never logged.',
    );
    mapbox.MapboxMap? controller;
    var tilesLoaded = false;
    HobbiesMapAttraction? selected;
    const place = HobbiesMapAttraction(
      id: '11111111-1111-4111-8111-111111111111',
      name: 'Isolated attraction marker fixture',
      category: 'Test fixture',
      description: 'Synthetic marker over actual live Mapbox tiles.',
      latitude: 6.9271,
      longitude: 79.8612,
    );
    await tester.pumpWidget(
      MaterialApp(
        key: UniqueKey(),
        theme: HobbiesTheme.lightTheme,
        home: StatefulBuilder(
          builder: (context, update) => Scaffold(
            appBar: AppBar(
              title: const Text('Live Mapbox / isolated marker fixture'),
            ),
            body: HobbiesLiveMapSurface(
              config: config,
              attractions: const [place],
              onMapReady: (map) => controller = map,
              onTilesLoaded: () => tilesLoaded = true,
              onSelectAttraction: (value) => update(() => selected = value),
            ),
            bottomNavigationBar: SafeArea(
              child: FilledButton(
                onPressed: selected == null
                    ? null
                    : () => Navigator.of(context).push<void>(
                        MaterialPageRoute(
                          builder: (_) => HobbiesMapPlaceDetailsScreen(
                            attraction: selected,
                          ),
                        ),
                      ),
                child: const Text('Open selected attraction details'),
              ),
            ),
          ),
        ),
      ),
    );
    for (var i = 0; i < 120 && !tilesLoaded; i++) {
      await _nativeDelay(tester, const Duration(milliseconds: 500));
      await tester.pump();
    }
    expect(controller, isNotNull);
    expect(tilesLoaded, isTrue, reason: 'Native MapLoaded event required.');
    debugPrint('M3_MAP_STYLE_CHECK_START');
    var styleLoaded = false;
    for (var i = 0; i < 40 && !styleLoaded; i++) {
      styleLoaded =
          await tester.runAsync(
            () => controller!.isStyleLoaded().timeout(
              const Duration(seconds: 10),
            ),
          ) ??
          false;
      if (!styleLoaded) {
        await _nativeDelay(tester, const Duration(milliseconds: 250));
        await tester.pump();
      }
    }
    expect(styleLoaded, isTrue);
    debugPrint('M3_MAP_STYLE_CHECK_DONE');
    await _mapSnapshot(
      binding,
      tester,
      controller!,
      'post359_mapbox_live_tiles_fixture_marker',
    );
    final rect = tester.getRect(find.byType(mapbox.MapWidget));
    debugPrint('M3_MAP_CAMERA_CHECK_START');
    final before = (await tester.runAsync(
      () => controller!.getCameraState().timeout(const Duration(seconds: 10)),
    ))!;
    debugPrint('M3_MAP_CAMERA_CHECK_DONE');
    final zoomPoint = rect.center + const Offset(70, 70);
    await _nativeInput(tester, 'zoom', zoomPoint);
    await _nativeDelay(tester, const Duration(seconds: 3));
    await tester.pump();
    final zoomed = (await tester.runAsync(
      () => controller!.getCameraState().timeout(const Duration(seconds: 10)),
    ))!;
    expect(zoomed.zoom, greaterThan(before.zoom + 0.1));
    await _nativeInput(tester, 'pan', rect.center + const Offset(0, 90));
    await _nativeDelay(tester, const Duration(seconds: 3));
    await tester.pump();
    final panned = (await tester.runAsync(
      () => controller!.getCameraState().timeout(const Duration(seconds: 10)),
    ))!;
    expect(
      (panned.center.coordinates.lng - zoomed.center.coordinates.lng).abs(),
      greaterThan(0.000001),
    );
    await _mapSnapshot(
      binding,
      tester,
      controller!,
      'post359_mapbox_live_zoom_pan',
    );
    await tester.runAsync(
      () => controller!
          .setCamera(
            mapbox.CameraOptions(
              center: mapbox.Point(
                coordinates: mapbox.Position(place.longitude, place.latitude),
              ),
              zoom: 12,
            ),
          )
          .timeout(const Duration(seconds: 10)),
    );
    await _nativeDelay(tester, const Duration(seconds: 1));
    await tester.pump();
    await _nativeInput(tester, 'marker', rect.center);
    for (var i = 0; i < 20 && selected == null; i++) {
      await _nativeDelay(tester, const Duration(milliseconds: 250));
      await tester.pump();
    }
    expect(
      selected?.id,
      place.id,
      reason: 'Native annotation tap must resolve the attraction.',
    );
    await tester.tap(find.text('Open selected attraction details'));
    await tester.pumpAndSettle();
    expect(find.byType(HobbiesMapPlaceDetailsScreen), findsOneWidget);
    expect(find.text(place.name), findsWidgets);
    await binding.convertFlutterSurfaceToImage();
    await tester.pump();
    await binding.takeScreenshot(
      'post359_mapbox_marker_attraction_details_fixture',
    );
    await tester.pumpWidget(const SizedBox());
  });
}

Future<void> _nativeDelay(WidgetTester tester, Duration duration) async {
  await tester.runAsync(() => Future<void>.delayed(duration));
}

Future<void> _mapSnapshot(
  IntegrationTestWidgetsFlutterBinding binding,
  WidgetTester tester,
  mapbox.MapboxMap map,
  String name,
) async {
  final bytes = await tester.runAsync(
    () => map.snapshot().timeout(const Duration(seconds: 15)),
  );
  expect(bytes, isNotNull);
  expect(bytes, isNotEmpty);
  binding.reportData ??= <String, dynamic>{};
  final screenshots =
      binding.reportData!.putIfAbsent('screenshots', () => <dynamic>[]) as List;
  screenshots.add({'screenshotName': name, 'bytes': bytes!.toList()});
}

Future<void> _nativeInput(
  WidgetTester tester,
  String action,
  Offset point,
) async {
  final ratio = tester.view.devicePixelRatio;
  await tester.runAsync(
    () => File('${Directory.systemTemp.path}/m3_mapbox_native_input.json')
        .writeAsString(
          jsonEncode({
            'id': DateTime.now().microsecondsSinceEpoch.toString(),
            'action': action,
            'x': (point.dx * ratio).round(),
            'y': (point.dy * ratio).round(),
          }),
        ),
  );
}
