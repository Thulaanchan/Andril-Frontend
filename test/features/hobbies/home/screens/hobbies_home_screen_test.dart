import 'package:andril_mobile/app/themes/hobbies/hobbies_theme.dart';
import 'package:andril_mobile/features/hobbies/home/screens/hobbies_home_screen.dart';
import 'package:andril_mobile/features/hobbies/home/widgets/hobbies_app_header.dart';
import 'package:andril_mobile/features/hobbies/home/widgets/hobbies_gallery_entry_card.dart';
import 'package:andril_mobile/features/hobbies/home/widgets/hobbies_hero_banner.dart';
import 'package:andril_mobile/features/hobbies/home/widgets/hobbies_quick_actions_grid.dart';
import 'package:andril_mobile/features/hobbies/home/widgets/hobbies_recommended_people.dart';
import 'package:andril_mobile/features/hobbies/home/widgets/hobbies_xp_card.dart';
import 'package:andril_mobile/features/hobbies/presentation/widgets/andril_hobbies_scaffold.dart';
import 'package:andril_mobile/features/hobbies/presentation/widgets/hobbies_bottom_nav_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _buildHomeScreenTestWrapper({
  required Widget child,
  double width = 360.0,
  double height = 640.0,
  double textScale = 1.0,
}) {
  return MaterialApp(
    theme: HobbiesTheme.lightTheme,
    home: Center(
      child: SizedBox(
        width: width,
        height: height,
        child: MediaQuery(
          data: MediaQueryData(
            size: Size(width, height),
            textScaler: TextScaler.linear(textScale),
          ),
          child: child,
        ),
      ),
    ),
  );
}

const List<HobbiesRecommendedPerson> testPeople = <HobbiesRecommendedPerson>[
  HobbiesRecommendedPerson(
    id: 'usr_001',
    displayName: 'Aarav Chen',
    primaryHobby: 'Photography',
  ),
  HobbiesRecommendedPerson(
    id: 'usr_002',
    displayName: 'Elena Rostova',
    primaryHobby: 'Hiking',
  ),
];

const List<HobbiesRecommendedPerson> extendedTestPeople =
    <HobbiesRecommendedPerson>[
      HobbiesRecommendedPerson(
        id: 'usr_001',
        displayName: 'Aarav Chen',
        primaryHobby: 'Photography',
      ),
      HobbiesRecommendedPerson(
        id: 'usr_002',
        displayName: 'Elena Rostova',
        primaryHobby: 'Hiking',
      ),
      HobbiesRecommendedPerson(
        id: 'usr_003',
        displayName: 'Marcus Brody',
        primaryHobby: 'Astronomy',
      ),
      HobbiesRecommendedPerson(
        id: 'usr_004',
        displayName: 'Chloe Dubois',
        primaryHobby: 'Baking',
      ),
      HobbiesRecommendedPerson(
        id: 'usr_005',
        displayName: 'Vikram Joshi',
        primaryHobby: 'Gardening',
      ),
    ];

