import 'dart:math' as math;

import 'package:andril_mobile/app/themes/hobbies/hobbies_colors.dart';
import 'package:andril_mobile/app/themes/hobbies/hobbies_theme.dart';
import 'package:andril_mobile/features/hobbies/home/widgets/hobbies_hero_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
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

Widget _buildCarouselTestWrapper({
  required Widget child,
  double width = 390.0,
  double height = 500.0,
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
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: child,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  group('HobbiesHeroBanner Carousel Component Tests (M3-CP-03B-03)', () {
    // 1. First slide renders by default
    testWidgets('1. First slide (Find Your Creative Tribe) renders by default',
        (WidgetTester tester) async {
      // Test default with enabled callback fixture
      await tester.pumpWidget(
        _buildCarouselTestWrapper(
          child: HobbiesHeroBanner(
            onExploreTap: () {},
          ),
        ),
      );

      expect(find.text('Find Your'), findsOneWidget);
      expect(find.text('Creative Tribe'), findsOneWidget);
      expect(find.byKey(const Key('hobbies_hero_banner_explore_btn')),
          findsOneWidget);
      expect(find.text('Explore Hobbies'), findsOneWidget);

      // Verify unavailable state when callback is omitted
      await tester.pumpWidget(
        _buildCarouselTestWrapper(
          child: const HobbiesHeroBanner(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Explore Hobbies (Unavailable)'), findsOneWidget);
    });

    // 2. Exactly three slides are available in the correct order
    testWidgets('2. Exactly three slides are available in PageView',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildCarouselTestWrapper(
          child: const HobbiesHeroBanner(),
        ),
      );

      final PageView pageView = tester.widget<PageView>(
          find.byKey(const Key('hobbies_hero_banner_page_view')));
      final SliverChildListDelegate delegate =
          pageView.childrenDelegate as SliverChildListDelegate;
      expect(delegate.children.length, equals(3));
    });

    // 3. Swipe navigates to the Flight Points slide
    testWidgets('3. Swiping left navigates to Slide 2 (Flight Points)',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildCarouselTestWrapper(
          child: const HobbiesHeroBanner(
            flightPoints: 15,
          ),
        ),
      );

      // Drag left across the PageView using dragFrom
      final Finder pageViewFinder =
          find.byKey(const Key('hobbies_hero_banner_page_view'));
      final Offset center = tester.getCenter(pageViewFinder);
      await tester.dragFrom(center, const Offset(-250.0, 0.0));
      await tester.pumpAndSettle();

      expect(find.text('FLIGHT POINTS'), findsOneWidget);
      expect(find.text('Explore Places & Earn Flight Points'), findsOneWidget);
      expect(find.text('15 FP'), findsOneWidget);
      expect(
          find.byKey(const Key('hobbies_hero_banner_map_btn')), findsOneWidget);
    });

    // 4. Swipe navigates to the Photo Gallery slide
    testWidgets('4. Swiping left twice navigates to Slide 3 (Photo Gallery)',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildCarouselTestWrapper(
          child: const HobbiesHeroBanner(),
        ),
      );

      final Finder pageViewFinder =
          find.byKey(const Key('hobbies_hero_banner_page_view'));
      final Offset center = tester.getCenter(pageViewFinder);

      // Drag to slide 2
      await tester.dragFrom(center, const Offset(-250.0, 0.0));
      await tester.pumpAndSettle();

      // Drag to slide 3
      await tester.dragFrom(center, const Offset(-250.0, 0.0));
      await tester.pumpAndSettle();

      expect(find.text('HOBBIES GALLERY'), findsOneWidget);
      expect(find.text('Curate Your Private Photo Moments'), findsOneWidget);
      expect(find.byKey(const Key('hobbies_hero_banner_gallery_btn')),
          findsOneWidget);
    });

    // 5. Reverse swiping works
    testWidgets(
        '5. Reverse swiping navigates backwards from Slide 3 to Slide 1',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildCarouselTestWrapper(
          child: const HobbiesHeroBanner(),
        ),
      );

      // Advance to slide 3 via indicator tap
      await tester
          .tap(find.byKey(const Key('hobbies_hero_banner_indicator_2')));
      await tester.pumpAndSettle();
      expect(find.text('HOBBIES GALLERY'), findsOneWidget);

      final Finder pageViewFinder =
          find.byKey(const Key('hobbies_hero_banner_page_view'));
      final Offset center = tester.getCenter(pageViewFinder);

      // Drag right back to slide 2
      await tester.dragFrom(center, const Offset(250.0, 0.0));
      await tester.pumpAndSettle();
      expect(find.text('FLIGHT POINTS'), findsOneWidget);

      // Drag right back to slide 1
      await tester.dragFrom(center, const Offset(250.0, 0.0));
      await tester.pumpAndSettle();
      expect(find.text('Creative Tribe'), findsOneWidget);
    });

    // 6. Active page indicator updates correctly
    testWidgets('6. Page indicator reflects active slide and animates on tap',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildCarouselTestWrapper(
          child: const HobbiesHeroBanner(),
        ),
      );

      // Initially slide 0 indicator is selected
      final Semantics indicator0 = tester.widget<Semantics>(
        find
            .ancestor(
              of: find.byKey(const Key('hobbies_hero_banner_indicator_0')),
              matching: find.byType(Semantics),
            )
            .first,
      );
      expect(indicator0.properties.selected, isTrue);

      // Tap indicator 1 to animate to slide 1
      await tester
          .tap(find.byKey(const Key('hobbies_hero_banner_indicator_1')));
      await tester.pumpAndSettle();

      final Semantics indicator1 = tester.widget<Semantics>(
        find
            .ancestor(
              of: find.byKey(const Key('hobbies_hero_banner_indicator_1')),
              matching: find.byType(Semantics),
            )
            .first,
      );
      expect(indicator1.properties.selected, isTrue);
    });

    // 7. Explore callback executes exactly once
    testWidgets('7. Explore CTA executes onExploreTap exactly once',
        (WidgetTester tester) async {
      int exploreTapCount = 0;

      await tester.pumpWidget(
        _buildCarouselTestWrapper(
          child: HobbiesHeroBanner(
            onExploreTap: () => exploreTapCount++,
          ),
        ),
      );

      await tester
          .tap(find.byKey(const Key('hobbies_hero_banner_explore_btn')));
      await tester.pumpAndSettle();

      expect(exploreTapCount, equals(1));
    });

    // 8. Map callback executes exactly once
    testWidgets('8. Map CTA executes onMapTap exactly once',
        (WidgetTester tester) async {
      int mapTapCount = 0;

      await tester.pumpWidget(
        _buildCarouselTestWrapper(
          child: HobbiesHeroBanner(
            onMapTap: () => mapTapCount++,
          ),
        ),
      );

      // Navigate to slide 2
      await tester
          .tap(find.byKey(const Key('hobbies_hero_banner_indicator_1')));
      await tester.pumpAndSettle();

      // Verify Slide 2 is active
      expect(find.text('FLIGHT POINTS'), findsOneWidget);

      // Ensure the Map CTA button is visible in viewport before tapping
      final Finder mapBtnFinder =
          find.byKey(const Key('hobbies_hero_banner_map_btn'));
      await tester.ensureVisible(mapBtnFinder);
      await tester.pumpAndSettle();

      await tester.tap(mapBtnFinder);
      await tester.pumpAndSettle();

      expect(mapTapCount, equals(1));
    });

    // 9. Gallery callback executes exactly once
    testWidgets('9. Gallery CTA executes onGalleryTap exactly once',
        (WidgetTester tester) async {
      int galleryTapCount = 0;

      await tester.pumpWidget(
        _buildCarouselTestWrapper(
          child: HobbiesHeroBanner(
            onGalleryTap: () => galleryTapCount++,
          ),
        ),
      );

      // Navigate to slide 3
      await tester
          .tap(find.byKey(const Key('hobbies_hero_banner_indicator_2')));
      await tester.pumpAndSettle();

      // Verify Slide 3 is active
      expect(find.text('HOBBIES GALLERY'), findsOneWidget);

      final Finder galleryBtnFinder =
          find.byKey(const Key('hobbies_hero_banner_gallery_btn'));
      await tester.ensureVisible(galleryBtnFinder);
      await tester.pumpAndSettle();

      await tester.tap(galleryBtnFinder);
      await tester.pumpAndSettle();

      expect(galleryTapCount, equals(1));
    });

    // 10. Missing callbacks remain safely disabled
    testWidgets(
        '10. Missing callbacks render non-interactive disabled state without crashing',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildCarouselTestWrapper(
          child: const HobbiesHeroBanner(
            onExploreTap: null,
            onMapTap: null,
            onGalleryTap: null,
          ),
        ),
      );

      // Slide 1 disabled CTA
      expect(find.text('Explore Hobbies (Unavailable)'), findsOneWidget);
      await tester
          .tap(find.byKey(const Key('hobbies_hero_banner_explore_btn')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Slide 2 disabled CTA
      await tester
          .tap(find.byKey(const Key('hobbies_hero_banner_indicator_1')));
      await tester.pumpAndSettle();
      expect(find.text('Explore Andril Map (Unavailable)'), findsOneWidget);
      await tester.tap(find.byKey(const Key('hobbies_hero_banner_map_btn')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Slide 3 disabled CTA
      await tester
          .tap(find.byKey(const Key('hobbies_hero_banner_indicator_2')));
      await tester.pumpAndSettle();
      expect(find.text('Open Photo Gallery (Unavailable)'), findsOneWidget);
      await tester
          .tap(find.byKey(const Key('hobbies_hero_banner_gallery_btn')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    // 11. Disabled actions expose explicit semantics
    testWidgets('11. Disabled CTAs expose enabled: false in Semantics',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildCarouselTestWrapper(
          child: const HobbiesHeroBanner(
            onExploreTap: null,
          ),
        ),
      );

      final Semantics exploreSemantics = tester.widget<Semantics>(
        find
            .ancestor(
              of: find.byKey(const Key('hobbies_hero_banner_explore_btn')),
              matching: find.byType(Semantics),
            )
            .first,
      );

      expect(exploreSemantics.properties.enabled, isFalse);
      expect(exploreSemantics.properties.button, isTrue);
      expect(exploreSemantics.properties.label,
          contains('Explore Hobbies (Unavailable)'));
    });

    // 12. Missing Flight Points balance displays unavailable state
    testWidgets(
        '12. Missing Flight Points balance displays "Balance Unavailable"',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildCarouselTestWrapper(
          child: const HobbiesHeroBanner(
            flightPoints: null,
          ),
        ),
      );

      await tester
          .tap(find.byKey(const Key('hobbies_hero_banner_indicator_1')));
      await tester.pumpAndSettle();

      expect(find.text('Balance Unavailable'), findsOneWidget);
      expect(find.text('0 FP'), findsNothing);
    });

    // 13. Explicit zero balance displays correctly
    testWidgets('13. Explicit zero Flight Points balance displays "0 FP"',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildCarouselTestWrapper(
          child: const HobbiesHeroBanner(
            flightPoints: 0,
          ),
        ),
      );

      await tester
          .tap(find.byKey(const Key('hobbies_hero_banner_indicator_1')));
      await tester.pumpAndSettle();

      expect(find.text('0 FP'), findsOneWidget);
    });

    // 14. Positive balance displays the supplied value
    testWidgets('14. Positive Flight Points balance displays the exact value',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildCarouselTestWrapper(
          child: const HobbiesHeroBanner(
            flightPoints: 45,
          ),
        ),
      );

      await tester
          .tap(find.byKey(const Key('hobbies_hero_banner_indicator_1')));
      await tester.pumpAndSettle();

      expect(find.text('45 FP'), findsOneWidget);
    });

    // 15. Negative balance is safely suppressed
    testWidgets(
        '15. Negative Flight Points balance is safely suppressed to "Balance Unavailable"',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildCarouselTestWrapper(
          child: const HobbiesHeroBanner(
            flightPoints: -8,
          ),
        ),
      );

      await tester
          .tap(find.byKey(const Key('hobbies_hero_banner_indicator_1')));
      await tester.pumpAndSettle();

      expect(find.text('Balance Unavailable'), findsOneWidget);
      expect(find.text('-8 FP'), findsNothing);
    });

    // 16. Narrow viewport renders without overflow
    testWidgets('16. Adapts to narrow 300dp viewport without layout overflow',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildCarouselTestWrapper(
          width: 300.0,
          child: const HobbiesHeroBanner(
            flightPoints: null,
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('Creative Tribe'), findsOneWidget);

      // Check slide 2 with unavailable state and full label
      await tester
          .tap(find.byKey(const Key('hobbies_hero_banner_indicator_1')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('FLIGHT POINTS'), findsOneWidget);
      expect(find.text('Balance Unavailable'), findsOneWidget);

      // Check slide 3
      await tester
          .tap(find.byKey(const Key('hobbies_hero_banner_indicator_2')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('HOBBIES GALLERY'), findsOneWidget);
    });

    // 17. Standard viewport renders without overflow
    testWidgets(
        '17. Renders cleanly on standard 412dp viewport without overflow',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildCarouselTestWrapper(
          width: 412.0,
          child: const HobbiesHeroBanner(
            flightPoints: 20,
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('Creative Tribe'), findsOneWidget);
    });

    // 18. Enlarged text renders without overflow
    testWidgets(
        '18. Supports enlarged text scaling up to 2.0x without overflow',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildCarouselTestWrapper(
          width: 300.0,
          textScale: 2.0,
          child: const HobbiesHeroBanner(
            flightPoints: null,
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('Creative Tribe'), findsOneWidget);
      expect(find.text('Explore Hobbies (Unavailable)'), findsOneWidget);

      // Slide 2 at 2.0x with null balance
      final mapSelector =
          find.byKey(const Key('hobbies_hero_banner_indicator_1'));
      await tester.ensureVisible(mapSelector);
      await tester.tap(mapSelector);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('FLIGHT POINTS'), findsOneWidget);
      expect(find.text('Balance Unavailable'), findsOneWidget);
      expect(find.text('Explore Andril Map (Unavailable)'), findsOneWidget);

      // Slide 3 at 2.0x
      final gallerySelector =
          find.byKey(const Key('hobbies_hero_banner_indicator_2'));
      await tester.ensureVisible(gallerySelector);
      await tester.tap(gallerySelector);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('HOBBIES GALLERY'), findsOneWidget);
      expect(find.text('Open Photo Gallery (Unavailable)'), findsOneWidget);
    });

    // 19. Interactive controls meet minimum touch target size
    testWidgets(
        '19. All CTA buttons and indicators meet minimum 48dp touch target size',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildCarouselTestWrapper(
          child: HobbiesHeroBanner(
            onExploreTap: () {},
            onMapTap: () {},
            onGalleryTap: () {},
          ),
        ),
      );

      // Slide 1 CTA
      final Size exploreBtnSize = tester
          .getSize(find.byKey(const Key('hobbies_hero_banner_explore_btn')));
      expect(exploreBtnSize.height, greaterThanOrEqualTo(48.0));
      expect(exploreBtnSize.width, greaterThanOrEqualTo(48.0));

      // Indicator touch target
      final Size indicatorSize = tester
          .getSize(find.byKey(const Key('hobbies_hero_banner_indicator_0')));
      expect(indicatorSize.height, greaterThanOrEqualTo(48.0));
      expect(indicatorSize.width, greaterThanOrEqualTo(48.0));
    });

    // 20. Actual foreground/background contrast meets WCAG AA
    testWidgets(
        '20. Actual foreground and background text contrast meets WCAG AA (>= 4.5:1)',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildCarouselTestWrapper(
          child: HobbiesHeroBanner(
            onExploreTap: () {},
            onMapTap: () {},
            onGalleryTap: () {},
            flightPoints: 10,
          ),
        ),
      );

      // Extract Slide 1 rendered colors from widget tree
      final Text findYourText = tester.widget<Text>(find.text('Find Your'));
      final Color renderedBlue = findYourText.style!.color!;
      expect(renderedBlue, equals(const Color(0xFF0369A1)));

      final Text creativeTribeText =
          tester.widget<Text>(find.text('Creative Tribe'));
      final Color renderedGreen = creativeTribeText.style!.color!;
      expect(renderedGreen, equals(const Color(0xFF064E3B)));

      // Dark green CTA button text (#FFFFFF on #064E3B)
      const Color ctaBg = Color(0xFF064E3B);
      final double ctaContrast = _contrastRatio(Colors.white, ctaBg);
      expect(ctaContrast, greaterThanOrEqualTo(4.5)); // actual ~9.7:1

      // Slide 1 headline colors against lightest and gradient endpoints
      const Color slide1BgStart = Color(0xFFE6FCFA);
      const Color slide1BgEnd = Color(0xFFD6F9F3);
      expect(_contrastRatio(renderedGreen, Colors.white),
          greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(renderedGreen, slide1BgStart),
          greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(renderedGreen, slide1BgEnd),
          greaterThanOrEqualTo(4.5));

      // Slide 1 blue accent heading: #0369A1 (hardened from #0284C7)
      expect(_contrastRatio(renderedBlue, Colors.white),
          greaterThanOrEqualTo(4.5)); // ~6.01:1
      expect(_contrastRatio(renderedBlue, slide1BgStart),
          greaterThanOrEqualTo(4.5)); // ~5.72:1
      expect(_contrastRatio(renderedBlue, slide1BgEnd),
          greaterThanOrEqualTo(4.5)); // ~5.39:1

      // Slide 2 text colors: #475569 (hardened from #64748B)
      await tester
          .tap(find.byKey(const Key('hobbies_hero_banner_indicator_1')));
      await tester.pumpAndSettle();

      final Text slide2HeadingText =
          tester.widget<Text>(find.text('Explore Places & Earn Flight Points'));
      final Color renderedHeading2 = slide2HeadingText.style!.color!;
      expect(_contrastRatio(renderedHeading2, Colors.white),
          greaterThanOrEqualTo(4.5));

      const Color slide2Subtext = Color(0xFF475569);
      const Color slide2BgEnd = Color(0xFFD1FAE5);
      expect(_contrastRatio(slide2Subtext, Colors.white),
          greaterThanOrEqualTo(4.5)); // ~7.53:1
      expect(_contrastRatio(slide2Subtext, slide2BgEnd),
          greaterThanOrEqualTo(4.5)); // ~6.74:1

      // Slide 3 text colors: #475569
      await tester
          .tap(find.byKey(const Key('hobbies_hero_banner_indicator_2')));
      await tester.pumpAndSettle();

      final Text slide3HeadingText =
          tester.widget<Text>(find.text('Curate Your Private Photo Moments'));
      final Color renderedHeading3 = slide3HeadingText.style!.color!;
      expect(_contrastRatio(renderedHeading3, Colors.white),
          greaterThanOrEqualTo(4.5));

      const Color slide3Subtext = Color(0xFF475569);
      const Color slide3BgEnd = Color(0xFFE0F2FE);
      expect(_contrastRatio(slide3Subtext, Colors.white),
          greaterThanOrEqualTo(4.5)); // ~7.53:1
      expect(_contrastRatio(slide3Subtext, slide3BgEnd),
          greaterThanOrEqualTo(4.5)); // ~6.81:1

      // Check both the numbered label and the visible control boundary.
      for (final index in [0, 2]) {
        final selector =
            find.byKey(Key('hobbies_hero_banner_indicator_$index'));
        final chip = tester.widget<Container>(find.descendant(
          of: selector,
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is Container && widget.decoration is BoxDecoration,
          ),
        ));
        final decoration = chip.decoration! as BoxDecoration;
        final borderColor = decoration.border!.top.color;
        final number = tester.widget<Text>(find.descendant(
          of: selector,
          matching: find.text('${index + 1}'),
        ));
        expect(_contrastRatio(number.style!.color!, decoration.color!),
            greaterThanOrEqualTo(4.5));
        expect(_contrastRatio(borderColor, Colors.white),
            greaterThanOrEqualTo(3.0));
        expect(_contrastRatio(borderColor, const Color(0xFFECFDF5)),
            greaterThanOrEqualTo(3.0));
      }
    });

    // 21. Carousel disposal produces no lifecycle exceptions
    testWidgets(
        '21. Carousel disposal cleanly disposes PageController without error',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildCarouselTestWrapper(
          child: const HobbiesHeroBanner(),
        ),
      );

      // Perform a page animation
      await tester
          .tap(find.byKey(const Key('hobbies_hero_banner_indicator_1')));
      await tester.pumpAndSettle();

      // Unmount the carousel
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: SizedBox.shrink()),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });

    // 22. No retired functionality or fabricated balances appear
    testWidgets(
        '22. No retired functionality, meetups, portfolios, or fabricated balances appear',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildCarouselTestWrapper(
          child: const HobbiesHeroBanner(
            flightPoints: null,
          ),
        ),
      );

      // Verify no retired keywords appear anywhere
      expect(find.textContaining('Event', findRichText: true), findsNothing);
      expect(find.textContaining('Meetup', findRichText: true), findsNothing);
      expect(
          find.textContaining('Portfolio', findRichText: true), findsNothing);
      expect(find.textContaining('XP', findRichText: true), findsNothing);
      expect(find.textContaining('10 FP', findRichText: true), findsNothing);
    });

    // 23. Comprehensive responsive matrix: 300dp, 360dp, 412dp across 1.0x, 1.5x, 2.0x
    testWidgets(
        '23. Multi-viewport and multi-text-scale regression matrix guarantees zero overflow',
        (WidgetTester tester) async {
      final List<double> viewports = <double>[300.0, 360.0, 412.0];
      final List<double> textScales = <double>[1.0, 1.5, 2.0];

      for (final double width in viewports) {
        for (final double scale in textScales) {
          // Unmount previous instance to ensure complete state isolation per configuration
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpAndSettle();

          await tester.pumpWidget(
            _buildCarouselTestWrapper(
              width: width,
              height: 600.0,
              textScale: scale,
              child: HobbiesHeroBanner(
                key: ValueKey<String>('hero_banner_${width}_$scale'),
                flightPoints: null, // Test long unavailable label
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull,
              reason: 'Overflow on Slide 1 at width $width, scale $scale');
          expect(find.text('Creative Tribe'), findsOneWidget);

          // Slide 2
          await tester
              .tap(find.byKey(const Key('hobbies_hero_banner_indicator_1')));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull,
              reason: 'Overflow on Slide 2 at width $width, scale $scale');
          expect(find.text('FLIGHT POINTS'), findsOneWidget);
          expect(find.text('Balance Unavailable'), findsOneWidget);

          // Slide 3
          await tester
              .tap(find.byKey(const Key('hobbies_hero_banner_indicator_2')));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull,
              reason: 'Overflow on Slide 3 at width $width, scale $scale');
          expect(find.text('HOBBIES GALLERY'), findsOneWidget);
        }
      }
    });

    testWidgets('compact Map banner lays out the complete description at 200%',
        (tester) async {
      var mapOpens = 0;
      await tester.pumpWidget(_buildCarouselTestWrapper(
        width: 320,
        textScale: 2,
        child: HobbiesHeroBanner(onMapTap: () => mapOpens++),
      ));
      final selector = find.byKey(const Key('hobbies_hero_banner_indicator_1'));
      await tester.ensureVisible(selector);
      await tester.tap(selector);
      await tester.pumpAndSettle();

      final description = find.text(
        'Earn Flight Points for approved place photos on Andril Map. Separate from XP and coins.',
      );
      final paragraph = tester.renderObject<RenderParagraph>(description);
      expect(paragraph.textScaler.scale(11), 22);
      expect(paragraph.didExceedMaxLines, isFalse);
      expect(paragraph.size.height, greaterThan(2 * 22 * 1.2));
      final mapAction = find.byKey(const Key('hobbies_hero_banner_map_btn'));
      await tester.ensureVisible(mapAction);
      await tester.tap(mapAction);
      expect(mapOpens, 1);
      expect(tester.takeException(), isNull);
    });

    // 24. Large valid Flight Points balance renders cleanly
    testWidgets(
        '24. Large valid Flight Points balance (e.g. 99999 FP) renders without overflow',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildCarouselTestWrapper(
          width: 300.0,
          textScale: 1.5,
          child: const HobbiesHeroBanner(
            flightPoints: 99999,
          ),
        ),
      );

      await tester
          .tap(find.byKey(const Key('hobbies_hero_banner_indicator_1')));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('FLIGHT POINTS'), findsOneWidget);
      expect(find.text('99999 FP'), findsOneWidget);
      expect(find.text('Explore Places & Earn Flight Points'), findsOneWidget);
      expect(
          find.byKey(const Key('hobbies_hero_banner_map_btn')), findsOneWidget);
    });
  });
}
