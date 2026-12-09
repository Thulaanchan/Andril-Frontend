import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:andril_mobile/ui_review/main.dart' as review;
import 'package:andril_mobile/features/hobbies/onboarding/presentation/screens/hobbies_welcome_screen.dart';
import 'package:andril_mobile/features/learning/profile/screens/learning_welcome_screen.dart';
import 'package:andril_mobile/features/learning/xp/presentation/screens/learning_xp_screen.dart';
import 'package:andril_mobile/features/hobbies/xp/presentation/screens/hobbies_xp_overview_screen.dart';
import 'package:andril_mobile/features/hobbies/clubs/presentation/screens/hobbies_clubs_discovery_screen.dart';
import 'package:andril_mobile/features/hobbies/discovery/presentation/screens/hobbies_people_discovery_screen.dart';
import 'package:andril_mobile/features/hobbies/connections/presentation/screens/hobbies_connections_screen.dart';
import 'package:andril_mobile/features/hobbies/flight_points/presentation/screens/hobbies_flight_points_history_screen.dart';
import 'package:andril_mobile/features/hobbies/xp/presentation/screens/hobbies_xp_history_screen.dart';
import 'package:andril_mobile/features/hobbies/activation/presentation/screens/hobbies_module_inactive_screen.dart';

Future<void> _loadReviewFonts(WidgetTester tester) async {
  await tester.runAsync(() async {
    final sdkFonts = '${Platform.environment['FLUTTER_ROOT']}'
        '/bin/cache/artifacts/material_fonts';
    for (final (family, filenames) in [
      (
        'Roboto',
        ['roboto-regular.ttf', 'roboto-medium.ttf', 'roboto-bold.ttf']
      ),
      ('Inter', ['roboto-regular.ttf', 'roboto-medium.ttf', 'roboto-bold.ttf']),
      ('MaterialIcons', ['materialicons-regular.otf']),
    ]) {
      final loader = FontLoader(family);
      for (final filename in filenames) {
        final bytes = await File('$sdkFonts/$filename').readAsBytes();
        loader.addFont(Future.value(ByteData.view(bytes.buffer)));
      }
      await loader.load();
    }
  });
}

