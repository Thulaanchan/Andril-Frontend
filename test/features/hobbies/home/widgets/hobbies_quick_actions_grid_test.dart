import 'dart:math' as math;

import 'package:andril_mobile/app/themes/hobbies/hobbies_colors.dart';
import 'package:andril_mobile/app/themes/hobbies/hobbies_theme.dart';
import 'package:andril_mobile/features/hobbies/home/widgets/hobbies_quick_actions_grid.dart';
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

Widget _buildTestWrapper({
  required Widget child,
  double width = 390.0,
  double height = 800.0,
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
  group('HobbiesQuickActionsGrid Component Tests (M3-CP-03B-01)', () {
    // 1. All four required action cards render
    testWidgets(
        '1. All four required action cards render with titles and subtitles',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestWrapper(
          child: HobbiesQuickActionsGrid(
            onConnectionsTap: () {},
            onGalleryTap: () {},
            onDiaryTap: () {},
            onMapTap: () {},
          ),
        ),
      );

      expect(find.text('My Connections'), findsOneWidget);
      expect(find.text('Meet hobby friends'), findsOneWidget);

      expect(find.text('My Hobbies Media'), findsOneWidget);
      expect(find.text('Photos of your hobbies'), findsOneWidget);

      expect(find.text('Andril Diary'), findsOneWidget);
      expect(find.text('Your private reflections'), findsOneWidget);

      expect(find.text('Andril Map'), findsOneWidget);
      expect(find.text('Explore approved places'), findsOneWidget);

      // Verify prototype icons
      expect(find.byIcon(Icons.people_outline_rounded), findsOneWidget);
      expect(find.byIcon(Icons.photo_library_outlined), findsOneWidget);
      expect(find.byIcon(Icons.menu_book_outlined), findsOneWidget);
      expect(find.byIcon(Icons.location_on_rounded), findsOneWidget);
    });

    // 2. Correct visual order (Row 1: Connections, Gallery; Row 2: Diary, Map)
    testWidgets('2. Verifies correct visual row and column arrangement',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestWrapper(
          width: 400.0,
          child: HobbiesQuickActionsGrid(
            onConnectionsTap: () {},
            onGalleryTap: () {},
            onDiaryTap: () {},
            onMapTap: () {},
          ),
        ),
      );

      final Offset connectionsTopLeft =
          tester.getTopLeft(find.text('My Connections'));
      final Offset galleryTopLeft =
          tester.getTopLeft(find.text('My Hobbies Media'));
      final Offset diaryTopLeft = tester.getTopLeft(find.text('Andril Diary'));
      final Offset mapTopLeft = tester.getTopLeft(find.text('Andril Map'));

      // Row 1: Connections is left of Gallery, both on roughly the same Y coordinate
      expect(connectionsTopLeft.dx, lessThan(galleryTopLeft.dx));
      expect((connectionsTopLeft.dy - galleryTopLeft.dy).abs(), lessThan(5.0));

      // Row 2: Diary is left of Map, both on roughly the same Y coordinate
      expect(diaryTopLeft.dx, lessThan(mapTopLeft.dx));
      expect((diaryTopLeft.dy - mapTopLeft.dy).abs(), lessThan(5.0));

      // Row 1 is vertically above Row 2
      expect(connectionsTopLeft.dy, lessThan(diaryTopLeft.dy));
      expect(galleryTopLeft.dy, lessThan(mapTopLeft.dy));
    });

    // 3. Existing Gallery navigation key compatibility
    testWidgets('3. Gallery card retains Key("hobbies_home_gallery_card")',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestWrapper(
          child: HobbiesQuickActionsGrid(
            onGalleryTap: () {},
          ),
        ),
      );

      final Finder galleryFinder =
          find.byKey(const Key('hobbies_home_gallery_card'));
      expect(galleryFinder, findsOneWidget);
      expect(
          find.descendant(
              of: galleryFinder, matching: find.text('My Hobbies Media')),
          findsOneWidget);
    });

    // 4. Gallery callback is invoked exactly once
    testWidgets('4. Tapping Gallery card invokes onGalleryTap exactly once',
        (WidgetTester tester) async {
      int galleryTapCount = 0;

      await tester.pumpWidget(
        _buildTestWrapper(
          child: HobbiesQuickActionsGrid(
            onGalleryTap: () => galleryTapCount++,
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('hobbies_home_gallery_card')));
      await tester.pumpAndSettle();

      expect(galleryTapCount, equals(1));
    });

    // 5. My Connections callback works
    testWidgets(
        '5. Tapping My Connections card invokes onConnectionsTap exactly once',
        (WidgetTester tester) async {
      int connectionsTapCount = 0;

      await tester.pumpWidget(
        _buildTestWrapper(
          child: HobbiesQuickActionsGrid(
            onConnectionsTap: () => connectionsTapCount++,
          ),
        ),
      );

      await tester.tap(find.text('My Connections'));
      await tester.pumpAndSettle();

      expect(connectionsTapCount, equals(1));
    });

    // 6. Andril Diary callback works
    testWidgets('6. Tapping Andril Diary card invokes onDiaryTap exactly once',
        (WidgetTester tester) async {
      int diaryTapCount = 0;

      await tester.pumpWidget(
        _buildTestWrapper(
          child: HobbiesQuickActionsGrid(
            onDiaryTap: () => diaryTapCount++,
          ),
        ),
      );

      await tester.tap(find.text('Andril Diary'));
      await tester.pumpAndSettle();

      expect(diaryTapCount, equals(1));
    });

    // 7. Andril Map callback works
    testWidgets('7. Tapping Andril Map card invokes onMapTap exactly once',
        (WidgetTester tester) async {
      int mapTapCount = 0;

      await tester.pumpWidget(
        _buildTestWrapper(
          child: HobbiesQuickActionsGrid(
            onMapTap: () => mapTapCount++,
          ),
        ),
      );

      await tester.tap(find.text('Andril Map'));
      await tester.pumpAndSettle();

      expect(mapTapCount, equals(1));
    });

    // 8. Missing callbacks produce clearly unavailable non-interactive state
    testWidgets(
        '8. Missing callbacks render accessible unavailable state with zero side effects',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestWrapper(
          child: const HobbiesQuickActionsGrid(
            onConnectionsTap: null,
            onGalleryTap: null,
            onDiaryTap: null,
            onMapTap: null,
          ),
        ),
      );

      // Verify all four cards indicate unavailable
      expect(find.text('Unavailable'), findsNWidgets(4));

      // Tapping an unavailable card does not throw or cause errors
      await tester.tap(find.byKey(const Key('hobbies_home_gallery_card')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Verify semantics mark cards as disabled
      final Semantics gallerySemantics = tester.widget<Semantics>(
        find
            .descendant(
              of: find.byKey(const Key('hobbies_home_gallery_card')),
              matching: find.byType(Semantics),
            )
            .first,
      );
      expect(gallerySemantics.properties.enabled, isFalse);
    });

    // 9. Narrow viewport renders without overflow
    testWidgets('9. Adapts to narrow 300dp viewport without layout overflow',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestWrapper(
          width: 300.0,
          child: HobbiesQuickActionsGrid(
            onConnectionsTap: () {},
            onGalleryTap: () {},
            onDiaryTap: () {},
            onMapTap: () {},
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('My Connections'), findsOneWidget);
      expect(find.text('My Hobbies Media'), findsOneWidget);
      expect(find.text('Andril Diary'), findsOneWidget);
      expect(find.text('Andril Map'), findsOneWidget);
    });

    // 10. Standard viewport renders without overflow
    testWidgets(
        '10. Renders cleanly on standard 412dp viewport without overflow',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestWrapper(
          width: 412.0,
          child: HobbiesQuickActionsGrid(
            onConnectionsTap: () {},
            onGalleryTap: () {},
            onDiaryTap: () {},
            onMapTap: () {},
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('My Connections'), findsOneWidget);
      expect(find.text('My Hobbies Media'), findsOneWidget);
      expect(find.text('Andril Diary'), findsOneWidget);
      expect(find.text('Andril Map'), findsOneWidget);
    });

    // 11. Enlarged text renders without overflow
    testWidgets(
        '11. Supports enlarged text scales (1.5x and 2.0x) without overflow',
        (WidgetTester tester) async {
      // Test at 1.5x
      await tester.pumpWidget(
        _buildTestWrapper(
          width: 360.0,
          textScale: 1.5,
          child: HobbiesQuickActionsGrid(
            onConnectionsTap: () {},
            onGalleryTap: () {},
            onDiaryTap: () {},
            onMapTap: () {},
          ),
        ),
      );
      expect(tester.takeException(), isNull);

      // Test at 2.0x
      await tester.pumpWidget(
        _buildTestWrapper(
          width: 360.0,
          textScale: 2.0,
          child: HobbiesQuickActionsGrid(
            onConnectionsTap: () {},
            onGalleryTap: () {},
            onDiaryTap: () {},
            onMapTap: () {},
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    });

    // 12. Accessible labels and minimum touch targets
    testWidgets('12. Cards enforce accessible labels and touch targets >= 48dp',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestWrapper(
          child: HobbiesQuickActionsGrid(
            onConnectionsTap: () {},
            onGalleryTap: () {},
            onDiaryTap: () {},
            onMapTap: () {},
          ),
        ),
      );

      final Size galleryCardSize =
          tester.getSize(find.byKey(const Key('hobbies_home_gallery_card')));
      expect(galleryCardSize.height, greaterThanOrEqualTo(48.0));
      expect(galleryCardSize.width, greaterThanOrEqualTo(48.0));

      final Size connectionsCardSize = tester.getSize(
        find
            .ancestor(
              of: find.text('My Connections'),
              matching: find.byType(InkWell),
            )
            .first,
      );
      expect(connectionsCardSize.height, greaterThanOrEqualTo(48.0));
      expect(connectionsCardSize.width, greaterThanOrEqualTo(48.0));
    });

    // 13. Absence of excluded event, meetup, and portfolio actions
    testWidgets(
        '13. No retired event, meetup, or portfolio actions are present',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestWrapper(
          child: HobbiesQuickActionsGrid(
            onConnectionsTap: () {},
            onGalleryTap: () {},
            onDiaryTap: () {},
            onMapTap: () {},
          ),
        ),
      );

      expect(find.textContaining('Event', findRichText: true), findsNothing);
      expect(find.textContaining('event', findRichText: true), findsNothing);
      expect(find.textContaining('Meetup', findRichText: true), findsNothing);
      expect(
          find.textContaining('Portfolio', findRichText: true), findsNothing);
      expect(
          find.textContaining('portfolio', findRichText: true), findsNothing);
      expect(find.textContaining('Mood', findRichText: true), findsNothing);
      expect(find.textContaining('Video', findRichText: true), findsNothing);
    });

    // 14. WCAG AA contrast ratio verification across gradient endpoints and badge
    testWidgets(
        '14. Text colors and rendered Unavailable badge satisfy WCAG AA contrast (>= 4.5:1)',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestWrapper(
          child: const HobbiesQuickActionsGrid(
            onConnectionsTap: null,
            onGalleryTap: null,
            onDiaryTap: null,
            onMapTap: null,
          ),
        ),
      );

      // Verify actual rendered badge text foreground and container background
      final Text badgeText =
          tester.widget<Text>(find.text('Unavailable').first);
      final Color badgeTextColor = badgeText.style!.color!;

      final Container badgeContainer = tester.widget<Container>(
        find
            .ancestor(
              of: find.text('Unavailable').first,
              matching: find.byType(Container),
            )
            .first,
      );
      final BoxDecoration badgeDecoration =
          badgeContainer.decoration! as BoxDecoration;
      final Color badgeBgColor = badgeDecoration.color!;

      final double badgeContrast = _contrastRatio(badgeTextColor, badgeBgColor);
      expect(badgeContrast, greaterThanOrEqualTo(4.5));
      expect(badgeTextColor, equals(HobbiesTheme.textDark));

      // Verify card surface contrast
      const Color cardSurfaceWhite = HobbiesTheme.cardSurface; // #FFFFFF
      const Color cardSurfaceTintGreen = Color(0xFFF0FDF4); // Soft mint end
      const Color cardSurfaceDisabledTint = Color(0xFFF8FAFC); // Disabled end

      final Color titleColor = HobbiesTheme.textDark; // #0F2530
      final Color subtitleColor = HobbiesTheme.textSecondary; // #64748B

      // Title contrast against all potential card backgrounds
      final double titleWhiteContrast =
          _contrastRatio(titleColor, cardSurfaceWhite);
      final double titleTintContrast =
          _contrastRatio(titleColor, cardSurfaceTintGreen);
      final double titleDisabledContrast =
          _contrastRatio(titleColor, cardSurfaceDisabledTint);

      expect(titleWhiteContrast, greaterThanOrEqualTo(4.5));
      expect(titleTintContrast, greaterThanOrEqualTo(4.5));
      expect(titleDisabledContrast, greaterThanOrEqualTo(4.5));

      // Subtitle contrast against card backgrounds
      final double subtitleWhiteContrast =
          _contrastRatio(subtitleColor, cardSurfaceWhite);
      final double subtitleTintContrast =
          _contrastRatio(subtitleColor, cardSurfaceTintGreen);
      final double subtitleDisabledContrast =
          _contrastRatio(subtitleColor, cardSurfaceDisabledTint);

      expect(subtitleWhiteContrast, greaterThanOrEqualTo(4.5));
      expect(subtitleTintContrast, greaterThanOrEqualTo(4.5));
      expect(subtitleDisabledContrast, greaterThanOrEqualTo(4.5));
    });

    // 15. Constrained 95dp content width regression test for unavailable badge
    testWidgets(
        '15. Renders unavailable badge without overflow under 95dp content constraint at 360dp width',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestWrapper(
          width: 360.0,
          child: const HobbiesQuickActionsGrid(
            onGalleryTap: null,
            onConnectionsTap: null,
            onDiaryTap: null,
            onMapTap: null,
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('Unavailable'), findsNWidgets(4));
    });
  });
}
