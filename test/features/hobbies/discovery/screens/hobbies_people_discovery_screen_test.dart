import 'package:andril_mobile/features/hobbies/discovery/domain/entities/hobbies_discovery_person.dart';
import 'package:andril_mobile/features/hobbies/discovery/presentation/screens/hobbies_people_discovery_screen.dart';
import 'package:andril_mobile/features/hobbies/presentation/widgets/hobbies_bottom_nav_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('HobbiesPeopleDiscoveryScreen Widget Tests', () {
    const testPeople = [
      HobbiesDiscoveryPerson(
        id: 'creator_01',
        displayName: 'Arjun Perera',
        primaryHobby: 'Photography',
        interests: ['Analog', 'Landscape'],
        city: 'Colombo',
        isVerified: true,
      ),
      HobbiesDiscoveryPerson(
        id: 'creator_02',
        displayName: 'Nivetha Raj',
        primaryHobby: 'Hiking',
        interests: ['Outdoors', 'Camping'],
        city: 'Kandy',
        isVerified: true,
      ),
      HobbiesDiscoveryPerson(
        id: 'creator_03',
        displayName: 'Dilan Silva',
        primaryHobby: 'Pottery',
        interests: ['Ceramics'],
        city: 'Galle',
        isVerified: false,
      ),
    ];

    testWidgets(
      'renders screen title, search input, segment selector, and creators grid',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: HobbiesPeopleDiscoveryScreen(initialPeople: testPeople),
          ),
        );

        expect(find.text('Discover People'), findsOneWidget);
        expect(
          find.text('Find hobby people who share your interests'),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('hobbies_discovery_search_input')),
          findsOneWidget,
        );
        expect(find.text('People'), findsOneWidget);
        expect(find.text('Connections'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(const Key('hobbies_discovery_segment_2')),
            matching: find.text('Clubs & Circles'),
          ),
          findsOneWidget,
        );

        expect(find.text('Arjun Perera'), findsOneWidget);
        expect(find.text('Nivetha Raj'), findsOneWidget);
        expect(find.text('Dilan Silva'), findsOneWidget);
      },
    );

    testWidgets('search query filters creators list dynamically', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: HobbiesPeopleDiscoveryScreen(initialPeople: testPeople),
        ),
      );

      // Search for Kandy (Nivetha)
      await tester.enterText(
        find.byKey(const Key('hobbies_discovery_search_input')),
        'Kandy',
      );
      await tester.pumpAndSettle();

      expect(find.text('Nivetha Raj'), findsOneWidget);
      expect(find.text('Arjun Perera'), findsNothing);
      expect(find.text('Dilan Silva'), findsNothing);

      // Clear search
      await tester.tap(
        find.byKey(const Key('hobbies_discovery_search_clear_button')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Arjun Perera'), findsOneWidget);
      expect(find.text('Nivetha Raj'), findsOneWidget);
      expect(find.text('Dilan Silva'), findsOneWidget);
    });

    testWidgets(
      'displays empty state when search finds no matches, and reset button clears',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: HobbiesPeopleDiscoveryScreen(initialPeople: testPeople),
          ),
        );

        await tester.enterText(
          find.byKey(const Key('hobbies_discovery_search_input')),
          'NonExistentNameXYZ',
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('hobbies_discovery_empty_state')),
          findsOneWidget,
        );
        expect(find.text('No Creators Found'), findsOneWidget);

        // Tap Reset All Filters button
        await tester.tap(
          find.byKey(const Key('hobbies_discovery_clear_filters_btn')),
        );
        await tester.pumpAndSettle();

        expect(find.text('Arjun Perera'), findsOneWidget);
        expect(
          find.byKey(const Key('hobbies_discovery_empty_state')),
          findsNothing,
        );
      },
    );

    testWidgets('renders loading skeleton when isLoading is true', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: HobbiesPeopleDiscoveryScreen(
            initialPeople: testPeople,
            isLoading: true,
          ),
        ),
      );

      expect(
        find.byKey(const Key('hobbies_discovery_loading_skeleton')),
        findsOneWidget,
      );
      expect(find.text('Arjun Perera'), findsNothing);
    });

    testWidgets(
      'renders error banner and retry button when errorMessage is present',
      (WidgetTester tester) async {
        bool retried = false;

        await tester.pumpWidget(
          MaterialApp(
            home: HobbiesPeopleDiscoveryScreen(
              initialPeople: testPeople,
              errorMessage: 'Unable to load creators at this time',
              onRetry: () => retried = true,
            ),
          ),
        );

        expect(
          find.text('Unable to load creators at this time'),
          findsOneWidget,
        );
        expect(find.text('Retry'), findsOneWidget);

        await tester.tap(find.text('Retry'));
        await tester.pump();
        expect(retried, isTrue);
      },
    );

    testWidgets('invokes onBackTap when back button is pressed', (
      WidgetTester tester,
    ) async {
      bool backPressed = false;

      await tester.pumpWidget(
        MaterialApp(
          home: HobbiesPeopleDiscoveryScreen(
            initialPeople: testPeople,
            onBackTap: () => backPressed = true,
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('hobbies_discovery_back_button')));
      await tester.pump();
      expect(backPressed, isTrue);
    });

    testWidgets(
      'invokes onPersonTap and onConnectTap callbacks without fabricating pending state',
      (WidgetTester tester) async {
        String? tappedPersonId;
        String? connectedPersonId;

        await tester.pumpWidget(
          MaterialApp(
            home: HobbiesPeopleDiscoveryScreen(
              initialPeople: testPeople,
              onPersonTap: (id) => tappedPersonId = id,
              onConnectTap: (id) => connectedPersonId = id,
            ),
          ),
        );

        // Tap card
        await tester.tap(
          find.byKey(const Key('hobbies_person_card_creator_01')),
        );
        await tester.pump();
        expect(tappedPersonId, equals('creator_01'));

        // Tap connect button
        await tester.tap(
          find.byKey(const Key('hobbies_person_connect_btn_creator_01')),
        );
        await tester.pump();
        expect(connectedPersonId, equals('creator_01'));
        // D02 integrity: button tap alone does not fabricate pending or connected state
        expect(find.text('Pending'), findsNothing);
        expect(find.text('Connect'), findsNWidgets(3));
      },
    );

    testWidgets(
      'default screen without trusted data displays truthful integration-pending state without mock profiles',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          const MaterialApp(home: HobbiesPeopleDiscoveryScreen()),
        );

        // D01 integrity: normal route without trusted data displays no mock profiles
        expect(find.text('People discovery unavailable'), findsOneWidget);
        expect(
          find.text(
            'Authorized creator profiles are not currently available. Please check back later.',
          ),
          findsOneWidget,
        );
        expect(find.text('Arjun Perera'), findsNothing);
        expect(find.text('Nivetha Raj'), findsNothing);
        expect(find.text('Dilan Silva'), findsNothing);
        expect(find.byKey(const Key('hobbies_discovery_grid')), findsNothing);
      },
    );

    testWidgets(
      'withdrawing initialPeople removes displayed creator cards immediately',
      (WidgetTester tester) async {
        List<HobbiesDiscoveryPerson>? dynamicPeople = testPeople;

        await tester.pumpWidget(
          StatefulBuilder(
            builder: (context, setState) {
              return MaterialApp(
                home: Scaffold(
                  body: Column(
                    children: [
                      TextButton(
                        key: const Key('withdraw_data_btn'),
                        onPressed: () => setState(() => dynamicPeople = null),
                        child: const Text('Withdraw Data'),
                      ),
                      Expanded(
                        child: HobbiesPeopleDiscoveryScreen(
                          initialPeople: dynamicPeople,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );

        expect(find.text('Arjun Perera'), findsOneWidget);

        // Withdraw data
        await tester.tap(find.byKey(const Key('withdraw_data_btn')));
        await tester.pumpAndSettle();

        // D01 integrity: when data source is withdrawn, creator cards cannot remain displayed
        expect(find.text('Arjun Perera'), findsNothing);
        expect(find.text('People discovery unavailable'), findsOneWidget);
      },
    );

    testWidgets(
      'renders cleanly without overflow across 320dp, 390dp, and 412dp viewports',
      (WidgetTester tester) async {
        final viewports = [
          const Size(320, 568),
          const Size(390, 844),
          const Size(412, 915),
        ];

        for (final size in viewports) {
          tester.view.physicalSize = Size(size.width * 2, size.height * 2);
          tester.view.devicePixelRatio = 2.0;

          await tester.pumpWidget(
            const MaterialApp(
              home: HobbiesPeopleDiscoveryScreen(initialPeople: testPeople),
            ),
          );
          await tester.pumpAndSettle();

          expect(
            tester.takeException(),
            isNull,
            reason: 'Failed at ${size.width}x${size.height}',
          );
          expect(find.text('Discover People'), findsOneWidget);
        }

        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      },
    );

    testWidgets(
      'renders bottom navigation bar with Explore selected and invokes onTabSelected',
      (WidgetTester tester) async {
        HobbiesNavTab? selectedTab;

        await tester.pumpWidget(
          MaterialApp(
            home: HobbiesPeopleDiscoveryScreen(
              initialPeople: testPeople,
              onTabSelected: (tab) => selectedTab = tab,
            ),
          ),
        );

        expect(find.byType(HobbiesBottomNavBar), findsOneWidget);

        final Semantics exploreTab = tester.widget<Semantics>(
          find.byKey(HobbiesNavTab.explore.key),
        );
        expect(exploreTab.properties.selected, isTrue);

        final Semantics homeTab = tester.widget<Semantics>(
          find.byKey(HobbiesNavTab.home.key),
        );
        expect(homeTab.properties.selected, isFalse);
        expect(homeTab.properties.enabled, isTrue);

        await tester.tap(find.byKey(HobbiesNavTab.home.key));
        await tester.pumpAndSettle();

        expect(selectedTab, equals(HobbiesNavTab.home));
      },
    );

    testWidgets('tapping Connections segment tab invokes onConnectionsTap', (
      WidgetTester tester,
    ) async {
      bool connectionsTapped = false;

      await tester.pumpWidget(
        MaterialApp(
          home: HobbiesPeopleDiscoveryScreen(
            initialPeople: testPeople,
            onConnectionsTap: () => connectionsTapped = true,
          ),
        ),
      );

      final segmentConnections = find.byKey(
        const Key('hobbies_discovery_segment_1'),
      );
      expect(segmentConnections, findsOneWidget);

      await tester.tap(segmentConnections);
      await tester.pumpAndSettle();

      expect(connectionsTapped, isTrue);
    });
  });
}
