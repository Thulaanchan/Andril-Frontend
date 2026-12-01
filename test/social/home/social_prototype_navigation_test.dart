import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:andril_mobile/features/social/home/widgets/social_prototype_navigation.dart';

void main() {
  setUpAll(() async {
    final fonts = Platform.environment['SETTINGS_TEST_FONT_DIR'];
    if (fonts == null || fonts.isEmpty) return;
    final roboto = FontLoader('Roboto');
    for (final name in [
      'roboto-regular.ttf',
      'roboto-medium.ttf',
      'roboto-bold.ttf',
    ]) {
      final file = File('$fonts/$name');
      if (file.existsSync()) {
        roboto.addFont(file.readAsBytes().then(ByteData.sublistView));
      }
    }
    await roboto.load();
    final iconsFile = File('$fonts/materialicons-regular.otf');
    if (iconsFile.existsSync()) {
      final icons = FontLoader('MaterialIcons')
        ..addFont(iconsFile.readAsBytes().then(ByteData.sublistView));
      await icons.load();
    }
  });
  testWidgets(
      'all five destinations have accessible taps and retain selected state',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var selected = 0;
    final taps = <int>[];
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: StatefulBuilder(
                builder: (context, setState) => SocialPrototypeNavigation(
                    currentIndex: selected,
                    onTap: (index) {
                      taps.add(index);
                      setState(() => selected = index);
                    })))));
    final semantics = tester.ensureSemantics();
    for (final (index, label)
        in ['Home', 'Zones', 'Explore', 'Chat', 'Profile'].indexed) {
      final finder = find.bySemanticsLabel(RegExp('^$label tab'));
      expect(finder, findsOneWidget);
      expect(tester.getSize(finder).height, greaterThanOrEqualTo(48));
      expect(tester.getSize(finder).width, greaterThanOrEqualTo(48));
      await tester.tap(finder);
      await tester.pumpAndSettle();
      expect(selected, index);
      expect(find.bySemanticsLabel('$label tab, selected'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
    expect(taps, [0, 1, 2, 3, 4]);
    semantics.dispose();
  });

  testWidgets(
      'keyboard hides dock; reduced motion disables tab movement animations',
      (tester) async {
    var selected = 0;
    var keyboard = false;
    late StateSetter update;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: StatefulBuilder(builder: (context, setState) {
      update = setState;
      return MediaQuery(
          data: MediaQuery.of(context).copyWith(
              disableAnimations: true,
              viewInsets: EdgeInsets.only(bottom: keyboard ? 300 : 0)),
          child: SocialPrototypeNavigation(
              currentIndex: selected,
              onTap: (index) => setState(() => selected = index)));
    }))));
    await tester.tap(find.text('Zones'));
    await tester.pump();
    await tester.pump();
    expect(selected, 1);
    expect(
        tester
            .widgetList<AnimatedScale>(find.byType(AnimatedScale))
            .every((widget) => widget.duration == Duration.zero),
        isTrue);
    expect(
        tester
            .widgetList<AnimatedDefaultTextStyle>(find.descendant(
                of: find.byType(SocialPrototypeNavigation),
                matching: find.byType(AnimatedDefaultTextStyle)))
            .every((widget) => widget.duration == Duration.zero),
        isTrue);
    update(() => keyboard = true);
    await tester.pump();
    expect(find.text('Zones'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  group('Responsive & Theme Matrix (AND-M5-FE-SOC-RESP-01)', () {
    const viewports = [
      (name: 'reference', size: Size(412, 892)),
      (name: 'compact', size: Size(320, 640)),
    ];
    const scales = [1.0, 1.5];
    const brightnesses = [Brightness.light, Brightness.dark];

    for (final vp in viewports) {
      for (final scale in scales) {
        for (final brightness in brightnesses) {
          testWidgets(
              'renders without overflow at ${vp.name} (${vp.size.width.toInt()}x${vp.size.height.toInt()}) scale=$scale theme=${brightness.name}',
              (tester) async {
            tester.view.physicalSize = vp.size;
            tester.view.devicePixelRatio = 1.0;
            tester.platformDispatcher.textScaleFactorTestValue = scale;
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);
            addTearDown(
                tester.platformDispatcher.clearTextScaleFactorTestValue);

            final boundaryKey = GlobalKey();
            var selected = 2; // Explore (widest label + active w800)
            await tester.pumpWidget(
              RepaintBoundary(
                key: boundaryKey,
                child: MaterialApp(
                  debugShowCheckedModeBanner: false,
                  theme: ThemeData(
                    brightness: brightness,
                    fontFamily: 'Roboto',
                    useMaterial3: true,
                  ),
                  builder: (context, child) => MediaQuery(
                    data: MediaQuery.of(context)
                        .copyWith(textScaler: TextScaler.linear(scale)),
                    child: child!,
                  ),
                  home: Scaffold(
                    body: const SizedBox.expand(),
                    bottomNavigationBar: StatefulBuilder(
                      builder: (context, setState) => SocialPrototypeNavigation(
                        currentIndex: selected,
                        onTap: (idx) => setState(() => selected = idx),
                      ),
                    ),
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();

            expect(
              MediaQuery.textScalerOf(
                      tester.element(find.byType(SocialPrototypeNavigation)))
                  .scale(10.5),
              closeTo(10.5 * scale, 0.01),
            );

            expect(tester.takeException(), isNull);
            for (final label in [
              'Home',
              'Zones',
              'Explore',
              'Chat',
              'Profile',
            ]) {
              final finder = find.bySemanticsLabel(RegExp('^$label tab'));
              expect(finder, findsOneWidget);
              expect(tester.getSize(finder).height, greaterThanOrEqualTo(48));
              expect(tester.getSize(finder).width, greaterThanOrEqualTo(48));
              await tester.tap(finder);
              await tester.pumpAndSettle();
              expect(tester.takeException(), isNull);
            }

            final output = Platform.environment['VISUAL_REVIEW_DIR'];
            if (output != null && output.isNotEmpty) {
              await tester.runAsync(() async {
                final boundary = boundaryKey.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary;
                final image = await boundary.toImage(pixelRatio: 2);
                final bytes =
                    await image.toByteData(format: ui.ImageByteFormat.png);
                final directory =
                    await Directory(output).create(recursive: true);
                await File(
                        '${directory.path}/social-nav-${vp.name}-${scale}x-${brightness.name}.png')
                    .writeAsBytes(bytes!.buffer.asUint8List());
                image.dispose();
              });
            }
          });
        }
      }
    }
  });
}