void main() {
  testWidgets('captures the twelve locally reviewable module screens',
      (tester) async {
    await _loadReviewFonts(tester);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    review.main();
    await tester.pump(const Duration(milliseconds: 500));

    const paths = [
      '../../docs/ui_ux_audit/phase_01_ui_execution/screenshots/Learning/learning_home.png',
      '../../docs/ui_ux_audit/phase_01_ui_execution/screenshots/Learning/learning_xp_unavailable.png',
      '../../docs/ui_ux_audit/phase_01_ui_execution/screenshots/Hobbies/hobbies_welcome.png',
      '../../docs/ui_ux_audit/phase_01_ui_execution/screenshots/Hobbies/hobbies_home_unavailable.png',
      '../../docs/ui_ux_audit/phase_01_ui_execution/screenshots/Hobbies/hobbies_xp_unavailable.png',
      '../../docs/ui_ux_audit/phase_01_ui_execution/screenshots/Hobbies/hobbies_notifications_ready_preview.png',
      '../../docs/ui_ux_audit/phase_01_ui_execution/screenshots/Hobbies/hobbies_people_discovery_ready_preview.png',
      '../../docs/ui_ux_audit/phase_01_ui_execution/screenshots/Hobbies/hobbies_connections_ready_preview.png',
      '../../docs/ui_ux_audit/phase_01_ui_execution/screenshots/Hobbies/hobbies_flight_points_ready_preview.png',
      '../../docs/ui_ux_audit/phase_01_ui_execution/screenshots/Hobbies/hobbies_flight_points_history_ready_preview.png',
      '../../docs/ui_ux_audit/phase_01_ui_execution/screenshots/Hobbies/hobbies_xp_history_unavailable_preview.png',
      '../../docs/ui_ux_audit/phase_01_ui_execution/screenshots/Hobbies/hobbies_inactive_profile_preview.png',
    ];
    for (var index = 0; index < paths.length; index++) {
      expect(find.textContaining('PREVIEW ONLY'), findsWidgets);
      if (Platform.environment['ANDRIL_CAPTURE_REVIEW'] == '1') {
        await expectLater(
            find.byType(MaterialApp), matchesGoldenFile(paths[index]));
      }
      if (index == 1) {
        await tester.tap(find.byType(DropdownButton<LearningXpState>));
        await tester.pumpAndSettle();
        await tester.tap(find.text('XP state: ready').last);
        await tester.pumpAndSettle();
        expect(find.text('120 XP'), findsOneWidget);
        if (Platform.environment['ANDRIL_CAPTURE_REVIEW'] == '1') {
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile(
                '../../docs/ui_ux_audit/phase_01_ui_execution/screenshots/Learning/learning_xp_ready_preview.png'),
          );
        }
      }
      if (index == 4) {
        await tester.tap(find.byType(DropdownButton<HobbiesXpScreenState>));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Hobbies XP state: ready').last);
        await tester.pumpAndSettle();
        expect(find.text('120 XP'), findsOneWidget);
        if (Platform.environment['ANDRIL_CAPTURE_REVIEW'] == '1') {
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile(
                '../../docs/ui_ux_audit/phase_01_ui_execution/screenshots/Hobbies/hobbies_xp_ready_preview.png'),
          );
        }
      }
      if (index == 5) {
        expect(find.text('Club invitation'), findsOneWidget);
        expect(find.text('Flight Points update'), findsOneWidget);
      }
      if (index == 6 || index == 7) {
        expect(find.text('Arjun Perera'), findsOneWidget);
      }
      if (index == 8 || index == 9) {
        expect(find.text('First eligible contribution'), findsOneWidget);
      }
      if (index == 10) {
        expect(find.text('Progress rules pending'), findsOneWidget);
      }
      if (index == 11) {
        expect(find.text('Reactivation Unavailable'), findsOneWidget);
      }
      if (index < paths.length - 1) {
        await tester.tap(find.text('Next'));
        await tester.pump(const Duration(milliseconds: 500));
        if (index == 1) {
          await tester.runAsync(() async {
            final context = tester.element(find.byType(HobbiesWelcomeScreen));
            await precacheImage(
                const AssetImage(HobbiesWelcomeScreen.heroAsset), context);
            await precacheImage(
                const AssetImage(HobbiesWelcomeScreen.logoAsset), context);
          });
          await tester.pump();
        }
      }
    }
  });

  testWidgets('guarded route explorer opens the real Learning route',
      (tester) async {
    review.main();
    await tester.pump();
    for (var i = 0; i < 12; i++) {
      await tester.tap(find.text('Next'));
      await tester.pump(const Duration(milliseconds: 400));
    }
    await tester.pumpAndSettle();
    expect(find.byType(LearningWelcomeScreen), findsOneWidget,
        reason: tester
            .widgetList<Text>(find.byType(Text))
            .map((widget) => widget.data)
            .whereType<String>()
            .take(20)
            .join(' | '));
  });

  testWidgets('notification preview opens the guarded Hobbies club journey',
      (tester) async {
    review.main();
    await tester.pump();
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.text('Next'));
      await tester.pump(const Duration(milliseconds: 450));
    }
    expect(find.text('Club invitation'), findsOneWidget);
    await tester.tap(find.text('Club invitation'));
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.byType(HobbiesClubsDiscoveryScreen), findsOneWidget,
        reason: tester
            .widgetList<Text>(find.byType(Text))
            .map((widget) => widget.data)
            .whereType<String>()
            .take(30)
            .join(' | '));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Hobbies discovery preview enters Connections and returns',
      (tester) async {
    review.main();
    await tester.pump();
    for (var i = 0; i < 6; i++) {
      await tester.tap(find.text('Next'));
      await tester.pump(const Duration(milliseconds: 450));
    }
    expect(find.byType(HobbiesPeopleDiscoveryScreen), findsOneWidget);
    await tester.tap(find.text('Connections'));
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.byType(HobbiesConnectionsScreen), findsOneWidget);
    await tester.tap(find.byKey(const Key('hobbies_connections_back_button')));
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.byType(HobbiesPeopleDiscoveryScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Flight Points overview opens its populated history',
      (tester) async {
    review.main();
    await tester.pump();
    for (var i = 0; i < 8; i++) {
      await tester.tap(find.text('Next'));
      await tester.pump(const Duration(milliseconds: 450));
    }
    expect(find.text('15 FP'), findsOneWidget);
    await tester.tap(find.text('View all'));
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.byType(HobbiesFlightPointsHistoryScreen), findsOneWidget);
    expect(find.text('First Explorer bonus'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('XP history unavailable state returns to XP overview',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    review.main();
    await tester.pump();
    for (var i = 0; i < 10; i++) {
      await tester.tap(find.text('Next'));
      await tester.pump(const Duration(milliseconds: 450));
    }
    expect(find.byType(HobbiesXpHistoryScreen), findsOneWidget);
    await tester.tap(find.text('Back to XP'));
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.byType(HobbiesXpOverviewScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Inactive Hobbies profile returns to Welcome', (tester) async {
    review.main();
    await tester.pump();
    for (var i = 0; i < 11; i++) {
      await tester.tap(find.text('Next'));
      await tester.pump(const Duration(milliseconds: 450));
    }
    expect(find.byType(HobbiesModuleInactiveScreen), findsOneWidget);
    await tester.tap(find.text('Back to Hobbies Welcome'));
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.byType(HobbiesWelcomeScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('every listed route preview builds without a framework error',
      (tester) async {
    if (Platform.environment['ANDRIL_CAPTURE_ALL_ROUTES'] == '1') {
      await _loadReviewFonts(tester);
    }
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    review.main();
    await tester.pump();
    var inspected = 0;
    for (var i = 0; i < 80; i++) {
      final next = tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Next'));
      if (next.onPressed == null) break;
      await tester.tap(find.text('Next'));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump(const Duration(milliseconds: 350));
      expect(tester.takeException(), isNull, reason: 'Review item $i');
      if (i >= 11 && Platform.environment['ANDRIL_CAPTURE_ALL_ROUTES'] == '1') {
        await tester.pump(const Duration(milliseconds: 400));
        final ordinal = (i - 11).toString().padLeft(2, '0');
        await expectLater(
          find.byType(MaterialApp).first,
          matchesGoldenFile(
              '../../docs/ui_ux_audit/phase_01_ui_execution/screenshots/Route_Explorer/route_$ordinal.png'),
        );
      }
      inspected++;
    }
    expect(inspected, greaterThan(40));
  });
}
