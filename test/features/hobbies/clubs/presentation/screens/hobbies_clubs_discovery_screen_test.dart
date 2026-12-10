import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:andril_mobile/app/themes/hobbies/hobbies_theme.dart';
import 'package:andril_mobile/features/hobbies/clubs/domain/entities/hobbies_club.dart';
import 'package:andril_mobile/features/hobbies/clubs/presentation/screens/hobbies_clubs_discovery_screen.dart';

void main() {
  Widget buildScreenTestWrapper({
    required Widget child,
    Size viewport = const Size(390, 844),
  }) {
    return MaterialApp(
      theme: HobbiesTheme.lightTheme,
      home: MediaQuery(
        data: MediaQueryData(size: viewport),
        child: child,
      ),
    );
  }

  group('HobbiesClubsDiscoveryScreen Presentation & Acceptance Tests', () {
    // -------------------------------------------------------------------------
    // 1. Header & Controls
    // -------------------------------------------------------------------------
    testWidgets(
      '1. Renders screen header, back button, create CTA, and search bar',
      (WidgetTester tester) async {
        bool backTapped = false;
        bool createTapped = false;

        await tester.pumpWidget(
          buildScreenTestWrapper(
            child: HobbiesClubsDiscoveryScreen(
              initialDiscoverableClubs: HobbiesClub.samplePreviewClubs,
              initialMyClubs: HobbiesClub.samplePreviewMyClubs,
              onBackTap: () => backTapped = true,
              onCreateClubTap: () => createTapped = true,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Discover clubs'), findsOneWidget);
        expect(
          find.byKey(const Key('hobbies_clubs_back_button')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('hobbies_clubs_create_button')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('hobbies_clubs_search_input')),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const Key('hobbies_clubs_back_button')));
        await tester.pumpAndSettle();
        expect(backTapped, isTrue);

        await tester.tap(find.byKey(const Key('hobbies_clubs_create_button')));
        await tester.pumpAndSettle();
        expect(createTapped, isTrue);
      },
    );

    // -------------------------------------------------------------------------
    // 2. Tab Switching & Counts + Semantics
    // -------------------------------------------------------------------------
    testWidgets(
      '2. Tab selector toggles between Discover Clubs and My Clubs with truthful counts and Semantics',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          buildScreenTestWrapper(
            child: const HobbiesClubsDiscoveryScreen(
              initialDiscoverableClubs: HobbiesClub.samplePreviewClubs,
              initialMyClubs: HobbiesClub.samplePreviewMyClubs,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final discoverSemantics = tester.widget<Semantics>(
          find
              .ancestor(
                of: find.byKey(const Key('hobbies_clubs_tab_discover')),
                matching: find.byType(Semantics),
              )
              .first,
        );
        expect(
          discoverSemantics.properties.label,
          equals('Discover Clubs, 3 clubs'),
        );
        expect(discoverSemantics.properties.selected, isTrue);

        final myClubsSemantics = tester.widget<Semantics>(
          find
              .ancestor(
                of: find.byKey(const Key('hobbies_clubs_tab_my_clubs')),
                matching: find.byType(Semantics),
              )
              .first,
        );
        expect(myClubsSemantics.properties.label, equals('My Clubs, 2 clubs'));
        expect(myClubsSemantics.properties.selected, isFalse);

        // Discover tab active by default
        expect(
          find.byKey(const Key('hobbies_club_card_hobbies_club_01')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('hobbies_club_card_hobbies_my_club_01')),
          findsNothing,
        );

        // Switch to My Clubs tab
        await tester.tap(find.byKey(const Key('hobbies_clubs_tab_my_clubs')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('hobbies_club_card_hobbies_club_01')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('hobbies_club_card_hobbies_my_club_01')),
          findsOneWidget,
        );

        // Switch back to Discover tab
        await tester.tap(find.byKey(const Key('hobbies_clubs_tab_discover')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('hobbies_club_card_hobbies_club_01')),
          findsOneWidget,
        );
      },
    );

    // -------------------------------------------------------------------------
    // 3. Dynamic Search Input
    // -------------------------------------------------------------------------
    testWidgets(
      '3. Search input filters clubs dynamically and clear button resets query',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(800 * 2, 1600 * 2);
        tester.view.devicePixelRatio = 2.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          buildScreenTestWrapper(
            child: const HobbiesClubsDiscoveryScreen(
              initialDiscoverableClubs: HobbiesClub.samplePreviewClubs,
              initialMyClubs: HobbiesClub.samplePreviewMyClubs,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('hobbies_club_card_hobbies_club_01')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('hobbies_club_card_hobbies_club_02')),
          findsOneWidget,
        );

        // Enter search term matching only club 02
        await tester.enterText(
          find.byKey(const Key('hobbies_clubs_search_input')),
          'Highland',
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('hobbies_club_card_hobbies_club_01')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('hobbies_club_card_hobbies_club_02')),
          findsOneWidget,
        );

        // Tap clear search button
        expect(
          find.byKey(const Key('hobbies_clubs_clear_search_button')),
          findsOneWidget,
        );
        await tester.tap(
          find.byKey(const Key('hobbies_clubs_clear_search_button')),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('hobbies_club_card_hobbies_club_01')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('hobbies_club_card_hobbies_club_02')),
          findsOneWidget,
        );
      },
    );

    // -------------------------------------------------------------------------
    // 4. Category Filter Chips
    // -------------------------------------------------------------------------
    testWidgets('4. Category chips filter clubs and can be cleared', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(800 * 2, 1600 * 2);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        buildScreenTestWrapper(
          child: const HobbiesClubsDiscoveryScreen(
            initialDiscoverableClubs: HobbiesClub.samplePreviewClubs,
            initialMyClubs: HobbiesClub.samplePreviewMyClubs,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap Photography category chip
      await tester.tap(
        find.byKey(const Key('hobbies_clubs_category_photography')),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('hobbies_club_card_hobbies_club_01')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('hobbies_club_card_hobbies_club_02')),
        findsNothing,
      );

      // Tap All Categories chip to reset
      await tester.tap(
        find.byKey(const Key('hobbies_clubs_category_all_categories')),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('hobbies_club_card_hobbies_club_01')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('hobbies_club_card_hobbies_club_02')),
        findsOneWidget,
      );
    });

    // -------------------------------------------------------------------------
    // 5. Presentation States: Pending, Loading, Error, Access Denied, Empty
    // -------------------------------------------------------------------------
    testWidgets(
      '5. Unavailable state displays when both lists are unavailable (null)',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          buildScreenTestWrapper(
            child: const HobbiesClubsDiscoveryScreen(
              initialDiscoverableClubs: null,
              initialMyClubs: null,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('hobbies_clubs_pending_state')),
          findsOneWidget,
        );
        expect(find.text('Clubs are unavailable'), findsOneWidget);
        expect(
          find.byKey(const Key('hobbies_clubs_tab_selector')),
          findsNothing,
        );
      },
    );

    testWidgets('6. Loading skeleton renders during loading state', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        buildScreenTestWrapper(
          child: const HobbiesClubsDiscoveryScreen(
            state: HobbiesClubsState.loading,
          ),
        ),
      );
      await tester.pump();

      expect(
        find.byKey(const Key('hobbies_clubs_loading_skeleton')),
        findsOneWidget,
      );
    });

    testWidgets('7. Error state renders message and triggers retry callback', (
      WidgetTester tester,
    ) async {
      bool retryTapped = false;
      await tester.pumpWidget(
        buildScreenTestWrapper(
          child: HobbiesClubsDiscoveryScreen(
            state: HobbiesClubsState.error,
            errorMessage: 'Network timeout',
            onRetry: () => retryTapped = true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('hobbies_clubs_error_banner')),
        findsOneWidget,
      );
      expect(find.text('Network timeout'), findsOneWidget);

      await tester.tap(find.byKey(const Key('hobbies_clubs_retry_button')));
      await tester.pumpAndSettle();
      expect(retryTapped, isTrue);
    });

    testWidgets('8. Access denied state displays restricted notice', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        buildScreenTestWrapper(
          child: const HobbiesClubsDiscoveryScreen(
            state: HobbiesClubsState.accessDenied,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('hobbies_clubs_access_denied')),
        findsOneWidget,
      );
      expect(find.text('Clubs Directory Access Restricted'), findsOneWidget);
    });

    testWidgets(
      '9. Authorized empty state renders when lists are empty ([]) without fabricated counts',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          buildScreenTestWrapper(
            child: const HobbiesClubsDiscoveryScreen(
              initialDiscoverableClubs: <HobbiesClub>[],
              initialMyClubs: <HobbiesClub>[],
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Semantics explicitly state 0 clubs, never renders fabricated 0 pill
        final discoverSemantics = tester.widget<Semantics>(
          find
              .ancestor(
                of: find.byKey(const Key('hobbies_clubs_tab_discover')),
                matching: find.byType(Semantics),
              )
              .first,
        );
        expect(
          discoverSemantics.properties.label,
          equals('Discover Clubs, 0 clubs'),
        );
        expect(find.text('0'), findsNothing);

        // Tab 0: Discover empty state
        expect(
          find.byKey(const Key('hobbies_clubs_empty_state')),
          findsOneWidget,
        );
        expect(find.text('No Clubs Found'), findsOneWidget);

        // Switch to Tab 1: My Clubs empty state
        await tester.tap(find.byKey(const Key('hobbies_clubs_tab_my_clubs')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('hobbies_clubs_my_clubs_empty_state')),
          findsOneWidget,
        );
        expect(find.text('No Clubs Joined Yet'), findsOneWidget);

        // Tap Discover Clubs CTA inside empty state to switch back to Tab 0
        await tester.tap(
          find.byKey(const Key('hobbies_clubs_discover_clubs_button')),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('hobbies_clubs_empty_state')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      '10. Search no-results state renders when search finds no match',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          buildScreenTestWrapper(
            child: const HobbiesClubsDiscoveryScreen(
              initialDiscoverableClubs: HobbiesClub.samplePreviewClubs,
              initialMyClubs: HobbiesClub.samplePreviewMyClubs,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('hobbies_clubs_search_input')),
          'nonexistent query 12345',
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('hobbies_clubs_no_results')),
          findsOneWidget,
        );
      },
    );

    // -------------------------------------------------------------------------
    // 6. Partial Data Integrity & Reactive Withdrawal (D07)
    // -------------------------------------------------------------------------
    testWidgets(
      '11. Discover available with My Clubs unavailable never fabricates zero or empty state (D07)',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          buildScreenTestWrapper(
            child: const HobbiesClubsDiscoveryScreen(
              initialDiscoverableClubs: HobbiesClub.samplePreviewClubs,
              initialMyClubs: null,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Tab 0 shows Discover cards
        expect(
          find.byKey(const Key('hobbies_club_card_hobbies_club_01')),
          findsOneWidget,
        );

        // Tab 1 Semantics indicates unavailable data and hides zero count badge
        final myClubsSemantics = tester.widget<Semantics>(
          find
              .ancestor(
                of: find.byKey(const Key('hobbies_clubs_tab_my_clubs')),
                matching: find.byType(Semantics),
              )
              .first,
        );
        expect(
          myClubsSemantics.properties.label,
          equals('My Clubs, data unavailable'),
        );
        expect(find.text('0'), findsNothing);

        // Switch to My Clubs tab -> renders Service Pending, NOT empty state or search bar
        await tester.tap(find.byKey(const Key('hobbies_clubs_tab_my_clubs')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('hobbies_clubs_my_clubs_unavailable_state')),
          findsOneWidget,
        );
        expect(find.text('My Clubs Service Pending'), findsOneWidget);
        expect(
          find.byKey(const Key('hobbies_clubs_my_clubs_empty_state')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('hobbies_clubs_search_input')),
          findsNothing,
        );
      },
    );

    testWidgets(
      '12. My Clubs available with Discover unavailable never fabricates zero or empty state (D07)',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          buildScreenTestWrapper(
            child: const HobbiesClubsDiscoveryScreen(
              initialDiscoverableClubs: null,
              initialMyClubs: HobbiesClub.samplePreviewMyClubs,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final discoverSemantics = tester.widget<Semantics>(
          find
              .ancestor(
                of: find.byKey(const Key('hobbies_clubs_tab_discover')),
                matching: find.byType(Semantics),
              )
              .first,
        );
        expect(
          discoverSemantics.properties.label,
          equals('Discover Clubs, data unavailable'),
        );
        expect(find.text('0'), findsNothing);

        // Default Tab 0 -> renders Discover Clubs Service Pending, NOT empty state or search bar
        expect(
          find.byKey(const Key('hobbies_clubs_discover_unavailable_state')),
          findsOneWidget,
        );
        expect(find.text('Discover Clubs Service Pending'), findsOneWidget);
        expect(
          find.byKey(const Key('hobbies_clubs_empty_state')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('hobbies_clubs_search_input')),
          findsNothing,
        );

        // Switch to My Clubs tab -> renders My Clubs cards & search bar
        await tester.tap(find.byKey(const Key('hobbies_clubs_tab_my_clubs')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('hobbies_club_card_hobbies_my_club_01')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('hobbies_clubs_search_input')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      '13. Reactive withdrawal of each list immediately purges cards (fail-closed D07)',
      (WidgetTester tester) async {
        List<HobbiesClub>? discoverList = HobbiesClub.samplePreviewClubs;
        List<HobbiesClub>? myClubsList = HobbiesClub.samplePreviewMyClubs;

        await tester.pumpWidget(
          StatefulBuilder(
            builder: (context, setState) {
              return MaterialApp(
                theme: HobbiesTheme.lightTheme,
                home: Scaffold(
                  body: Column(
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          TextButton(
                            key: const Key('withdraw_discover_btn'),
                            onPressed: () =>
                                setState(() => discoverList = null),
                            child: const Text('Withdraw Discover'),
                          ),
                          TextButton(
                            key: const Key('withdraw_my_clubs_btn'),
                            onPressed: () => setState(() => myClubsList = null),
                            child: const Text('Withdraw My Clubs'),
                          ),
                        ],
                      ),
                      Expanded(
                        child: HobbiesClubsDiscoveryScreen(
                          initialDiscoverableClubs: discoverList,
                          initialMyClubs: myClubsList,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('hobbies_club_card_hobbies_club_01')),
          findsOneWidget,
        );

        // Withdraw Discover only -> purges Discover cards, keeps My Clubs tab working
        await tester.tap(find.byKey(const Key('withdraw_discover_btn')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('hobbies_club_card_hobbies_club_01')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('hobbies_clubs_discover_unavailable_state')),
          findsOneWidget,
        );

        // Switch to My Clubs -> still renders cards
        await tester.tap(find.byKey(const Key('hobbies_clubs_tab_my_clubs')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('hobbies_club_card_hobbies_my_club_01')),
          findsOneWidget,
        );

        // Withdraw My Clubs too -> whole screen falls back to Integration Pending
        await tester.tap(find.byKey(const Key('withdraw_my_clubs_btn')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('hobbies_club_card_hobbies_my_club_01')),
          findsNothing,
        );
        expect(
          find.byKey(const Key('hobbies_clubs_pending_state')),
          findsOneWidget,
        );
      },
    );

    // -------------------------------------------------------------------------
    // 7. Action and Card Callbacks
    // -------------------------------------------------------------------------
    testWidgets('14. Card tap and action callback use the club id', (
      WidgetTester tester,
    ) async {
      String? tappedClubId;
      String? actionClubId;

      await tester.pumpWidget(
        buildScreenTestWrapper(
          child: HobbiesClubsDiscoveryScreen(
            initialDiscoverableClubs: HobbiesClub.samplePreviewClubs,
            initialMyClubs: HobbiesClub.samplePreviewMyClubs,
            onClubTap: (id) => tappedClubId = id,
            onClubActionTap: (id) => actionClubId = id,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const Key('hobbies_club_card_hobbies_club_01')),
      );
      await tester.tap(
        find.byKey(const Key('hobbies_club_card_hobbies_club_01')),
      );
      await tester.pumpAndSettle();
      expect(tappedClubId, equals('hobbies_club_01'));

      final action = tester.widget<ElevatedButton>(
        find.byKey(const Key('hobbies_club_action_button_hobbies_club_01')),
      );
      expect(action.onPressed, isNotNull);
      action.onPressed!();
      await tester.pumpAndSettle();
      expect(actionClubId, equals('hobbies_club_01'));
    });

    // -------------------------------------------------------------------------
    // 8. Responsive Viewports with Zero RenderFlex Overflow
    // -------------------------------------------------------------------------
    for (final size in const <Size>[
      Size(320, 568), // Compact viewport (D05 reference)
      Size(390, 844), // Standard viewport
      Size(412, 915), // Large viewport
    ]) {
      testWidgets(
        '15. Viewport ${size.width.toInt()}x${size.height.toInt()} renders populated list without overflow',
        (WidgetTester tester) async {
          tester.view.physicalSize = Size(size.width * 2, size.height * 2);
          tester.view.devicePixelRatio = 2.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          await tester.pumpWidget(
            buildScreenTestWrapper(
              viewport: size,
              child: HobbiesClubsDiscoveryScreen(
                key: ValueKey('clubs_screen_${size.width}_${size.height}'),
                initialDiscoverableClubs: HobbiesClub.samplePreviewClubs,
                initialMyClubs: HobbiesClub.samplePreviewMyClubs,
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(
            find.byKey(const Key('hobbies_club_card_hobbies_club_01')),
            findsOneWidget,
          );
        },
      );

      testWidgets(
        '16. Viewport ${size.width.toInt()}x${size.height.toInt()} empty and partial-unavailable states render without overflow',
        (WidgetTester tester) async {
          tester.view.physicalSize = Size(size.width * 2, size.height * 2);
          tester.view.devicePixelRatio = 2.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          await tester.pumpWidget(
            buildScreenTestWrapper(
              viewport: size,
              child: HobbiesClubsDiscoveryScreen(
                key: ValueKey(
                  'clubs_empty_screen_${size.width}_${size.height}',
                ),
                initialDiscoverableClubs: const <HobbiesClub>[],
                initialMyClubs: const <HobbiesClub>[],
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(
            find.byKey(const Key('hobbies_clubs_empty_state')),
            findsOneWidget,
          );

          await tester.pumpWidget(
            buildScreenTestWrapper(
              viewport: size,
              child: HobbiesClubsDiscoveryScreen(
                key: ValueKey(
                  'clubs_partial_screen_${size.width}_${size.height}',
                ),
                initialDiscoverableClubs: null,
                initialMyClubs: HobbiesClub.samplePreviewMyClubs,
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(
            find.byKey(const Key('hobbies_clubs_discover_unavailable_state')),
            findsOneWidget,
          );
        },
      );
    }
  });
}
