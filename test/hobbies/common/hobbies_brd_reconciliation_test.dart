import 'package:andril_mobile/app/router/hobbies_router.dart';
import 'package:andril_mobile/features/hobbies/andril_map/data/mapbox/hobbies_mapbox_config.dart';
import 'package:andril_mobile/features/hobbies/andril_map/domain/policies/hobbies_map_contribution_policy.dart';
import 'package:andril_mobile/features/hobbies/andril_map/presentation/widgets/hobbies_live_map_surface.dart';
import 'package:andril_mobile/features/hobbies/andril_map/presentation/screens/hobbies_map_browse_screen.dart';
import 'package:andril_mobile/features/hobbies/diary/presentation/screens/hobbies_diary_screen.dart';
import 'package:andril_mobile/features/hobbies/home/widgets/hobbies_hero_banner.dart';
import 'package:andril_mobile/features/hobbies/xp/domain/entities/hobbies_xp_models.dart';
import 'package:andril_mobile/features/hobbies/xp/presentation/screens/hobbies_xp_overview_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _Authorized implements HobbiesAccessPolicy {
  @override
  bool get isAuthenticated => true;
  @override
  bool get isHobbiesActivated => true;
}

void main() {
  test('BRD P-12 does not imply a 280-character description limit', () {
    expect(
        HobbiesMapContributionPolicy.validateSubmission(
          elapsedSeconds: 10,
          accuracyMeters: 10,
          distanceMeters: 50,
          capturedViaLiveCamera: true,
          caption: 'a' * 281,
        ),
        isNull);
    expect(
        HobbiesMapContributionPolicy.validateSubmission(
          elapsedSeconds: 10,
          accuracyMeters: 10,
          distanceMeters: 50,
          capturedViaLiveCamera: true,
          caption: 'a' * 281,
          captionLimit: 280,
        ),
        isNotNull);
  });

  testWidgets('secret Mapbox credentials cannot create a live map',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: HobbiesLiveMapSurface(
      config:
          const HobbiesMapboxConfig(accessToken: 'sk.' 'synthetic-test-secret'),
      attractions: const [],
      onSelectAttraction: (_) {},
    )));
    expect(
        find.byKey(const Key('hobbies_live_map_unconfigured')), findsOneWidget);
    expect(find.byKey(const Key('hobbies_live_map_widget')), findsNothing);
    expect(find.textContaining('synthetic-test-secret'), findsNothing);
  });

  testWidgets(
      'reference banners keep native actions and no fabricated balances',
      (tester) async {
    var explores = 0;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SizedBox(
      width: 390,
      child: HobbiesHeroBanner(
          useReferenceArtwork: true, onExploreTap: () => explores++),
    ))));
    await tester.tap(find.byKey(const Key('hobbies_hero_banner_explore_btn')));
    expect(explores, 1);
    expect(find.text('15 FP'), findsNothing);
    final gallerySelector = find.byKey(
      const Key('hobbies_hero_banner_indicator_2'),
    );
    expect(
      find.descendant(of: gallerySelector, matching: find.text('3')),
      findsOneWidget,
    );
    expect(tester.getSize(gallerySelector).width, greaterThanOrEqualTo(48));
    expect(tester.getSize(gallerySelector).height, greaterThanOrEqualTo(48));
    await tester.tap(gallerySelector);
    await tester.pumpAndSettle();
    expect(find.text('Showcase your hobby photos'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('numbered banner controls fit compact width at large text', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(2)),
          child: Scaffold(
            body: SizedBox(width: 320, child: HobbiesHeroBanner()),
          ),
        ),
      ),
    );

    for (var number = 1; number <= 3; number++) {
      expect(find.text('$number'), findsOneWidget);
    }
    await tester.fling(
      find.byKey(const Key('hobbies_hero_banner_page_view')),
      const Offset(-260, 0),
      600,
    );
    await tester.pumpAndSettle();

    expect(
      tester.getSemantics(find.bySemanticsLabel('Go to slide 2 of 3')),
      isSemantics(isSelected: true, isButton: true, hasTapAction: true),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('XP does not disclose a foreign-module profile', (tester) async {
    await tester.pumpWidget(const MaterialApp(
        home: HobbiesXpOverviewScreen(
      screenState: HobbiesXpScreenState.ready,
      profile: HobbiesXpProfile(
          currentXp: 999,
          currentLevel: 10,
          levelTitle: 'Private foreign level',
          currentLevelBaseXp: 900,
          nextLevelXp: 1000,
          moduleScope: 'social'),
    )));
    expect(find.text('Private foreign level'), findsNothing);
    expect(find.text('999 XP'), findsNothing);
    expect(find.text('Hobbies XP Restricted'), findsOneWidget);
  });

  testWidgets('ready XP without verified data stays unavailable',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
        home: HobbiesXpOverviewScreen(
      screenState: HobbiesXpScreenState.ready,
    )));
    expect(find.text('Hobbies XP Unavailable'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('achievements remain in scope without inventing unlocks',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
        home: HobbiesXpOverviewScreen(
      screenState: HobbiesXpScreenState.ready,
      profile: HobbiesXpProfile(
          currentXp: 1,
          currentLevel: 1,
          levelTitle: 'Server title',
          currentLevelBaseXp: 0,
          nextLevelXp: 10,
          achievements: [
            HobbiesAchievement(
                id: 'a',
                title: 'Server achievement',
                description: 'A verified rule'),
            HobbiesAchievement(
                id: 'b',
                title: 'Foreign private achievement',
                description: 'Private',
                moduleScope: 'learning')
          ]),
    )));
    await tester.scrollUntilVisible(
        find.byKey(const Key('hobbies_xp_achievements')), 100);
    expect(find.text('Achievements'), findsOneWidget);
    expect(find.text('Server achievement'), findsOneWidget);
    expect(find.text('Foreign private achievement'), findsNothing);
    expect(find.text('Locked'), findsOneWidget);
  });

  for (final (key, path) in [
    ('hobbies_quick_action_map_card', HobbiesRoutes.map),
    ('hobbies_quick_action_diary_card', HobbiesRoutes.diary),
  ]) {
    testWidgets('Home reaches $path without a configured service',
        (tester) async {
      final router = createHobbiesRouter(
          accessPolicy: _Authorized(), initialLocation: HobbiesRoutes.home);
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(Key(key)));
      await tester.tap(find.byKey(Key(key)));
      await tester.pumpAndSettle();
      expect(
          find.byType(path == HobbiesRoutes.map
              ? HobbiesMapBrowseScreen
              : HobbiesDiaryScreen),
          findsOneWidget);
      expect(router.canPop(), isTrue);
    });
  }
}
