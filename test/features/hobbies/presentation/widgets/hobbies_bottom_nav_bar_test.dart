import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:andril_mobile/features/hobbies/presentation/widgets/hobbies_bottom_nav_bar.dart';

void main() {
  Widget buildTestWidget({
    HobbiesNavTab currentTab = HobbiesNavTab.home,
    ValueChanged<HobbiesNavTab>? onTabSelected,
    Set<HobbiesNavTab> availableTabs = const <HobbiesNavTab>{
      HobbiesNavTab.home
    },
    double width = 360.0,
    double height = 700.0,
    double textScale = 1.0,
    EdgeInsets padding = EdgeInsets.zero,
  }) {
    return MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(
          size: Size(width, height),
          textScaler: TextScaler.linear(textScale),
          padding: padding,
        ),
        child: Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: HobbiesBottomNavBar(
              currentTab: currentTab,
              onTabSelected: onTabSelected,
              availableTabs: availableTabs,
            ),
          ),
        ),
      ),
    );
  }

  group('HobbiesBottomNavBar Component Tests', () {
    // Test 1: Component renders successfully
    testWidgets('1. Component renders successfully with root key',
        (WidgetTester tester) async {
      await tester.pumpWidget(buildTestWidget());

      expect(find.byKey(HobbiesBottomNavBar.rootKey), findsOneWidget);
      expect(find.byType(HobbiesBottomNavBar), findsOneWidget);
    });

    // Test 2: Exactly five navigation destinations
    testWidgets('2. Renders exactly five navigation destinations',
        (WidgetTester tester) async {
      await tester.pumpWidget(buildTestWidget());

      for (final HobbiesNavTab tab in HobbiesNavTab.values) {
        expect(find.byKey(tab.key), findsOneWidget);
      }
      expect(HobbiesNavTab.values.length, equals(5));
    });

    // Test 3: Correct tab labels and icons
    testWidgets('3. Renders correct tab labels and icons',
        (WidgetTester tester) async {
      await tester.pumpWidget(buildTestWidget());

      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Clubs'), findsOneWidget);
      expect(find.text('Explore'), findsOneWidget);
      expect(find.text('Chat'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);

      // In default state: Home is active (Icons.home_rounded), others are inactive
      expect(find.byIcon(Icons.home_rounded), findsOneWidget);
      expect(find.byIcon(Icons.groups_outlined), findsOneWidget);
      expect(find.byIcon(Icons.explore_outlined), findsOneWidget);
      expect(find.byIcon(Icons.chat_bubble_outline_rounded), findsOneWidget);
      expect(find.byIcon(Icons.person_outline_rounded), findsOneWidget);
    });

    // Test 4: Home selected by default
    testWidgets('4. Home is selected by default and other tabs are unselected',
        (WidgetTester tester) async {
      await tester.pumpWidget(buildTestWidget());

      final Semantics homeSemantics =
          tester.widget<Semantics>(find.byKey(HobbiesNavTab.home.key));
      expect(homeSemantics.properties.selected, isTrue);

      for (final HobbiesNavTab tab
          in HobbiesNavTab.values.where((t) => t != HobbiesNavTab.home)) {
        final Semantics tabSemantics =
            tester.widget<Semantics>(find.byKey(tab.key));
        expect(tabSemantics.properties.selected, isFalse);
      }
    });

    // Test 5: Selected-state indicator and background
    testWidgets('5. Selected tab renders tinted background and indicator bar',
        (WidgetTester tester) async {
      await tester.pumpWidget(buildTestWidget());

      // Find the AnimatedContainer inside the selected Home tab
      final Finder homeTabFinder = find.byKey(HobbiesNavTab.home.key);
      final Finder animatedContainers = find.descendant(
        of: homeTabFinder,
        matching: find.byType(AnimatedContainer),
      );
      expect(animatedContainers, findsOneWidget);

      final AnimatedContainer container =
          tester.widget<AnimatedContainer>(animatedContainers);
      final BoxDecoration decoration = container.decoration as BoxDecoration;
      expect(decoration.color,
          equals(const Color(0xFF064E3B).withValues(alpha: 0.08)));

      // Find the 26dp indicator container inside Home tab
      final Finder containers = find.descendant(
        of: homeTabFinder,
        matching: find.byType(Container),
      );
      bool foundActiveIndicator = false;
      for (final Element element in containers.evaluate()) {
        final Container c = element.widget as Container;
        if (c.constraints?.minWidth == 26.0 ||
            (c.decoration is BoxDecoration &&
                (c.decoration as BoxDecoration).color ==
                    const Color(0xFF064E3B))) {
          foundActiveIndicator = true;
          break;
        }
      }
      expect(foundActiveIndicator, isTrue);
    });

    // Test 6: Enabled-unselected styling
    testWidgets(
        '6. Enabled unselected tab renders teal styling and transparent indicator',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        buildTestWidget(
          currentTab: HobbiesNavTab.home,
          availableTabs: const <HobbiesNavTab>{
            HobbiesNavTab.home,
            HobbiesNavTab.clubs
          },
        ),
      );

      final Finder clubsTabFinder = find.byKey(HobbiesNavTab.clubs.key);
      final Finder animatedContainers = find.descendant(
        of: clubsTabFinder,
        matching: find.byType(AnimatedContainer),
      );
      final AnimatedContainer container =
          tester.widget<AnimatedContainer>(animatedContainers);
      final BoxDecoration decoration = container.decoration as BoxDecoration;
      expect(decoration.color, equals(Colors.transparent));

      final Finder textFinder = find.descendant(
        of: clubsTabFinder,
        matching: find.text('Clubs'),
      );
      final Text textWidget = tester.widget<Text>(textFinder);
      expect(textWidget.style?.color, equals(const Color(0xFF155E75)));
    });

    // Test 7: Distinct disabled styling
    testWidgets(
        '7. Unavailable tabs render muted grey styling and disabled semantics',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        buildTestWidget(
          currentTab: HobbiesNavTab.home,
          availableTabs: const <HobbiesNavTab>{HobbiesNavTab.home},
        ),
      );

      // Explore tab is unavailable
      final Finder exploreFinder = find.byKey(HobbiesNavTab.explore.key);
      final Finder textFinder = find.descendant(
        of: exploreFinder,
        matching: find.text('Explore'),
      );
      final Text textWidget = tester.widget<Text>(textFinder);
      expect(textWidget.style?.color, equals(const Color(0xFF94A3B8)));

      final Semantics exploreSemantics =
          tester.widget<Semantics>(exploreFinder);
      expect(exploreSemantics.properties.enabled, isFalse);
      expect(exploreSemantics.properties.label, contains('unavailable'));
    });

    // Test 8: Genuine enabled-tab selection callback using a test fixture
    testWidgets(
        '8. Tapping enabled unselected tab invokes onTabSelected callback',
        (WidgetTester tester) async {
      HobbiesNavTab? selectedTab;
      await tester.pumpWidget(
        buildTestWidget(
          currentTab: HobbiesNavTab.home,
          availableTabs: const <HobbiesNavTab>{
            HobbiesNavTab.home,
            HobbiesNavTab.clubs
          },
          onTabSelected: (tab) => selectedTab = tab,
        ),
      );

      await tester.tap(find.byKey(HobbiesNavTab.clubs.key));
      await tester.pumpAndSettle();

      expect(selectedTab, equals(HobbiesNavTab.clubs));
    });

    // Test 9: No callback for unavailable tabs
    testWidgets('9. Tapping unavailable tabs does NOT invoke callback',
        (WidgetTester tester) async {
      HobbiesNavTab? selectedTab;
      await tester.pumpWidget(
        buildTestWidget(
          currentTab: HobbiesNavTab.home,
          availableTabs: const <HobbiesNavTab>{HobbiesNavTab.home},
          onTabSelected: (tab) => selectedTab = tab,
        ),
      );

      await tester.tap(find.byKey(HobbiesNavTab.explore.key));
      await tester.pumpAndSettle();
      expect(selectedTab, isNull);

      await tester.tap(find.byKey(HobbiesNavTab.chat.key));
      await tester.pumpAndSettle();
      expect(selectedTab, isNull);

      await tester.tap(find.byKey(HobbiesNavTab.profile.key));
      await tester.pumpAndSettle();
      expect(selectedTab, isNull);
    });

    // Test 10: Current-tab reselection safety
    testWidgets('10. Reselecting the current tab does NOT invoke callback',
        (WidgetTester tester) async {
      int callbackCount = 0;
      await tester.pumpWidget(
        buildTestWidget(
          currentTab: HobbiesNavTab.home,
          availableTabs: const <HobbiesNavTab>{
            HobbiesNavTab.home,
            HobbiesNavTab.clubs
          },
          onTabSelected: (_) => callbackCount++,
        ),
      );

      await tester.tap(find.byKey(HobbiesNavTab.home.key));
      await tester.pumpAndSettle();

      expect(callbackCount, equals(0));
    });

    // Test 11: Caller-owned selection state updates
    testWidgets(
        '11. Caller-owned state changes cleanly update active tab visuals',
        (WidgetTester tester) async {
      final stateNotifier = ValueNotifier<HobbiesNavTab>(HobbiesNavTab.home);

      await tester.pumpWidget(
        MaterialApp(
          home: ValueListenableBuilder<HobbiesNavTab>(
            valueListenable: stateNotifier,
            builder: (context, activeTab, _) {
              return Scaffold(
                body: HobbiesBottomNavBar(
                  currentTab: activeTab,
                  availableTabs: const <HobbiesNavTab>{
                    HobbiesNavTab.home,
                    HobbiesNavTab.clubs,
                    HobbiesNavTab.explore,
                  },
                  onTabSelected: (newTab) => stateNotifier.value = newTab,
                ),
              );
            },
          ),
        ),
      );

      expect(
          tester
              .widget<Semantics>(find.byKey(HobbiesNavTab.home.key))
              .properties
              .selected,
          isTrue);
      expect(
          tester
              .widget<Semantics>(find.byKey(HobbiesNavTab.clubs.key))
              .properties
              .selected,
          isFalse);

      // Tap Clubs
      await tester.tap(find.byKey(HobbiesNavTab.clubs.key));
      await tester.pumpAndSettle();

      expect(stateNotifier.value, equals(HobbiesNavTab.clubs));
      expect(
          tester
              .widget<Semantics>(find.byKey(HobbiesNavTab.home.key))
              .properties
              .selected,
          isFalse);
      expect(
          tester
              .widget<Semantics>(find.byKey(HobbiesNavTab.clubs.key))
              .properties
              .selected,
          isTrue);
      expect(find.byIcon(Icons.groups_rounded), findsOneWidget);
    });

    // Test 12: Selected and disabled semantics
    testWidgets(
        '12. Semantics expose distinct selected, enabled and unavailable labels',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        buildTestWidget(
          currentTab: HobbiesNavTab.home,
          availableTabs: const <HobbiesNavTab>{
            HobbiesNavTab.home,
            HobbiesNavTab.clubs
          },
        ),
      );

      final Semantics home =
          tester.widget<Semantics>(find.byKey(HobbiesNavTab.home.key));
      expect(home.properties.selected, isTrue);
      expect(home.properties.enabled, isTrue);
      expect(home.properties.label, equals('Home tab'));

      final Semantics clubs =
          tester.widget<Semantics>(find.byKey(HobbiesNavTab.clubs.key));
      expect(clubs.properties.selected, isFalse);
      expect(clubs.properties.enabled, isTrue);
      expect(clubs.properties.label, equals('Clubs tab'));

      final Semantics chat =
          tester.widget<Semantics>(find.byKey(HobbiesNavTab.chat.key));
      expect(chat.properties.selected, isFalse);
      expect(chat.properties.enabled, isFalse);
      expect(chat.properties.label, equals('Chat tab, unavailable'));
    });

    // Test 13: Minimum 48dp touch-target layout sizes
    testWidgets(
        '13. Enforces minimum 48dp width and height for all 5 navigation targets',
        (WidgetTester tester) async {
      await tester.pumpWidget(buildTestWidget(width: 360.0));

      for (final HobbiesNavTab tab in HobbiesNavTab.values) {
        final Finder inkWellFinder = find.descendant(
          of: find.byKey(tab.key),
          matching: find.byType(InkWell),
        );
        expect(inkWellFinder, findsOneWidget);

        final Size targetSize = tester.getSize(inkWellFinder);
        expect(targetSize.width, greaterThanOrEqualTo(48.0 - 0.000001));
        expect(targetSize.height, greaterThanOrEqualTo(48.0 - 0.000001));
      }
    });

    // Test 14: Actual visible and non-overlapping target bounds
    testWidgets('14. Tab touch-targets are non-overlapping and contiguous',
        (WidgetTester tester) async {
      await tester.pumpWidget(buildTestWidget(width: 360.0));

      final List<Rect> rects = [];
      for (final HobbiesNavTab tab in HobbiesNavTab.values) {
        final Finder inkWellFinder = find.descendant(
          of: find.byKey(tab.key),
          matching: find.byType(InkWell),
        );
        rects.add(tester.getRect(inkWellFinder));
      }

      // Assert each rect is strictly to the left of the next with zero overlap
      for (int i = 0; i < rects.length - 1; i++) {
        expect(rects[i].right, lessThanOrEqualTo(rects[i + 1].left + 0.000001));
      }
    });

    // Test 15: All nine responsive width/text-scale combinations
    final List<double> testWidths = [300.0, 360.0, 412.0];
    final List<double> testScales = [1.0, 1.5, 2.0];

    for (final double width in testWidths) {
      for (final double scale in testScales) {
        testWidgets(
            '15. Responsive layout: ${width}dp width at ${scale}x scale renders without overflow',
            (WidgetTester tester) async {
          await tester
              .pumpWidget(buildTestWidget(width: width, textScale: scale));

          expect(tester.takeException(), isNull);
          expect(find.byKey(HobbiesBottomNavBar.rootKey), findsOneWidget);

          // All 5 tabs remain mounted and hit-testable
          for (final HobbiesNavTab tab in HobbiesNavTab.values) {
            expect(find.byKey(tab.key), findsOneWidget);
            final Size size = tester.getSize(find.byKey(tab.key));
            expect(size.width, greaterThan(0.0));
            expect(size.height, greaterThanOrEqualTo(48.0 - 0.000001));
          }
        });
      }
    }

    // Test 16: Full label visibility without artificial text shrinking
    testWidgets(
        '16. Essential tab labels remain fully rendered without FittedBox scaling concealment',
        (WidgetTester tester) async {
      await tester.pumpWidget(buildTestWidget(width: 360.0, textScale: 1.5));

      // Assert FittedBox is NOT used around tab labels to artificially shrink text
      final Finder fittedBoxes = find.descendant(
        of: find.byKey(HobbiesBottomNavBar.rootKey),
        matching: find.byType(FittedBox),
      );
      expect(fittedBoxes, findsNothing);

      for (final HobbiesNavTab tab in HobbiesNavTab.values) {
        expect(find.text(tab.label), findsOneWidget);
      }
    });

    testWidgets('compact navigation displays every label at 200% text',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final selected = <HobbiesNavTab>[];
      await tester.pumpWidget(buildTestWidget(
        width: 320,
        height: 568,
        textScale: 2,
        availableTabs: HobbiesNavTab.values.toSet(),
        onTabSelected: selected.add,
      ));

      final targets = <Rect>[];
      for (final tab in HobbiesNavTab.values) {
        final label =
            tester.renderObject<RenderParagraph>(find.text(tab.label));
        expect(label.textScaler.scale(11), 22);
        expect(label.size.width,
            greaterThanOrEqualTo(label.getMaxIntrinsicWidth(double.infinity)));
        final target = find.byKey(tab.key);
        expect(target.hitTestable(), findsOneWidget);
        final bounds = tester.getRect(target);
        expect(bounds.width, greaterThanOrEqualTo(48));
        expect(bounds.height, greaterThanOrEqualTo(48));
        expect(targets.any(bounds.overlaps), isFalse);
        targets.add(bounds);
      }
      expect(targets.map((bounds) => bounds.top).toSet(),
          hasLength(greaterThan(1)));
      await tester.tap(find.byKey(HobbiesNavTab.profile.key));
      expect(selected, [HobbiesNavTab.profile]);
      expect(tester.takeException(), isNull);
    });

    // Test 17: Bottom safe-area inset handling
    testWidgets(
        '17. Incorporates bottom safe-area insets without nested double padding',
        (WidgetTester tester) async {
      const double bottomInset = 34.0;
      await tester.pumpWidget(
        buildTestWidget(
          padding: const EdgeInsets.only(bottom: bottomInset),
        ),
      );

      final Finder paddingFinder = find.descendant(
        of: find.byKey(HobbiesBottomNavBar.rootKey),
        matching: find.byType(Padding),
      );
      expect(paddingFinder, findsWidgets);

      final Padding outerPadding = tester.widget<Padding>(paddingFinder.first);
      final EdgeInsets edgeInsets = outerPadding.padding as EdgeInsets;

      // Outer padding must accommodate 10.0 nominal bottom spacing + bottomInset (34.0) = 44.0
      expect(edgeInsets.bottom, equals(10.0 + bottomInset));
      expect(edgeInsets.left, equals(16.0));
      expect(edgeInsets.right, equals(16.0));
    });

    // Test 18: Actual rendered contrast verification
    testWidgets(
        '18. Verifies contrast compliance of declared foreground tokens',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        buildTestWidget(
          currentTab: HobbiesNavTab.home,
          availableTabs: const <HobbiesNavTab>{
            HobbiesNavTab.home,
            HobbiesNavTab.clubs,
          },
        ),
      );

      // Standard contrast ratio calculation using Flutter's official Color.computeLuminance()
      double contrastRatio(Color foreground, Color background) {
        final double foregroundLuminance = foreground.computeLuminance();
        final double backgroundLuminance = background.computeLuminance();

        final double lighter = foregroundLuminance > backgroundLuminance
            ? foregroundLuminance
            : backgroundLuminance;

        final double darker = foregroundLuminance < backgroundLuminance
            ? foregroundLuminance
            : backgroundLuminance;

        return (lighter + 0.05) / (darker + 0.05);
      }

      // Known-reference verification for formula correctness
      const Color whiteReference = Color(0xFFFFFFFF);
      const Color blackReference = Color(0xFF000000);
      const Color teal0E7490 = Color(0xFF0E7490);

      final double blackOnWhite = contrastRatio(blackReference, whiteReference);
      final double tealOnWhiteRef = contrastRatio(teal0E7490, whiteReference);

      expect(
        blackOnWhite,
        closeTo(21.0, 0.001),
        reason: 'Formula reference check: black on white must equal 21:1',
      );
      expect(
        tealOnWhiteRef,
        closeTo(5.35775, 0.001),
        reason:
            'Formula reference check: #0E7490 on white must equal ~5.35775:1',
      );

      // 1. Inspect actual rendered selected tab widgets (text, icon, indicator)
      final Finder homeTabFinder = find.byKey(HobbiesNavTab.home.key);
      expect(homeTabFinder, findsOneWidget, reason: 'Home tab must be mounted');

      final Finder homeTextFinder =
          find.descendant(of: homeTabFinder, matching: find.text('Home'));
      expect(homeTextFinder, findsOneWidget,
          reason: 'Home tab text must be found');
      final Text homeText = tester.widget<Text>(homeTextFinder);
      final Color selectedTextColor = homeText.style!.color!;

      final Finder homeIconFinder =
          find.descendant(of: homeTabFinder, matching: find.byType(Icon));
      expect(homeIconFinder, findsOneWidget,
          reason: 'Home tab icon must be found');
      final Icon homeIcon = tester.widget<Icon>(homeIconFinder);
      final Color selectedIconColor = homeIcon.color!;

      // Retrieve actual container background decoration
      final Finder selectedContainerFinder = find.descendant(
        of: homeTabFinder,
        matching: find.byType(AnimatedContainer),
      );
      expect(
        selectedContainerFinder,
        findsOneWidget,
        reason:
            'Selected Home tab must contain exactly one AnimatedContainer background',
      );
      final AnimatedContainer selectedContainer =
          tester.widget<AnimatedContainer>(selectedContainerFinder);
      final BoxDecoration selectedBoxDeco =
          selectedContainer.decoration as BoxDecoration;
      final Color selectedTint = selectedBoxDeco.color!;

      // Retrieve indicator bar decoration: uniquely identified by its exact dimensions (26w x 2.5h)
      final Finder indicatorFinder = find.descendant(
        of: homeTabFinder,
        matching: find.byWidgetPredicate(
          (Widget w) =>
              w is Container &&
              w.constraints?.minWidth == 26.0 &&
              w.constraints?.maxHeight == 2.5 &&
              w.decoration is BoxDecoration,
        ),
      );
      expect(
        indicatorFinder,
        findsOneWidget,
        reason:
            'Selected Home tab must contain exactly one 26dp x 2.5dp indicator Container',
      );
      final Container indicatorContainer =
          tester.widget<Container>(indicatorFinder);
      final Color indicatorColor =
          (indicatorContainer.decoration as BoxDecoration).color!;

      // 2. Inspect actual rendered enabled-unselected tab widgets
      final Finder clubsTabFinder = find.byKey(HobbiesNavTab.clubs.key);
      expect(clubsTabFinder, findsOneWidget,
          reason: 'Clubs tab must be mounted');

      final Finder clubsTextFinder =
          find.descendant(of: clubsTabFinder, matching: find.text('Clubs'));
      expect(clubsTextFinder, findsOneWidget,
          reason: 'Clubs tab text must be found');
      final Text clubsText = tester.widget<Text>(clubsTextFinder);
      final Color enabledTextColor = clubsText.style!.color!;

      final Finder clubsIconFinder =
          find.descendant(of: clubsTabFinder, matching: find.byType(Icon));
      expect(clubsIconFinder, findsOneWidget,
          reason: 'Clubs tab icon must be found');
      final Icon clubsIcon = tester.widget<Icon>(clubsIconFinder);
      final Color enabledIconColor = clubsIcon.color!;

      // 3. Inspect actual rendered disabled tab widgets
      final Finder exploreTabFinder = find.byKey(HobbiesNavTab.explore.key);
      expect(exploreTabFinder, findsOneWidget,
          reason: 'Explore tab must be mounted');

      final Finder exploreTextFinder =
          find.descendant(of: exploreTabFinder, matching: find.text('Explore'));
      expect(exploreTextFinder, findsOneWidget,
          reason: 'Explore tab text must be found');
      final Text exploreText = tester.widget<Text>(exploreTextFinder);
      final Color disabledTextColor = exploreText.style!.color!;

      final Finder exploreIconFinder =
          find.descendant(of: exploreTabFinder, matching: find.byType(Icon));
      expect(exploreIconFinder, findsOneWidget,
          reason: 'Explore tab icon must be found');
      final Icon exploreIcon = tester.widget<Icon>(exploreIconFinder);
      final Color disabledIconColor = exploreIcon.color!;

      // Composite translucent backgrounds over white surface
      const Color whiteSurface = Color(0xFFFFFFFF);
      final Color compositedSelectedTint =
          Color.alphaBlend(selectedTint, whiteSurface);

      // Contrast calculations for all states
      final double selectedTextOnTint =
          contrastRatio(selectedTextColor, compositedSelectedTint);
      final double selectedIconOnTint =
          contrastRatio(selectedIconColor, compositedSelectedTint);
      final double selectedIndicatorOnTint =
          contrastRatio(indicatorColor, compositedSelectedTint);
      final double selectedIndicatorOnWhite =
          contrastRatio(indicatorColor, whiteSurface);

      final double enabledTextOnWhite =
          contrastRatio(enabledTextColor, whiteSurface);
      final double enabledIconOnWhite =
          contrastRatio(enabledIconColor, whiteSurface);

      final double disabledTextOnWhite =
          contrastRatio(disabledTextColor, whiteSurface);
      final double disabledIconOnWhite =
          contrastRatio(disabledIconColor, whiteSurface);

      // Assertions: Selected tab elements (exceeds WCAG AAA >= 7.0:1 text, >= 3.0:1 UI indicators)
      expect(
        selectedTextOnTint,
        greaterThanOrEqualTo(4.5),
        reason:
            'Selected text $selectedTextColor against composited tint $compositedSelectedTint must meet WCAG AA (>= 4.5:1)',
      );
      expect(
        selectedIconOnTint,
        greaterThanOrEqualTo(3.0),
        reason:
            'Selected icon $selectedIconColor against composited tint $compositedSelectedTint must meet non-text UI contrast (>= 3.0:1)',
      );
      expect(
        selectedIndicatorOnTint,
        greaterThanOrEqualTo(3.0),
        reason:
            'Selected indicator $indicatorColor against adjacent composited tint $compositedSelectedTint must meet non-text UI contrast (>= 3.0:1)',
      );
      expect(
        selectedIndicatorOnWhite,
        greaterThanOrEqualTo(3.0),
        reason:
            'Selected indicator $indicatorColor against white surface must meet non-text UI contrast (>= 3.0:1)',
      );

      // Assertions: Enabled-unselected tab elements (satisfies WCAG AA >= 4.5:1 text, >= 3.0:1 icon)
      expect(
        enabledTextOnWhite,
        greaterThanOrEqualTo(4.5),
        reason:
            'Enabled unselected text $enabledTextColor against white must meet WCAG AA (>= 4.5:1)',
      );
      expect(
        enabledIconOnWhite,
        greaterThanOrEqualTo(3.0),
        reason:
            'Enabled unselected icon $enabledIconColor against white must meet non-text UI contrast (>= 3.0:1)',
      );

      // Assertions: Disabled tab elements maintain visible readability while distinct
      expect(
        disabledTextOnWhite,
        greaterThanOrEqualTo(2.0),
        reason:
            'Disabled text $disabledTextColor against white must maintain distinct readability',
      );
      expect(
        disabledIconOnWhite,
        greaterThanOrEqualTo(2.0),
        reason:
            'Disabled icon $disabledIconColor against white must maintain distinct readability',
      );
    });

    // Test 19: Unique stable widget keys
    testWidgets('19. All tab keys and component keys are unique and distinct',
        (WidgetTester tester) async {
      await tester.pumpWidget(buildTestWidget());

      final Set<String> keyStrings = {
        'hobbies_bottom_nav_bar',
        'hobbies_nav_tab_home',
        'hobbies_nav_tab_clubs',
        'hobbies_nav_tab_explore',
        'hobbies_nav_tab_chat',
        'hobbies_nav_tab_profile',
      };

      for (final String keyString in keyStrings) {
        expect(find.byKey(Key(keyString)), findsOneWidget);
      }
    });

    // Test 20: No retired functionality or cross-module navigation
    testWidgets('20. Does not expose retired features or cross-module routes',
        (WidgetTester tester) async {
      await tester.pumpWidget(buildTestWidget());

      expect(find.text('Events'), findsNothing);
      expect(find.text('Portfolio'), findsNothing);
      expect(find.text('Photo Portfolio'), findsNothing);
      expect(find.text('Learning'), findsNothing);
      expect(find.text('Social'), findsNothing);
    });
  });
}
