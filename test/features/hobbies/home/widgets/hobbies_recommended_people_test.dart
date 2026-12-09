import 'dart:math' as math;

import 'package:andril_mobile/app/themes/hobbies/hobbies_colors.dart';
import 'package:andril_mobile/app/themes/hobbies/hobbies_theme.dart';
import 'package:andril_mobile/features/hobbies/home/widgets/hobbies_recommended_people.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Calculates the WCAG 2.1 relative luminance of a [Color].
double _relativeLuminance(Color color) {
  double channelLuminance(int channelValue) {
    final double sRGB = channelValue / 255.0;
    return sRGB <= 0.04045
        ? sRGB / 12.92
        : math.pow((sRGB + 0.055) / 1.055, 2.4).toDouble();
  }

  final double r = channelLuminance((color.r * 255).round());
  final double g = channelLuminance((color.g * 255).round());
  final double b = channelLuminance((color.b * 255).round());

  return 0.2126 * r + 0.7152 * g + 0.0722 * b;
}

/// Calculates the contrast ratio between two [Color] instances according to WCAG 2.1.
double _contrastRatio(Color c1, Color c2) {
  final double lum1 = _relativeLuminance(c1);
  final double lum2 = _relativeLuminance(c2);
  final double lighter = math.max(lum1, lum2);
  final double darker = math.min(lum1, lum2);
  return (lighter + 0.05) / (darker + 0.05);
}

