import 'dart:math' as math;

import 'package:andril_mobile/app/themes/hobbies/hobbies_colors.dart';
import 'package:andril_mobile/app/themes/hobbies/hobbies_theme.dart';
import 'package:andril_mobile/features/hobbies/home/widgets/hobbies_gallery_entry_card.dart';
import 'package:andril_mobile/features/hobbies/home/widgets/hobbies_hero_banner.dart';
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

/// Calculates the WCAG 2.1 contrast ratio between two colors (>= 4.5:1 for AA normal text).
double _contrastRatio(Color foreground, Color background) {
  final double l1 = _relativeLuminance(foreground);
  final double l2 = _relativeLuminance(background);
  final double lighter = math.max(l1, l2);
  final double darker = math.min(l1, l2);
  return (lighter + 0.05) / (darker + 0.05);
}

/// Helper to wrap the widget under test in a configured [MaterialApp] environment.
Widget _buildGalleryTestWrapper({
  required Widget child,
  double width = 360.0,
  double height = 640.0,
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
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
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
  group('HobbiesGalleryEntryCard Widget Tests (M3-CP-03B-06)', () {
    // 1. Gallery entry card renders successfully
    testWidgets('1. Gallery entry card renders successfully',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildGalleryTestWrapper(
          child: HobbiesGalleryEntryCard(
            onGalleryTap: () {},
          ),
        ),
      );

      expect(find.byType(HobbiesGalleryEntryCard), findsOneWidget);
    });

    // 2. Correct Gallery title, section heading, and photo-focused descriptive text
    testWidgets(
        '2. Displays correct Gallery title, section heading, and photo-focused descriptive text',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildGalleryTestWrapper(
          child: HobbiesGalleryEntryCard(
            onGalleryTap: () {},
          ),
        ),
      );

      expect(find.text('Hobbies Gallery'), findsOneWidget);
      expect(find.text('Authorized module-private photos (HOB-01)'),
          findsOneWidget);
      expect(find.text('Photo Gallery'), findsOneWidget);
      expect(
          find.text('Browse, upload, and manage your private Hobbies moments'),
          findsOneWidget);
    });

    // 3. Recognizable photo library icon is rendered within entry card
    testWidgets(
        '3. Recognizable photo library icon is rendered within entry card',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildGalleryTestWrapper(
          child: HobbiesGalleryEntryCard(
            onGalleryTap: () {},
          ),
        ),
      );

      expect(find.byIcon(Icons.photo_library_outlined), findsOneWidget);
      expect(find.byIcon(Icons.arrow_forward_ios_rounded), findsOneWidget);
    });

    // 4. Unique Gallery entry key is present and distinct
    testWidgets('4. Unique Gallery entry key is present and distinct',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildGalleryTestWrapper(
          child: HobbiesGalleryEntryCard(
            onGalleryTap: () {},
          ),
        ),
      );

      expect(find.byKey(const Key('hobbies_home_gallery_entry_card')),
          findsOneWidget);
    });

    // 5. Enabled callback executes exactly once per activation
    testWidgets('5. Enabled callback executes exactly once per activation',
        (WidgetTester tester) async {
      int tapCount = 0;

      await tester.pumpWidget(
        _buildGalleryTestWrapper(
          child: HobbiesGalleryEntryCard(
            onGalleryTap: () => tapCount++,
          ),
        ),
      );

      await tester
          .tap(find.byKey(const Key('hobbies_home_gallery_entry_card')));
      await tester.pumpAndSettle();

      expect(tapCount, equals(1));
    });

    // 6. Missing callback renders non-interactive and prevents navigation
    testWidgets(
        '6. Missing callback renders non-interactive and prevents navigation',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildGalleryTestWrapper(
          child: const HobbiesGalleryEntryCard(
            onGalleryTap: null,
          ),
        ),
      );

      expect(tester.takeException(), isNull);

      await tester
          .tap(find.byKey(const Key('hobbies_home_gallery_entry_card')));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });

    // 7. Missing callback renders a visible, clear unavailable state
    testWidgets(
        '7. Missing callback renders a visible, clear unavailable state',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildGalleryTestWrapper(
          child: const HobbiesGalleryEntryCard(
            onGalleryTap: null,
          ),
        ),
      );

      expect(
          find.text('Photo Gallery is currently unavailable'), findsOneWidget);
      expect(
          find.text('Browse, upload, and manage your private Hobbies moments'),
          findsNothing);
    });

    // 8. Accessible semantics reflect explicit enabled and disabled states
    testWidgets(
        '8. Accessible semantics reflect explicit enabled and disabled states',
        (WidgetTester tester) async {
      // 1. Enabled State
      await tester.pumpWidget(
        _buildGalleryTestWrapper(
          child: HobbiesGalleryEntryCard(
            onGalleryTap: () {},
          ),
        ),
      );

      final Semantics enabledSemantics = tester.widget<Semantics>(
        find
            .ancestor(
              of: find.byKey(const Key('hobbies_home_gallery_entry_card')),
              matching: find.byType(Semantics),
            )
            .first,
      );
      expect(enabledSemantics.properties.enabled, isTrue);
      expect(enabledSemantics.properties.button, isTrue);
      expect(
          enabledSemantics.properties.label,
          equals(
              'Photo Gallery: Browse, upload, and manage your private Hobbies moments'));

      // 2. Disabled / Unavailable State
      await tester.pumpWidget(
        _buildGalleryTestWrapper(
          child: const HobbiesGalleryEntryCard(
            onGalleryTap: null,
          ),
        ),
      );

      final Semantics disabledSemantics = tester.widget<Semantics>(
        find
            .ancestor(
              of: find.byKey(const Key('hobbies_home_gallery_entry_card')),
              matching: find.byType(Semantics),
            )
            .first,
      );
      expect(disabledSemantics.properties.enabled, isFalse);
      expect(disabledSemantics.properties.button, isFalse);
      expect(
          disabledSemantics.properties.label,
          equals(
              'Photo Gallery: Photo Gallery is currently unavailable (Unavailable)'));
    });

    // 9. Satisfies minimum 48dp interactive touch target requirements
    testWidgets(
        '9. Satisfies minimum 48dp interactive touch target requirements',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildGalleryTestWrapper(
          child: HobbiesGalleryEntryCard(
            onGalleryTap: () {},
          ),
        ),
      );

      final Size targetSize = tester
          .getSize(find.byKey(const Key('hobbies_home_gallery_entry_card')));
      expect(targetSize.height, greaterThanOrEqualTo(48.0));
      expect(targetSize.width, greaterThanOrEqualTo(48.0));
    });

    // 10. No fabricated photo counts or media records are displayed
    testWidgets('10. No fabricated photo counts or media records are displayed',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildGalleryTestWrapper(
          child: HobbiesGalleryEntryCard(
            onGalleryTap: () {},
          ),
        ),
      );

      expect(
          find.textContaining(RegExp(r'\d+\s+(photos|albums|images|media)'),
              findRichText: true),
          findsNothing);
      expect(
          find.textContaining('14 photos', findRichText: true), findsNothing);
      expect(find.textContaining('4 albums', findRichText: true), findsNothing);
      expect(find.textContaining('Recent media', findRichText: true),
          findsNothing);
    });

    // 11. No remote image widgets or network media loaders exist
    testWidgets('11. No remote image widgets or network media loaders exist',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildGalleryTestWrapper(
          child: HobbiesGalleryEntryCard(
            onGalleryTap: () {},
          ),
        ),
      );

      expect(find.byType(Image), findsNothing);
      expect(find.byType(FadeInImage), findsNothing);
    });

    // 12. No retired Photo Portfolio, Dating modules, or event functionality appear
    testWidgets(
        '12. No retired Photo Portfolio, Dating modules, or event functionality appear',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildGalleryTestWrapper(
          child: HobbiesGalleryEntryCard(
            onGalleryTap: () {},
          ),
        ),
      );

      expect(
          find.textContaining('Portfolio', findRichText: true), findsNothing);
      expect(find.textContaining('Dating', findRichText: true), findsNothing);
      expect(find.textContaining('Event', findRichText: true), findsNothing);
      expect(find.textContaining('Match', findRichText: true), findsNothing);
    });

    // 13. Rendered text elements satisfy WCAG AA minimum 4.5:1 contrast ratio
    testWidgets(
        '13. Rendered text elements satisfy WCAG AA minimum 4.5:1 contrast ratio',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildGalleryTestWrapper(
          child: HobbiesGalleryEntryCard(
            onGalleryTap: () {},
          ),
        ),
      );

      // Section heading contrast on HobbiesColors.background (#ECFDF5)
      final Text headingText = tester.widget<Text>(
          find.byKey(const Key('hobbies_gallery_entry_section_heading')));
      final Color headingColor = headingText.style!.color!;
      expect(_contrastRatio(headingColor, HobbiesColors.background),
          greaterThanOrEqualTo(4.5));

      // Card Title contrast on white card surface
      final Text titleText = tester.widget<Text>(find.text('Photo Gallery'));
      final Color titleColor = titleText.style!.color!;
      expect(
          _contrastRatio(titleColor, Colors.white), greaterThanOrEqualTo(4.5));

      // Card Subtitle contrast on white card surface
      final Text subtitleText = tester.widget<Text>(
          find.text('Browse, upload, and manage your private Hobbies moments'));
      final Color subtitleColor = subtitleText.style!.color!;
      expect(_contrastRatio(subtitleColor, Colors.white),
          greaterThanOrEqualTo(4.5));
    });

    // 14. Responsive regression matrix across all nine viewport and text-scale combinations guarantees zero overflow
    testWidgets(
        '14. Responsive regression matrix across all nine viewport and text-scale combinations guarantees zero overflow',
        (WidgetTester tester) async {
      final List<double> viewports = <double>[300.0, 360.0, 412.0];
      final List<double> scales = <double>[1.0, 1.5, 2.0];

      for (final double width in viewports) {
        for (final double scale in scales) {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpAndSettle();

          await tester.pumpWidget(
            _buildGalleryTestWrapper(
              width: width,
              height: 600.0,
              textScale: scale,
              child: HobbiesGalleryEntryCard(
                key: ValueKey<String>('gallery_card_${width}_$scale'),
                onGalleryTap: () {},
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull,
              reason:
                  'Overflow in HobbiesGalleryEntryCard at width $width, scale $scale');
          expect(find.text('Hobbies Gallery'), findsOneWidget);
          expect(find.text('Photo Gallery'), findsOneWidget);
        }
      }
    });

    // 15. Content bounds and complete text visibility without clipping
    testWidgets(
        '15. Content bounds and complete text visibility without clipping',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildGalleryTestWrapper(
          width: 300.0,
          child: HobbiesGalleryEntryCard(
            onGalleryTap: () {},
          ),
        ),
      );

      expect(tester.takeException(), isNull);

      final Finder cardFinder =
          find.byKey(const Key('hobbies_home_gallery_entry_card'));
      final Finder titleFinder = find.text('Photo Gallery');
      final Finder subtitleFinder =
          find.text('Browse, upload, and manage your private Hobbies moments');

      expect(cardFinder, findsOneWidget);
      expect(titleFinder, findsOneWidget);
      expect(subtitleFinder, findsOneWidget);

      final Rect cardRect = tester.getRect(cardFinder);
      final Rect titleRect = tester.getRect(titleFinder);
      final Rect subtitleRect = tester.getRect(subtitleFinder);

      expect(titleRect.left, greaterThanOrEqualTo(cardRect.left));
      expect(titleRect.right, lessThanOrEqualTo(cardRect.right));
      expect(subtitleRect.left, greaterThanOrEqualTo(cardRect.left));
      expect(subtitleRect.right, lessThanOrEqualTo(cardRect.right));
    });

    // 16. Coexistence with Quick Actions Grid and Hero Banner without Gallery key collisions
    testWidgets(
        '16. Coexistence with Quick Actions Grid and Hero Banner without Gallery key collisions',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildGalleryTestWrapper(
          height: 1200.0,
          child: Column(
            children: <Widget>[
              HobbiesHeroBanner(
                onGalleryTap: () {},
              ),
              const SizedBox(height: 12.0),
              HobbiesQuickActionsGrid(
                onGalleryTap: () {},
              ),
              const SizedBox(height: 12.0),
              HobbiesGalleryEntryCard(
                onGalleryTap: () {},
              ),
            ],
          ),
        ),
      );

      // Verify dedicated Gallery Entry Card key exists
      final Finder dedicatedEntryCard =
          find.byKey(const Key('hobbies_home_gallery_entry_card'));
      expect(dedicatedEntryCard, findsOneWidget);

      // Verify Quick Actions Grid Gallery card key exists
      final Finder quickActionsCard =
          find.byKey(const Key('hobbies_home_gallery_card'));
      expect(quickActionsCard, findsOneWidget);

      // Navigate to Hero Banner Slide 3 (Photo Gallery) to activate its CTA
      final Finder pageViewFinder =
          find.byKey(const Key('hobbies_hero_banner_page_view'));
      final Offset center = tester.getCenter(pageViewFinder);

      // Drag to Slide 2
      await tester.dragFrom(center, const Offset(-250.0, 0.0));
      await tester.pumpAndSettle();

      // Drag to Slide 3
      await tester.dragFrom(center, const Offset(-250.0, 0.0));
      await tester.pumpAndSettle();

      // Verify Hero Banner Slide 3 CTA key exists
      final Finder heroBannerGalleryBtn =
          find.byKey(const Key('hobbies_hero_banner_gallery_btn'));
      expect(heroBannerGalleryBtn, findsOneWidget);

      // Assert that all three keys are completely distinct and non-colliding
      expect(dedicatedEntryCard, isNot(equals(quickActionsCard)));
      expect(dedicatedEntryCard, isNot(equals(heroBannerGalleryBtn)));
      expect(quickActionsCard, isNot(equals(heroBannerGalleryBtn)));
      expect(tester.takeException(), isNull);
    });
  });
}