void main() {
  group('HobbiesHomeScreen Assembly Acceptance Tests (M3-CP-03C)', () {
    // 1. Hobbies Home screen renders
    testWidgets(
      '1. Hobbies Home screen renders successfully with approved scaffold',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          _buildHomeScreenTestWrapper(child: const HobbiesHomeScreen()),
        );

        expect(find.byType(HobbiesHomeScreen), findsOneWidget);
        expect(find.byType(AndrilHobbiesScaffold), findsOneWidget);
      },
    );

    // 2. Existing approved scaffold and header are reused
    testWidgets('2. Reuses existing approved scaffold and branded app header', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _buildHomeScreenTestWrapper(child: const HobbiesHomeScreen()),
      );

      final AndrilHobbiesScaffold scaffold = tester
          .widget<AndrilHobbiesScaffold>(find.byType(AndrilHobbiesScaffold));
      expect(scaffold.showWave, isTrue);

      expect(find.byType(HobbiesAppHeader), findsOneWidget);
      expect(find.text('Andril'), findsOneWidget);
      expect(find.text('Hobbies'), findsOneWidget);
    });

    // 3. Expected section order is preserved
    testWidgets('3. Preserves expected prototype vertical section order', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _buildHomeScreenTestWrapper(
          width: 360.0,
          height: 1800.0,
          child: const HobbiesHomeScreen(
            currentXp: 1200,
            targetXp: 2000,
            level: 4,
            flightPoints: 80,
            recommendedPeople: testPeople,
          ),
        ),
      );

      final double yHeader = tester
          .getTopLeft(find.byType(HobbiesAppHeader))
          .dy;
      final double yHero = tester.getTopLeft(find.byType(HobbiesHeroBanner)).dy;
      final double yXp = tester.getTopLeft(find.byType(HobbiesXpCard)).dy;
      final double yExplore = tester
          .getTopLeft(find.byKey(const Key('hobbies_home_explore_heading')))
          .dy;
      final double yQuickActions = tester
          .getTopLeft(find.byType(HobbiesQuickActionsGrid))
          .dy;
      final double yPeople = tester
          .getTopLeft(find.byType(HobbiesRecommendedPeople))
          .dy;
      final double yGallery = tester
          .getTopLeft(find.byType(HobbiesGalleryEntryCard))
          .dy;

      expect(yHeader, lessThan(yHero));
      expect(yHero, lessThan(yXp));
      expect(yXp, lessThan(yExplore));
      expect(yExplore, lessThan(yQuickActions));
      expect(yQuickActions, lessThan(yPeople));
      expect(yPeople, lessThan(yGallery));
    });

    // 4. Hero Banner renders and supports genuine swipe gestures
    testWidgets('4. Hero Banner renders and supports genuine swipe gestures', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _buildHomeScreenTestWrapper(
          width: 360.0,
          height: 640.0,
          child: const HobbiesHomeScreen(flightPoints: 120),
        ),
      );

      expect(find.text('Creative Tribe'), findsOneWidget);

      final Finder pageViewFinder = find.byKey(
        const Key('hobbies_hero_banner_page_view'),
      );
      await tester.ensureVisible(pageViewFinder);
      await tester.pumpAndSettle();

      final Size pageSize = tester.getSize(pageViewFinder);
      final Offset center = tester.getCenter(pageViewFinder);
      final double dragOffset = -(pageSize.width * 0.70);

      // Swipe left to Slide 2 (Flight Points & Map)
      await tester.dragFrom(center, Offset(dragOffset, 0.0));
      await tester.pumpAndSettle();

      expect(find.text('FLIGHT POINTS'), findsOneWidget);
      expect(find.text('120 FP'), findsOneWidget);

      // Swipe left to Slide 3 (Photo Gallery)
      await tester.dragFrom(center, Offset(dragOffset, 0.0));
      await tester.pumpAndSettle();

      expect(find.text('HOBBIES GALLERY'), findsOneWidget);
      expect(
        find.byKey(const Key('hobbies_hero_banner_gallery_btn')),
        findsOneWidget,
      );
    });

    // 5. XP Card receives the supplied values
    testWidgets(
      '5. XP Card receives and displays supplied XP and level values',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          _buildHomeScreenTestWrapper(
            width: 360.0,
            height: 640.0,
            child: const HobbiesHomeScreen(
              currentXp: 1450,
              targetXp: 2000,
              level: 3,
            ),
          ),
        );

        expect(find.text('1450 / 2000 XP'), findsOneWidget);
        expect(find.text('Level 3'), findsOneWidget);
        expect(find.text('Hobbies XP'), findsOneWidget);
      },
    );

    // 6. Flight Points remain separate from XP
    testWidgets('6. Flight Points remain separate from XP without conversion', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _buildHomeScreenTestWrapper(
          width: 360.0,
          height: 640.0,
          child: const HobbiesHomeScreen(
            currentXp: 500,
            targetXp: 1000,
            flightPoints: 75,
          ),
        ),
      );

      final Finder pageViewFinder = find.byKey(
        const Key('hobbies_hero_banner_page_view'),
      );
      await tester.ensureVisible(pageViewFinder);
      await tester.pumpAndSettle();

      final Size pageSize = tester.getSize(pageViewFinder);
      final Offset center = tester.getCenter(pageViewFinder);

      await tester.dragFrom(center, Offset(-(pageSize.width * 0.70), 0.0));
      await tester.pumpAndSettle();

      // Flight Points balance is distinctly formatted with 'FP'
      expect(find.text('75 FP'), findsOneWidget);
      // XP balance is distinctly formatted with 'XP'
      expect(find.text('500 / 1000 XP'), findsOneWidget);
      // Ensure no conversion or coin tokens exist
      expect(find.textContaining('Coins', findRichText: true), findsNothing);
      expect(find.textContaining('Rate', findRichText: true), findsNothing);
    });

    // 7. Quick Actions Grid renders all four cards
    testWidgets(
      '7. Quick Actions Grid renders all four cards with correct titles',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          _buildHomeScreenTestWrapper(
            width: 360.0,
            height: 800.0,
            child: const HobbiesHomeScreen(),
          ),
        );

        expect(
          find.byKey(const Key('hobbies_quick_action_connections_card')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('hobbies_home_gallery_card')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('hobbies_quick_action_diary_card')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('hobbies_quick_action_map_card')),
          findsOneWidget,
        );
      },
    );

    // 8. Recommended People receives supplied authorized data
    testWidgets('8. Recommended People receives supplied authorized data', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _buildHomeScreenTestWrapper(
          width: 360.0,
          height: 800.0,
          child: const HobbiesHomeScreen(recommendedPeople: testPeople),
        ),
      );

      final Finder recSection = find.byType(HobbiesRecommendedPeople);
      await tester.ensureVisible(recSection);
      await tester.pumpAndSettle();

      expect(find.text('Recommended hobby people'), findsOneWidget);
      expect(find.text('Aarav Chen'), findsOneWidget);
      expect(find.text('Photography'), findsOneWidget);
      expect(find.text('Elena Rostova'), findsOneWidget);
      expect(find.text('Hiking'), findsOneWidget);
    });

    // 9. Dedicated Gallery Entry Card renders
    testWidgets('9. Dedicated Gallery Entry Card renders at the bottom', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _buildHomeScreenTestWrapper(
          width: 360.0,
          height: 640.0,
          child: const HobbiesHomeScreen(),
        ),
      );

      final Finder galleryEntry = find.byKey(
        const Key('hobbies_home_gallery_entry_card'),
      );
      await tester.ensureVisible(galleryEntry);
      await tester.pumpAndSettle();

      expect(galleryEntry, findsOneWidget);
      expect(find.text('Photo Gallery'), findsOneWidget);
      expect(find.text('Hobbies Gallery'), findsOneWidget);
    });

    // 10. Missing data produces safe unavailable states
    testWidgets(
      '10. Missing presentation data produces safe unavailable states',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          _buildHomeScreenTestWrapper(
            width: 360.0,
            height: 640.0,
            child: const HobbiesHomeScreen(
              currentXp: null,
              targetXp: null,
              level: null,
              flightPoints: null,
              recommendedPeople: null,
              recommendationsState: HobbiesRecommendedState.unavailable,
            ),
          ),
        );

        // XP Card shows XP Unavailable
        expect(find.text('XP Unavailable'), findsOneWidget);

        // Recommendations show Recommendations Unavailable
        final Finder recSection = find.byType(HobbiesRecommendedPeople);
        await tester.ensureVisible(recSection);
        await tester.pumpAndSettle();
        expect(find.text('Recommendations Unavailable'), findsOneWidget);

        // Hero Banner Slide 2 shows Balance Unavailable
        final Finder pageViewFinder = find.byKey(
          const Key('hobbies_hero_banner_page_view'),
        );
        await tester.ensureVisible(pageViewFinder);
        await tester.pumpAndSettle();

        final Size pageSize = tester.getSize(pageViewFinder);
        final Offset center = tester.getCenter(pageViewFinder);

        await tester.dragFrom(center, Offset(-(pageSize.width * 0.70), 0.0));
        await tester.pumpAndSettle();

        expect(find.text('Balance Unavailable'), findsOneWidget);
      },
    );

    // 11. No fabricated personalization or balances appear
    testWidgets('11. No fabricated personalization or balances appear', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _buildHomeScreenTestWrapper(
          width: 360.0,
          height: 640.0,
          child: const HobbiesHomeScreen(),
        ),
      );

      // No fake notification badges
      expect(find.text('99+'), findsNothing);
      expect(
        find.descendant(
          of: find.byType(HobbiesAppHeader),
          matching: find.text('1'),
        ),
        findsNothing,
      );
      // No fabricated user names
      expect(find.text('John Doe'), findsNothing);
      expect(find.text('Jane Smith'), findsNothing);
    });

    // 12. Quick Actions Gallery callback executes exactly once
    testWidgets('12. Quick Actions Gallery callback executes exactly once', (
      WidgetTester tester,
    ) async {
      int galleryTaps = 0;

      await tester.pumpWidget(
        _buildHomeScreenTestWrapper(
          width: 360.0,
          height: 640.0,
          child: HobbiesHomeScreen(onGalleryTap: () => galleryTaps++),
        ),
      );

      final Finder galleryCard = find.byKey(
        const Key('hobbies_home_gallery_card'),
      );
      await tester.ensureVisible(galleryCard);
      await tester.pumpAndSettle();

      await tester.tap(galleryCard);
      await tester.pumpAndSettle();

      expect(galleryTaps, equals(1));
    });

    // 13. Hero Banner Gallery callback executes exactly once
    testWidgets('13. Hero Banner Gallery callback executes exactly once', (
      WidgetTester tester,
    ) async {
      int galleryTaps = 0;

      await tester.pumpWidget(
        _buildHomeScreenTestWrapper(
          width: 360.0,
          height: 640.0,
          child: HobbiesHomeScreen(onGalleryTap: () => galleryTaps++),
        ),
      );

      final Finder pageViewFinder = find.byKey(
        const Key('hobbies_hero_banner_page_view'),
      );
      await tester.ensureVisible(pageViewFinder);
      await tester.pumpAndSettle();

      final Size pageSize = tester.getSize(pageViewFinder);
      final Offset center = tester.getCenter(pageViewFinder);
      final double dragOffset = -(pageSize.width * 0.70);

      // Drag to Slide 2
      await tester.dragFrom(center, Offset(dragOffset, 0.0));
      await tester.pumpAndSettle();

      // Drag to Slide 3
      await tester.dragFrom(center, Offset(dragOffset, 0.0));
      await tester.pumpAndSettle();

      final Finder heroGalleryBtn = find.byKey(
        const Key('hobbies_hero_banner_gallery_btn'),
      );
      await tester.ensureVisible(heroGalleryBtn);
      await tester.pumpAndSettle();

      await tester.tap(heroGalleryBtn);
      await tester.pumpAndSettle();

      expect(galleryTaps, equals(1));
    });

    // 14. Dedicated Gallery callback executes exactly once
    testWidgets('14. Dedicated Gallery callback executes exactly once', (
      WidgetTester tester,
    ) async {
      int galleryTaps = 0;

      await tester.pumpWidget(
        _buildHomeScreenTestWrapper(
          width: 360.0,
          height: 640.0,
          child: HobbiesHomeScreen(onGalleryTap: () => galleryTaps++),
        ),
      );

      final Finder galleryEntry = find.byKey(
        const Key('hobbies_home_gallery_entry_card'),
      );
      await tester.ensureVisible(galleryEntry);
      await tester.pumpAndSettle();

      await tester.tap(galleryEntry);
      await tester.pumpAndSettle();

      expect(galleryTaps, equals(1));
    });

    // 15. Missing callbacks cannot trigger navigation
    testWidgets('15. Missing callbacks cannot trigger navigation or throw', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _buildHomeScreenTestWrapper(
          width: 360.0,
          height: 640.0,
          child: const HobbiesHomeScreen(
            onGalleryTap: null,
            onConnectionsTap: null,
            onDiaryTap: null,
            onMapTap: null,
            onExploreTap: null,
            onNotificationTap: null,
          ),
        ),
      );

      // Dedicated Gallery card brought into view
      final Finder galleryEntry = find.byKey(
        const Key('hobbies_home_gallery_entry_card'),
      );
      await tester.ensureVisible(galleryEntry);
      await tester.pumpAndSettle();

      // Verify disabled semantics explicitly
      final Semantics gallerySemantics = tester.widget<Semantics>(
        find.ancestor(of: galleryEntry, matching: find.byType(Semantics)).first,
      );
      expect(gallerySemantics.properties.enabled, isFalse);

      // Tap to ensure zero side effects
      await tester.tap(galleryEntry);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    // 16. Other supplied callbacks are forwarded correctly
    testWidgets(
      '16. Forwards notifications, explore, diary, map, and person callbacks correctly',
      (WidgetTester tester) async {
        int notifTaps = 0;
        int exploreTaps = 0;
        int diaryTaps = 0;
        int mapTaps = 0;
        int xpTaps = 0;
        String? selectedPersonId;

        await tester.pumpWidget(
          _buildHomeScreenTestWrapper(
            width: 360.0,
            height: 640.0,
            child: HobbiesHomeScreen(
              unreadNotificationsCount: 3,
              onNotificationTap: () => notifTaps++,
              onExploreTap: () => exploreTaps++,
              onDiaryTap: () => diaryTaps++,
              onMapTap: () => mapTaps++,
              currentXp: 800,
              targetXp: 1000,
              onXpTap: () => xpTaps++,
              recommendedPeople: testPeople,
              onPersonTap: (String id) => selectedPersonId = id,
            ),
          ),
        );

        // 1. Header notifications
        final Finder notifBtn = find.byKey(
          const Key('hobbies_app_header_notifications_button'),
        );
        await tester.tap(notifBtn);
        await tester.pumpAndSettle();
        expect(notifTaps, equals(1));

        // 2. XP Card tap
        final Finder xpCard = find.byKey(const Key('hobbies_xp_card_inkwell'));
        await tester.ensureVisible(xpCard);
        await tester.pumpAndSettle();
        await tester.tap(xpCard);
        await tester.pumpAndSettle();
        expect(xpTaps, equals(1));

        // 3. Explore header action
        final Finder exploreBtn = find.byKey(
          const Key('hobbies_home_explore_see_all'),
        );
        await tester.ensureVisible(exploreBtn);
        await tester.pumpAndSettle();
        await tester.tap(exploreBtn);
        await tester.pumpAndSettle();
        expect(exploreTaps, equals(1));

        // 4. Diary card
        final Finder diaryCard = find.byKey(
          const Key('hobbies_quick_action_diary_card'),
        );
        await tester.ensureVisible(diaryCard);
        await tester.pumpAndSettle();
        await tester.tap(diaryCard);
        await tester.pumpAndSettle();
        expect(diaryTaps, equals(1));

        // 5. Map card
        final Finder mapCard = find.byKey(
          const Key('hobbies_quick_action_map_card'),
        );
        await tester.ensureVisible(mapCard);
        await tester.pumpAndSettle();
        await tester.tap(mapCard);
        await tester.pumpAndSettle();
        expect(mapTaps, equals(1));

        // 6. Person selection
        final Finder personCard = find.byKey(
          const Key('hobbies_recommended_person_card_usr_001'),
        );
        await tester.ensureVisible(personCard);
        await tester.pumpAndSettle();
        await tester.tap(personCard);
        await tester.pumpAndSettle();
        expect(selectedPersonId, equals('usr_001'));
      },
    );

    // 17. Loading, error, unavailable and access-denied states are distinct
    testWidgets(
      '17. Loading, error, unavailable and access-denied states are distinct',
      (WidgetTester tester) async {
        // Loading State
        await tester.pumpWidget(
          _buildHomeScreenTestWrapper(
            child: const HobbiesHomeScreen(
              state: HobbiesHomeScreenState.loading,
            ),
          ),
        );
        expect(find.byKey(const Key('hobbies_home_loading')), findsOneWidget);
        expect(find.text('Loading Hobbies'), findsOneWidget);
        expect(find.byType(HobbiesHeroBanner), findsNothing);

        // Error State
        await tester.pumpWidget(
          _buildHomeScreenTestWrapper(
            child: const HobbiesHomeScreen(
              state: HobbiesHomeScreenState.error,
              errorMessage: 'Network timeout',
            ),
          ),
        );
        expect(find.byKey(const Key('hobbies_home_error')), findsOneWidget);
        expect(find.text('Unable to Load Hobbies Home'), findsOneWidget);
        expect(find.text('Network timeout'), findsOneWidget);

        // Access Denied State
        await tester.pumpWidget(
          _buildHomeScreenTestWrapper(
            child: const HobbiesHomeScreen(
              state: HobbiesHomeScreenState.accessDenied,
            ),
          ),
        );
        expect(
          find.byKey(const Key('hobbies_home_access_denied')),
          findsOneWidget,
        );
        expect(find.text('Hobbies Access Restricted'), findsOneWidget);
      },
    );

    // 18. Ready-to-denied transition removes personalized information and discovery actions
    testWidgets(
      '18. Ready-to-denied transition removes personalized information and discovery actions',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          _buildHomeScreenTestWrapper(
            width: 360.0,
            height: 640.0,
            child: const HobbiesHomeScreen(
              state: HobbiesHomeScreenState.ready,
              currentXp: 1500,
              targetXp: 2000,
              level: 4,
              flightPoints: 80,
              recommendedPeople: testPeople,
            ),
          ),
        );

        expect(find.text('1500 / 2000 XP'), findsOneWidget);
        expect(find.text('Level 4'), findsOneWidget);

        // Verify person card before transition
        final Finder personCard = find.byKey(
          const Key('hobbies_recommended_person_card_usr_001'),
        );
        await tester.ensureVisible(personCard);
        await tester.pumpAndSettle();
        expect(find.text('Aarav Chen'), findsOneWidget);

        // Transition to Access Denied
        await tester.pumpWidget(
          _buildHomeScreenTestWrapper(
            width: 360.0,
            height: 640.0,
            child: const HobbiesHomeScreen(
              state: HobbiesHomeScreenState.accessDenied,
              currentXp: 1500,
              targetXp: 2000,
              level: 4,
              flightPoints: 80,
              recommendedPeople: testPeople,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // All personalized profile and discovery data are purged from the tree
        expect(find.text('1500 / 2000 XP'), findsNothing);
        expect(find.text('Level 4'), findsNothing);
        expect(find.text('80 FP'), findsNothing);
        expect(find.text('Aarav Chen'), findsNothing);
        expect(find.text('Photography'), findsNothing);
        expect(
          find.byKey(const Key('hobbies_home_access_denied')),
          findsOneWidget,
        );
        expect(find.text('Hobbies Access Restricted'), findsOneWidget);
      },
    );

    // 19. Genuine vertical Home scrolling reaches the bottom Gallery section
    testWidgets(
      '19. Genuine vertical Home scrolling reaches the bottom Gallery section',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          _buildHomeScreenTestWrapper(
            width: 360.0,
            height: 600.0,
            child: const HobbiesHomeScreen(recommendedPeople: testPeople),
          ),
        );

        final Finder primaryScrollFinder = find.byKey(
          const Key('hobbies_home_primary_scroll_view'),
        );
        expect(primaryScrollFinder, findsOneWidget);

        final Finder galleryEntry = find.byKey(
          const Key('hobbies_home_gallery_entry_card'),
        );

        // Verify that primary vertical scroll drag moves content
        final ScrollableState scrollable = tester.state(
          find
              .descendant(
                of: primaryScrollFinder,
                matching: find.byType(Scrollable),
              )
              .first,
        );
        final double initialOffset = scrollable.position.pixels;
        expect(initialOffset, equals(0.0));

        // Drag vertically up on the primary scroll view
        await tester.drag(primaryScrollFinder, const Offset(0.0, -450.0));
        await tester.pumpAndSettle();

        final double scrolledOffset = scrollable.position.pixels;
        expect(scrolledOffset, greaterThan(0.0));

        // Wrapped accessible labels can increase content height. Continue a real
        // vertical gesture until the Gallery card enters this viewport.
        await tester.scrollUntilVisible(
          galleryEntry,
          180,
          scrollable: find
              .descendant(
                of: primaryScrollFinder,
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.pumpAndSettle();

        // Gallery entry card is now visible within the 600dp viewport
        expect(galleryEntry, findsOneWidget);
        final double cardTop = tester.getTopLeft(galleryEntry).dy;
        expect(cardTop, lessThan(600.0));
        expect(cardTop, greaterThanOrEqualTo(0.0));
      },
    );

    // 20. Horizontal gestures remain functional inside the vertical Home layout
    testWidgets(
      '20. Horizontal gestures remain functional inside the vertical Home layout',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          _buildHomeScreenTestWrapper(
            width: 360.0,
            height: 640.0,
            child: const HobbiesHomeScreen(
              flightPoints: 50,
              recommendedPeople: extendedTestPeople,
            ),
          ),
        );

        final Finder primaryScrollFinder = find.byKey(
          const Key('hobbies_home_primary_scroll_view'),
        );
        final ScrollableState primaryScrollable = tester.state(
          find
              .descendant(
                of: primaryScrollFinder,
                matching: find.byType(Scrollable),
              )
              .first,
        );

        // Verify initial state
        expect(primaryScrollable.position.pixels, equals(0.0));
        expect(find.text('Creative Tribe'), findsOneWidget);

        final Finder pageViewFinder = find.byKey(
          const Key('hobbies_hero_banner_page_view'),
        );
        await tester.ensureVisible(pageViewFinder);
        await tester.pumpAndSettle();

        final Size pageSize = tester.getSize(pageViewFinder);
        final Offset center = tester.getCenter(pageViewFinder);

        // Capture baseline vertical scroll offset before horizontal banner swipe
        final double preBannerScrollY = primaryScrollable.position.pixels;

        // 1. Horizontal swipe inside Hero Banner
        await tester.dragFrom(center, Offset(-(pageSize.width * 0.70), 0.0));
        await tester.pumpAndSettle();

        expect(find.text('FLIGHT POINTS'), findsOneWidget);
        expect(find.text('50 FP'), findsOneWidget);
        // Ensure horizontal swipe did not trigger vertical scrolling
        expect(primaryScrollable.position.pixels, equals(preBannerScrollY));

        // 2. Horizontal scroll on Recommended People section
        final Finder recScrollView = find.byKey(
          const Key('hobbies_recommended_people_scroll_view'),
        );
        await tester.ensureVisible(recScrollView);
        await tester.pumpAndSettle();

        final ScrollableState recScrollable = tester.state<ScrollableState>(
          find.descendant(of: recScrollView, matching: find.byType(Scrollable)),
        );
        final double preRecScrollX = recScrollable.position.pixels;
        final double preRecScrollY = primaryScrollable.position.pixels;

        // Drag recommended people horizontally by 450dp to bring Vikram Joshi fully into view
        await tester.drag(recScrollView, const Offset(-450.0, 0.0));
        await tester.pumpAndSettle();

        // Vikram Joshi (5th profile) should now be rendered and within horizontal viewport
        expect(find.text('Vikram Joshi'), findsOneWidget);
        // Ensure horizontal drag did not alter primary vertical scroll position
        expect(primaryScrollable.position.pixels, equals(preRecScrollY));
        // Ensure horizontal scroll extent changed
        expect(recScrollable.position.pixels, greaterThan(preRecScrollX));

        // Verify actual horizontal viewport containment of the recommended profile
        final Rect recBox = tester.getRect(recScrollView);
        final Rect personBox = tester.getRect(find.text('Vikram Joshi'));
        expect(
          personBox.left >= recBox.left && personBox.right <= recBox.right,
          isTrue,
          reason:
              'Vikram Joshi profile card must be within the horizontal viewport of Recommended People',
        );

        // 3. Vertical drag on primary Home scroll view with boundary-aware extent measurement
        // Select gesture target: visible, non-nested region (Gallery entry card)
        final Finder dragTargetFinder = find.byKey(
          const Key('hobbies_home_gallery_entry_card'),
        );
        await tester.ensureVisible(dragTargetFinder);
        await tester.pumpAndSettle();

        final double preVerticalY = primaryScrollable.position.pixels;
        final double minExtent = primaryScrollable.position.minScrollExtent;
        final double maxExtent = primaryScrollable.position.maxScrollExtent;
        final double remainingForward = maxExtent - preVerticalY;

        // Diagnostic output of scroll boundary metrics
        // ignore: avoid_print
        print(
          'TEST 20 SCROLL METRICS: minExtent=$minExtent, maxExtent=$maxExtent, currentY=$preVerticalY, remainingForward=$remainingForward',
        );

        if (remainingForward <= 1.0) {
          // At maximum scroll extent: perform reverse vertical drag (finger down, positive dy)
          // to move viewport back towards top and verify scroll responsiveness
          await tester.drag(dragTargetFinder, const Offset(0.0, 250.0));
          await tester.pumpAndSettle();

          expect(
            primaryScrollable.position.pixels,
            lessThan(preVerticalY),
            reason:
                'Reverse vertical drag from bottom boundary must decrease scroll offset',
          );
        } else {
          // Forward vertical drag advances scroll offset towards bottom
          await tester.drag(dragTargetFinder, const Offset(0.0, -250.0));
          await tester.pumpAndSettle();

          expect(
            primaryScrollable.position.pixels,
            greaterThan(preVerticalY),
            reason: 'Forward vertical drag must increase scroll offset',
          );
        }
        expect(tester.takeException(), isNull);
      },
    );

    // 21. Responsive regression across all nine width/text-scale combinations
    testWidgets(
      '21. Responsive regression across all nine width/text-scale combinations',
      (WidgetTester tester) async {
        final List<double> viewports = <double>[300.0, 360.0, 412.0];
        final List<double> scales = <double>[1.0, 1.5, 2.0];

        final originalOnError = FlutterError.onError;
        final capturedErrors = <FlutterErrorDetails>[];

        FlutterError.onError = (FlutterErrorDetails details) {
          capturedErrors.add(details);
          originalOnError?.call(details);
        };

        try {
          for (final double width in viewports) {
            for (final double scale in scales) {
              capturedErrors.clear();
              await tester.pumpWidget(const SizedBox.shrink());
              await tester.pumpAndSettle();

              await tester.pumpWidget(
                _buildHomeScreenTestWrapper(
                  width: width,
                  height: 700.0,
                  textScale: scale,
                  child: HobbiesHomeScreen(
                    key: ValueKey<String>('home_${width}_$scale'),
                    currentXp: 800,
                    targetXp: 1000,
                    level: 2,
                    flightPoints: 20,
                    recommendedPeople: testPeople,
                    onGalleryTap: () {},
                  ),
                ),
              );
              await tester.pumpAndSettle();

              // Diagnostic dump if errors were recorded
              if (capturedErrors.isNotEmpty) {
                for (final FlutterErrorDetails err in capturedErrors) {
                  // ignore: avoid_print
                  print(
                    '================ RENDERFLEX ERROR DIAGNOSTIC ===============',
                  );
                  // ignore: avoid_print
                  print('Configuration: width=$width, textScale=$scale');
                  // ignore: avoid_print
                  print('Summary: ${err.summary}');
                  // ignore: avoid_print
                  print('Exception: ${err.exception}');
                  // ignore: avoid_print
                  print('Library: ${err.library}');
                  // ignore: avoid_print
                  print('Context: ${err.context}');
                  if (err.informationCollector != null) {
                    // ignore: avoid_print
                    print('Information Collector:');
                    for (final DiagnosticsNode node
                        in err.informationCollector!()) {
                      // ignore: avoid_print
                      print('  [DiagnosticsNode] ${node.toDescription()}');
                      // ignore: avoid_print
                      print('  [Details] ${node.toStringDeep()}');
                    }
                  }
                  // ignore: avoid_print
                  print('Stack: ${err.stack}');
                  // ignore: avoid_print
                  print(
                    '============================================================',
                  );
                }
              }

              expect(
                tester.takeException(),
                isNull,
                reason:
                    'Overflow in HobbiesHomeScreen at width $width, scale $scale',
              );
              expect(find.text('Andril'), findsOneWidget);
            }
          }
        } finally {
          FlutterError.onError = originalOnError;
        }
      },
    );

    // 22. No duplicate Gallery keys, retired functionality or cross-module profile information
    testWidgets(
      '22. No duplicate Gallery keys, retired functionality or cross-module profile information',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          _buildHomeScreenTestWrapper(
            width: 360.0,
            height: 1800.0,
            child: const HobbiesHomeScreen(recommendedPeople: testPeople),
          ),
        );

        // Key separation verification
        expect(
          find.byKey(const Key('hobbies_home_gallery_card')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('hobbies_home_gallery_entry_card')),
          findsOneWidget,
        );

        // Excluded features verification
        expect(
          find.textContaining('Portfolio', findRichText: true),
          findsNothing,
        );
        expect(find.textContaining('Dating', findRichText: true), findsNothing);
        expect(find.textContaining('Event', findRichText: true), findsNothing);
        expect(
          find.textContaining('Romantic', findRichText: true),
          findsNothing,
        );
        expect(
          find.textContaining('Learning', findRichText: true),
          findsNothing,
        );
      },
    );

    // 23. Bottom navigation bar integration: mounts exactly one bar with Home selected
    testWidgets(
      '23. Mounts exactly one HobbiesBottomNavBar with all five tabs and Home selected',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          _buildHomeScreenTestWrapper(child: const HobbiesHomeScreen()),
        );

        expect(find.byType(HobbiesBottomNavBar), findsOneWidget);
        expect(find.byKey(HobbiesBottomNavBar.rootKey), findsOneWidget);

        for (final HobbiesNavTab tab in HobbiesNavTab.values) {
          expect(find.byKey(tab.key), findsOneWidget);
        }

        final Semantics homeSemantics = tester.widget<Semantics>(
          find.byKey(HobbiesNavTab.home.key),
        );
        expect(homeSemantics.properties.selected, isTrue);

        final Semantics clubsSemantics = tester.widget<Semantics>(
          find.byKey(HobbiesNavTab.clubs.key),
        );
        expect(clubsSemantics.properties.selected, isFalse);
        expect(clubsSemantics.properties.enabled, isFalse);
      },
    );

    // 24. Bottom navigation callback invocation and unavailable tab safety
    testWidgets(
      '24. Bottom navigation invokes callback for available tabs and ignores unavailable tabs',
      (WidgetTester tester) async {
        HobbiesNavTab? capturedTab;
        await tester.pumpWidget(
          _buildHomeScreenTestWrapper(
            child: HobbiesHomeScreen(
              availableNavTabs: const {HobbiesNavTab.home, HobbiesNavTab.clubs},
              onNavTabSelected: (tab) => capturedTab = tab,
            ),
          ),
        );

        // Tap disabled Explore tab
        await tester.tap(find.byKey(HobbiesNavTab.explore.key));
        await tester.pumpAndSettle();
        expect(capturedTab, isNull);

        // Tap enabled Clubs tab
        await tester.tap(find.byKey(HobbiesNavTab.clubs.key));
        await tester.pumpAndSettle();
        expect(capturedTab, equals(HobbiesNavTab.clubs));
      },
    );

    // 25. Bottom navigation is withheld in error and access-denied states (fail-closed privacy)
    testWidgets(
      '25. Navigation bar is withheld in error and accessDenied states for fail-closed privacy',
      (WidgetTester tester) async {
        // Error state
        await tester.pumpWidget(
          _buildHomeScreenTestWrapper(
            child: const HobbiesHomeScreen(
              state: HobbiesHomeScreenState.error,
              errorMessage: 'Failed to load dashboard',
            ),
          ),
        );
        expect(find.byType(HobbiesBottomNavBar), findsNothing);

        // Access Denied state
        await tester.pumpWidget(
          _buildHomeScreenTestWrapper(
            child: const HobbiesHomeScreen(
              state: HobbiesHomeScreenState.accessDenied,
            ),
          ),
        );
        expect(find.byType(HobbiesBottomNavBar), findsNothing);
      },
    );

    // 26. Bottom navigation bar remains fixed at bottom during vertical scrolling
    testWidgets(
      '26. Bottom navigation bar remains fixed at bottom during vertical content scroll',
      (WidgetTester tester) async {
        final ScrollController controller = ScrollController();
        await tester.pumpWidget(
          _buildHomeScreenTestWrapper(
            height: 600.0,
            child: HobbiesHomeScreen(
              scrollController: controller,
              recommendedPeople: extendedTestPeople,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final Rect initialNavBarRect = tester.getRect(
          find.byKey(HobbiesBottomNavBar.rootKey),
        );
        final double initialScrollOffset = controller.offset;

        // Scroll content down by 300dp
        await tester.drag(
          find.byKey(const Key('hobbies_home_primary_scroll_view')),
          const Offset(0.0, -300.0),
        );
        await tester.pumpAndSettle();

        final Rect scrolledNavBarRect = tester.getRect(
          find.byKey(HobbiesBottomNavBar.rootKey),
        );

        // Verify content actually scrolled
        expect(controller.offset, greaterThan(initialScrollOffset));

        // Position of floating bottom nav bar must remain completely unchanged
        expect(scrolledNavBarRect, equals(initialNavBarRect));

        // Verify bottom nav bar is anchored at bottom and does not consume full viewport
        expect(scrolledNavBarRect.top, greaterThan(450.0));
        expect(scrolledNavBarRect.height, lessThan(120.0));
      },
    );

    // 27. Bottom Gallery entry remains fully reachable and interactive above navigation bar
    testWidgets(
      '27. Bottom Gallery entry card is fully visible and interactive above the navigation bar',
      (WidgetTester tester) async {
        bool galleryTapped = false;
        await tester.pumpWidget(
          _buildHomeScreenTestWrapper(
            height: 640.0,
            child: HobbiesHomeScreen(
              onGalleryTap: () => galleryTapped = true,
              recommendedPeople: extendedTestPeople,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final galleryCardFinder = find.byKey(
          const Key('hobbies_home_gallery_entry_card'),
        );
        await tester.ensureVisible(galleryCardFinder);
        await tester.pumpAndSettle();

        expect(galleryCardFinder, findsOneWidget);
        await tester.tap(galleryCardFinder);
        await tester.pumpAndSettle();

        expect(galleryTapped, isTrue);
      },
    );
  });
}