Widget _buildPeopleTestWrapper({
  required Widget child,
  double width = 390.0,
  double height = 400.0,
  double textScale = 1.0,
}) {
  return MaterialApp(
    theme: HobbiesTheme.lightTheme,
    home: Scaffold(
      backgroundColor: HobbiesColors.background,
      body: Center(
        child: SizedBox(
          width: width,
          height: height,
          child: MediaQuery(
            data: MediaQueryData(
              size: Size(width, height),
              textScaler: TextScaler.linear(textScale),
            ),
            child: SingleChildScrollView(
              child: Padding(padding: const EdgeInsets.all(16.0), child: child),
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  group('HobbiesRecommendedPeople Section Component Tests (M3-CP-03B-05)', () {
    const List<HobbiesRecommendedPerson> testPeople =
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
            displayName: 'Maya Patel',
            primaryHobby: 'Chess',
          ),
        ];

    // 1. Correct section heading
    testWidgets('1. Displays "Recommended hobby people" section heading', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _buildPeopleTestWrapper(child: const HobbiesRecommendedPeople()),
      );

      expect(find.text('Recommended hobby people'), findsOneWidget);
    });

    // 2. Unavailable default state
    testWidgets('2. Default state displays "Recommendations Unavailable"', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _buildPeopleTestWrapper(child: const HobbiesRecommendedPeople()),
      );

      expect(
        find.byKey(const Key('hobbies_recommended_people_unavailable')),
        findsOneWidget,
      );
      expect(find.text('Recommendations Unavailable'), findsOneWidget);
    });

    // 3. Loading state without profile data
    testWidgets(
      '3. Loading state displays non-identifiable skeleton without profile text',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          _buildPeopleTestWrapper(
            child: const HobbiesRecommendedPeople(
              state: HobbiesRecommendedState.loading,
            ),
          ),
        );

        expect(
          find.byKey(const Key('hobbies_recommended_people_loading')),
          findsOneWidget,
        );
        expect(find.text('Aarav Chen'), findsNothing);
        expect(find.text('Photography'), findsNothing);
      },
    );

    // 4. Empty result state
    testWidgets('4. Empty state displays "No New Recommendations"', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _buildPeopleTestWrapper(
          child: const HobbiesRecommendedPeople(
            state: HobbiesRecommendedState.empty,
            people: <HobbiesRecommendedPerson>[],
          ),
        ),
      );

      expect(
        find.byKey(const Key('hobbies_recommended_people_empty')),
        findsOneWidget,
      );
      expect(find.text('No New Recommendations'), findsOneWidget);
    });

    // 5. Error state
    testWidgets(
      '5. Error state displays error heading and generic safe message',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          _buildPeopleTestWrapper(
            child: const HobbiesRecommendedPeople(
              state: HobbiesRecommendedState.error,
              errorMessage: 'Network connection lost.',
            ),
          ),
        );

        expect(
          find.byKey(const Key('hobbies_recommended_people_error')),
          findsOneWidget,
        );
        expect(find.text('Unable to Load Recommendations'), findsOneWidget);
        expect(
          find.text(
            'A temporary issue occurred while loading recommendations. Please try again.',
          ),
          findsOneWidget,
        );
        expect(find.text('Network connection lost.'), findsNothing);
      },
    );

    // 6. Access-denied state
    testWidgets(
      '6. Access denied state displays restricted privacy messaging',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          _buildPeopleTestWrapper(
            child: const HobbiesRecommendedPeople(
              state: HobbiesRecommendedState.accessDenied,
            ),
          ),
        );

        expect(
          find.byKey(const Key('hobbies_recommended_people_access_denied')),
          findsOneWidget,
        );
        expect(find.text('Discovery Access Restricted'), findsOneWidget);
      },
    );

    // 7. Ready state using test-only profile fixtures
    testWidgets(
      '7. Ready state renders horizontal scroll view of person cards',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          _buildPeopleTestWrapper(
            child: const HobbiesRecommendedPeople(
              state: HobbiesRecommendedState.ready,
              people: testPeople,
            ),
          ),
        );

        final Finder scrollViewFinder = find.byKey(
          const Key('hobbies_recommended_people_scroll_view'),
        );
        expect(scrollViewFinder, findsOneWidget);

        final SingleChildScrollView scrollView = tester
            .widget<SingleChildScrollView>(scrollViewFinder);
        expect(scrollView.scrollDirection, equals(Axis.horizontal));

        expect(
          find.byKey(const Key('hobbies_recommended_person_card_usr_001')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('hobbies_recommended_person_card_usr_002')),
          findsOneWidget,
        );
      },
    );

    // 8. Supplied names and hobby interests render correctly
    testWidgets(
      '8. Supplied names and primary hobbies render correctly without location disclosure',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          _buildPeopleTestWrapper(
            child: const HobbiesRecommendedPeople(
              state: HobbiesRecommendedState.ready,
              people: testPeople,
            ),
          ),
        );

        expect(find.text('Aarav Chen'), findsOneWidget);
        expect(find.text('Photography'), findsOneWidget);
        expect(find.text('Elena Rostova'), findsOneWidget);
        expect(find.text('Hiking'), findsOneWidget);

        // Verify ZERO location disclosures
        expect(find.text('Chennai'), findsNothing);
        expect(find.text('Bengaluru'), findsNothing);
        expect(find.textContaining('km', findRichText: true), findsNothing);
        expect(find.textContaining('miles', findRichText: true), findsNothing);
      },
    );

    // 9. No fabricated default recommendations
    testWidgets(
      '9. Missing recommendation read is unavailable; confirmed empty stays empty',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          _buildPeopleTestWrapper(
            child: const HobbiesRecommendedPeople(
              state: HobbiesRecommendedState.ready,
              people: null,
            ),
          ),
        );

        expect(
          find.byKey(const Key('hobbies_recommended_people_unavailable')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('hobbies_recommended_people_scroll_view')),
          findsNothing,
        );
        await tester.pumpWidget(
          _buildPeopleTestWrapper(
            child: const HobbiesRecommendedPeople(
              state: HobbiesRecommendedState.ready,
              people: <HobbiesRecommendedPerson>[],
            ),
          ),
        );
        expect(
          find.byKey(const Key('hobbies_recommended_people_empty')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('hobbies_recommended_people_scroll_view')),
          findsNothing,
        );
      },
    );

    // 10. See all callback invokes exactly once
    testWidgets('10. Activating "See all" invokes onSeeAllTap exactly once', (
      WidgetTester tester,
    ) async {
      int seeAllCount = 0;

      await tester.pumpWidget(
        _buildPeopleTestWrapper(
          child: HobbiesRecommendedPeople(
            state: HobbiesRecommendedState.ready,
            people: testPeople,
            onSeeAllTap: () => seeAllCount++,
          ),
        ),
      );

      await tester.tap(
        find.byKey(const Key('hobbies_recommended_people_see_all')),
      );
      await tester.pumpAndSettle();

      expect(seeAllCount, equals(1));
    });

    // 11. Person callback receives the correct opaque profile identifier
    testWidgets(
      '11. Activating a person card invokes onPersonTap with exact ID',
      (WidgetTester tester) async {
        String? tappedId;

        await tester.pumpWidget(
          _buildPeopleTestWrapper(
            child: HobbiesRecommendedPeople(
              state: HobbiesRecommendedState.ready,
              people: testPeople,
              onPersonTap: (String id) => tappedId = id,
            ),
          ),
        );

        await tester.tap(
          find.byKey(const Key('hobbies_recommended_person_card_usr_002')),
        );
        await tester.pumpAndSettle();

        expect(tappedId, equals('usr_002'));
      },
    );

    // 12. Retry callback invokes exactly once in error state
    testWidgets(
      '12. Activating retry button in error state invokes onRetry exactly once',
      (WidgetTester tester) async {
        int retryCount = 0;

        await tester.pumpWidget(
          _buildPeopleTestWrapper(
            child: HobbiesRecommendedPeople(
              state: HobbiesRecommendedState.error,
              onRetry: () => retryCount++,
            ),
          ),
        );

        await tester.tap(
          find.byKey(const Key('hobbies_recommended_people_retry_btn')),
        );
        await tester.pumpAndSettle();

        expect(retryCount, equals(1));
      },
    );

    // 13. Missing callbacks remain non-interactive without throwing
    testWidgets(
      '13. Missing callbacks render disabled/non-interactive without crashing',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          _buildPeopleTestWrapper(
            child: const HobbiesRecommendedPeople(
              state: HobbiesRecommendedState.ready,
              people: testPeople,
              onPersonTap: null,
              onSeeAllTap: null,
            ),
          ),
        );

        expect(tester.takeException(), isNull);
        await tester.tap(
          find.byKey(const Key('hobbies_recommended_person_card_usr_001')),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );

    // 14. Transition from ready to access denied removes previous profile information
    testWidgets(
      '14. Transition from ready to accessDenied removes all person cards',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          _buildPeopleTestWrapper(
            child: const HobbiesRecommendedPeople(
              state: HobbiesRecommendedState.ready,
              people: testPeople,
            ),
          ),
        );
        expect(find.text('Aarav Chen'), findsOneWidget);

        await tester.pumpWidget(
          _buildPeopleTestWrapper(
            child: const HobbiesRecommendedPeople(
              state: HobbiesRecommendedState.accessDenied,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Aarav Chen'), findsNothing);
        expect(
          find.byKey(const Key('hobbies_recommended_people_access_denied')),
          findsOneWidget,
        );
      },
    );

    // 15. Transition from ready to loading removes previous profile information
    testWidgets(
      '15. Transition from ready to loading removes previous profile information',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          _buildPeopleTestWrapper(
            child: const HobbiesRecommendedPeople(
              state: HobbiesRecommendedState.ready,
              people: testPeople,
            ),
          ),
        );
        expect(find.text('Elena Rostova'), findsOneWidget);

        await tester.pumpWidget(
          _buildPeopleTestWrapper(
            child: const HobbiesRecommendedPeople(
              state: HobbiesRecommendedState.loading,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Elena Rostova'), findsNothing);
        expect(
          find.byKey(const Key('hobbies_recommended_people_loading')),
          findsOneWidget,
        );
      },
    );

    // 16. Transition from ready to error removes previous profile information
    testWidgets(
      '16. Transition from ready to error removes previous profile information',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          _buildPeopleTestWrapper(
            child: const HobbiesRecommendedPeople(
              state: HobbiesRecommendedState.ready,
              people: testPeople,
            ),
          ),
        );
        expect(find.text('Aarav Chen'), findsOneWidget);

        await tester.pumpWidget(
          _buildPeopleTestWrapper(
            child: const HobbiesRecommendedPeople(
              state: HobbiesRecommendedState.error,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Aarav Chen'), findsNothing);
        expect(
          find.byKey(const Key('hobbies_recommended_people_error')),
          findsOneWidget,
        );
      },
    );

    // 17. Replacing supplied recommendations removes old profile information
    testWidgets('17. Updating people list cleanly replaces old profiles', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        _buildPeopleTestWrapper(
          child: const HobbiesRecommendedPeople(
            state: HobbiesRecommendedState.ready,
            people: testPeople,
          ),
        ),
      );
      expect(find.text('Aarav Chen'), findsOneWidget);

      const List<HobbiesRecommendedPerson> newPeople =
          <HobbiesRecommendedPerson>[
            HobbiesRecommendedPerson(
              id: 'usr_999',
              displayName: 'Vikram Joshi',
              primaryHobby: 'Gardening',
            ),
          ];

      await tester.pumpWidget(
        _buildPeopleTestWrapper(
          child: const HobbiesRecommendedPeople(
            state: HobbiesRecommendedState.ready,
            people: newPeople,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Aarav Chen'), findsNothing);
      expect(find.text('Vikram Joshi'), findsOneWidget);
      expect(find.text('Gardening'), findsOneWidget);
    });

    // 18. Long display names and interests remain readable
    testWidgets(
      '18. Long display names and hobby labels wrap naturally and remain readable',
      (WidgetTester tester) async {
        const List<HobbiesRecommendedPerson> longPeople =
            <HobbiesRecommendedPerson>[
              HobbiesRecommendedPerson(
                id: 'usr_long',
                displayName: 'Ananthanarayanaswamy Subramanian',
                primaryHobby: 'Classical Carnatic Violin Performance',
              ),
            ];

        await tester.pumpWidget(
          _buildPeopleTestWrapper(
            width: 300.0,
            child: const HobbiesRecommendedPeople(
              state: HobbiesRecommendedState.ready,
              people: longPeople,
            ),
          ),
        );

        expect(tester.takeException(), isNull);
        expect(find.text('Ananthanarayanaswamy Subramanian'), findsOneWidget);
        expect(
          find.text('Classical Carnatic Violin Performance'),
          findsOneWidget,
        );

        // Verify that card contains the text without vertical or horizontal bounds clipping
        final Finder cardFinder = find.byKey(
          const Key('hobbies_recommended_person_card_usr_long'),
        );
        final Finder nameFinder = find.text('Ananthanarayanaswamy Subramanian');
        final Rect cardRect = tester.getRect(cardFinder);
        final Rect nameRect = tester.getRect(nameFinder);

        expect(nameRect.left, greaterThanOrEqualTo(cardRect.left - 0.1));
        expect(nameRect.right, lessThanOrEqualTo(cardRect.right + 0.1));
      },
    );

    // 19. Actual rendered text contrast meets WCAG AA (>= 4.5:1)
    testWidgets(
      '19. Actual rendered text contrast meets WCAG AA on cards and badges',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          _buildPeopleTestWrapper(
            child: const HobbiesRecommendedPeople(
              state: HobbiesRecommendedState.ready,
              people: testPeople,
            ),
          ),
        );

        // Section Heading contrast on background
        final Text headingText = tester.widget<Text>(
          find.byKey(const Key('hobbies_recommended_people_heading')),
        );
        final Color headingColor = headingText.style!.color!;
        expect(
          _contrastRatio(headingColor, HobbiesColors.background),
          greaterThanOrEqualTo(4.5),
        );

        // Person Name contrast on white card
        final Text nameText = tester.widget<Text>(find.text('Aarav Chen'));
        final Color nameColor = nameText.style!.color!;
        expect(
          _contrastRatio(nameColor, Colors.white),
          greaterThanOrEqualTo(4.5),
        );

        // Hobby Tag text contrast on #F0FDF4 pill
        final Text hobbyText = tester.widget<Text>(find.text('Photography'));
        final Color hobbyColor = hobbyText.style!.color!;
        expect(
          _contrastRatio(hobbyColor, const Color(0xFFF0FDF4)),
          greaterThanOrEqualTo(4.5),
        );
      },
    );

    // 20. Accessible labels and minimum touch targets
    testWidgets(
      '20. Person cards and see-all button satisfy minimum 48dp touch targets',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          _buildPeopleTestWrapper(
            child: HobbiesRecommendedPeople(
              state: HobbiesRecommendedState.ready,
              people: testPeople,
              onSeeAllTap: () {},
              onPersonTap: (String id) {},
            ),
          ),
        );

        final Size seeAllSize = tester.getSize(
          find.byKey(const Key('hobbies_recommended_people_see_all')),
        );
        expect(seeAllSize.height, greaterThanOrEqualTo(48.0));
        expect(seeAllSize.width, greaterThanOrEqualTo(48.0));

        final Size cardSize = tester.getSize(
          find.byKey(const Key('hobbies_recommended_person_card_usr_001')),
        );
        expect(cardSize.height, greaterThanOrEqualTo(48.0));
        expect(cardSize.width, greaterThanOrEqualTo(48.0));
      },
    );

    // 21. Responsive matrix across all nine width/text-scale combinations
    testWidgets(
      '21. Multi-viewport and multi-text-scale regression matrix guarantees zero overflow',
      (WidgetTester tester) async {
        final List<double> viewports = <double>[300.0, 360.0, 412.0];
        final List<double> scales = <double>[1.0, 1.5, 2.0];

        for (final double width in viewports) {
          for (final double scale in scales) {
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pumpAndSettle();

            await tester.pumpWidget(
              _buildPeopleTestWrapper(
                width: width,
                height: 500.0,
                textScale: scale,
                child: HobbiesRecommendedPeople(
                  key: ValueKey<String>('rec_people_${width}_$scale'),
                  state: HobbiesRecommendedState.ready,
                  people: testPeople,
                ),
              ),
            );
            await tester.pumpAndSettle();

            expect(
              tester.takeException(),
              isNull,
              reason:
                  'Overflow in HobbiesRecommendedPeople at width $width, scale $scale',
            );
            expect(find.text('Recommended hobby people'), findsOneWidget);
            expect(find.text('Aarav Chen'), findsOneWidget);
          }
        }
      },
    );

    // 22. No unrelated module identities, romantic matching or retired event actions
    testWidgets(
      '22. No romantic matching, Dating modules, or retired event actions appear',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          _buildPeopleTestWrapper(
            child: const HobbiesRecommendedPeople(
              state: HobbiesRecommendedState.ready,
              people: testPeople,
            ),
          ),
        );

        expect(find.textContaining('Match', findRichText: true), findsNothing);
        expect(find.textContaining('Dating', findRichText: true), findsNothing);
        expect(find.textContaining('Event', findRichText: true), findsNothing);
        expect(
          find.textContaining('Compatib', findRichText: true),
          findsNothing,
        );
      },
    );

    // 23. Transition from ready to unavailable removes all previous profile information
    testWidgets(
      '23. Transition from ready to unavailable immediately purges person cards',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          _buildPeopleTestWrapper(
            child: const HobbiesRecommendedPeople(
              state: HobbiesRecommendedState.ready,
              people: testPeople,
            ),
          ),
        );
        expect(find.text('Aarav Chen'), findsOneWidget);

        await tester.pumpWidget(
          _buildPeopleTestWrapper(
            child: const HobbiesRecommendedPeople(
              state: HobbiesRecommendedState.unavailable,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Aarav Chen'), findsNothing);
        expect(
          find.byKey(const Key('hobbies_recommended_people_unavailable')),
          findsOneWidget,
        );
      },
    );

    // 24. Transition from ready to empty removes all previous profile information
    testWidgets(
      '24. Transition from ready to empty immediately purges person cards',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          _buildPeopleTestWrapper(
            child: const HobbiesRecommendedPeople(
              state: HobbiesRecommendedState.ready,
              people: testPeople,
            ),
          ),
        );
        expect(find.text('Aarav Chen'), findsOneWidget);

        await tester.pumpWidget(
          _buildPeopleTestWrapper(
            child: const HobbiesRecommendedPeople(
              state: HobbiesRecommendedState.empty,
              people: <HobbiesRecommendedPerson>[],
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Aarav Chen'), findsNothing);
        expect(
          find.byKey(const Key('hobbies_recommended_people_empty')),
          findsOneWidget,
        );
      },
    );

    // 25. AccessDenied state disables all discovery actions
    testWidgets(
      '25. AccessDenied state disables "See all" action without triggering navigation',
      (WidgetTester tester) async {
        int seeAllCount = 0;

        await tester.pumpWidget(
          _buildPeopleTestWrapper(
            child: HobbiesRecommendedPeople(
              state: HobbiesRecommendedState.accessDenied,
              onSeeAllTap: () => seeAllCount++,
            ),
          ),
        );

        await tester.tap(
          find.byKey(const Key('hobbies_recommended_people_see_all')),
        );
        await tester.pumpAndSettle();

        expect(seeAllCount, equals(0));
      },
    );
  });
}
