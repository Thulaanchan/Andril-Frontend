import 'dart:math' as math;

import 'package:andril_mobile/app/themes/hobbies/hobbies_colors.dart';
import 'package:andril_mobile/app/themes/hobbies/hobbies_theme.dart';
import 'package:andril_mobile/features/hobbies/home/widgets/hobbies_xp_card.dart';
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

Widget _buildXpTestWrapper({
  required Widget child,
  double width = 390.0,
  double height = 300.0,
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
  group('HobbiesXpCard Component Acceptance Tests (M3-CP-03B-04)', () {
    // 1. Correct Hobbies XP heading and icon
    testWidgets('1. Displays Hobbies XP heading and bolt icon',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildXpTestWrapper(
          child: const HobbiesXpCard(
            currentXp: 500,
            targetXp: 1000,
            level: 2,
          ),
        ),
      );

      expect(find.text('Hobbies XP'), findsOneWidget);
      expect(find.byIcon(Icons.bolt_rounded), findsOneWidget);
    });

    // 2. Missing values display unavailable state
    testWidgets('2. Missing XP values display "XP Unavailable"',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildXpTestWrapper(
          child: const HobbiesXpCard(
            currentXp: null,
            targetXp: null,
          ),
        ),
      );

      expect(find.text('XP Unavailable'), findsOneWidget);
      expect(
          find.byKey(const Key('hobbies_xp_card_level_badge')), findsNothing);
    });

    // 3. Valid XP and level values display correctly
    testWidgets('3. Valid XP and level values display correctly',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildXpTestWrapper(
          child: const HobbiesXpCard(
            currentXp: 1420,
            targetXp: 2000,
            level: 4,
          ),
        ),
      );

      expect(find.text('1420 / 2000 XP'), findsOneWidget);
      expect(find.text('Level 4'), findsOneWidget);
    });

    // 4. Explicit zero XP is handled correctly
    testWidgets('4. Explicit zero XP displays "0 / 1000 XP"',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildXpTestWrapper(
          child: const HobbiesXpCard(
            currentXp: 0,
            targetXp: 1000,
            level: 1,
          ),
        ),
      );

      expect(find.text('0 / 1000 XP'), findsOneWidget);
      expect(find.text('Level 1'), findsOneWidget);
    });

    // 5. Correct progress fraction for valid test-only inputs
    testWidgets('5. Correct progress fraction renders in FractionallySizedBox',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildXpTestWrapper(
          child: const HobbiesXpCard(
            currentXp: 750,
            targetXp: 1000,
          ),
        ),
      );

      final FractionallySizedBox progressWidget = tester
          .widget<FractionallySizedBox>(find.byType(FractionallySizedBox));
      expect(progressWidget.widthFactor, closeTo(0.75, 0.001));
    });

    // 6. Negative XP is safely handled as unavailable
    testWidgets('6. Negative current XP displays "XP Unavailable"',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildXpTestWrapper(
          child: const HobbiesXpCard(
            currentXp: -50,
            targetXp: 1000,
          ),
        ),
      );

      expect(find.text('XP Unavailable'), findsOneWidget);
      expect(find.text('-50 / 1000 XP'), findsNothing);
    });

    // 7. Invalid or zero target does not cause division by zero
    testWidgets(
        '7. Zero or negative target XP does not crash and defaults progress to 0.0',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildXpTestWrapper(
          child: const HobbiesXpCard(
            currentXp: 100,
            targetXp: 0,
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('XP Unavailable'), findsOneWidget);

      final FractionallySizedBox progressWidget = tester
          .widget<FractionallySizedBox>(find.byType(FractionallySizedBox));
      expect(progressWidget.widthFactor, equals(0.0));
    });

    // 8. Over-target progress is safely bounded to 1.0
    testWidgets(
        '8. Over-target progress (current > target) is safely clamped to 1.0',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildXpTestWrapper(
          child: const HobbiesXpCard(
            currentXp: 2500,
            targetXp: 2000,
          ),
        ),
      );

      final FractionallySizedBox progressWidget = tester
          .widget<FractionallySizedBox>(find.byType(FractionallySizedBox));
      expect(progressWidget.widthFactor, equals(1.0));
      expect(find.text('2500 / 2000 XP'), findsOneWidget);
    });

    // 9. Missing or invalid level does not fabricate a level
    testWidgets('9. Missing or non-positive level safely omits Level badge',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildXpTestWrapper(
          child: const HobbiesXpCard(
            currentXp: 500,
            targetXp: 1000,
            level: 0,
          ),
        ),
      );

      expect(
          find.byKey(const Key('hobbies_xp_card_level_badge')), findsNothing);
      expect(find.text('Level 0'), findsNothing);
    });

    // 10. Large values remain fully visible
    testWidgets('10. Large XP values (e.g. 999999 / 1000000 XP) render cleanly',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildXpTestWrapper(
          width: 320.0,
          child: const HobbiesXpCard(
            currentXp: 999999,
            targetXp: 1000000,
            level: 99,
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('999999 / 1000000 XP'), findsOneWidget);
      expect(find.text('Level 99'), findsOneWidget);

      // Verify that the counter text is fully inside the card and not clipped
      final Finder cardFinder = find.byType(HobbiesXpCard);
      final Finder counterFinder =
          find.byKey(const Key('hobbies_xp_card_counter'));
      final Rect cardRect = tester.getRect(cardFinder);
      final Rect counterRect = tester.getRect(counterFinder);

      expect(counterRect.right, lessThanOrEqualTo(cardRect.right + 0.1));
      expect(counterRect.left, greaterThanOrEqualTo(cardRect.left - 0.1));
    });

    // 11. Accessible progress semantics
    testWidgets('11. Exposes accessible semantics label and value',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildXpTestWrapper(
          child: const HobbiesXpCard(
            currentXp: 500,
            targetXp: 1000,
            level: 3,
          ),
        ),
      );

      final Semantics semantics = tester.widget<Semantics>(
        find
            .descendant(
              of: find.byType(HobbiesXpCard),
              matching: find.byType(Semantics),
            )
            .first,
      );

      expect(semantics.properties.label, contains('Hobbies XP Progress'));
      expect(semantics.properties.label, contains('50 percent complete'));
      expect(semantics.properties.label, contains('Level 3'));
      expect(semantics.properties.value, equals('50%'));
    });

    // 12. Actual rendered text contrast meets WCAG AA (>= 4.5:1)
    testWidgets(
        '12. Actual rendered text contrast meets WCAG AA on white card background',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildXpTestWrapper(
          child: const HobbiesXpCard(
            currentXp: 1200,
            targetXp: 2000,
            level: 3,
          ),
        ),
      );

      // Check title color contrast
      final Text titleText = tester.widget<Text>(find.text('Hobbies XP'));
      final Color titleColor = titleText.style!.color!;
      expect(
          _contrastRatio(titleColor, Colors.white), greaterThanOrEqualTo(4.5));

      // Check level badge color contrast on badge background
      final Text levelText = tester.widget<Text>(find.text('Level 3'));
      final Color levelTextColor = levelText.style!.color!;
      const Color levelBadgeBg = Color(0xFFDCFCE7);
      expect(_contrastRatio(levelTextColor, levelBadgeBg),
          greaterThanOrEqualTo(4.5));

      // Check counter color contrast on white background
      final Text counterText = tester.widget<Text>(find.text('1200 / 2000 XP'));
      final Color counterColor = counterText.style!.color!;
      expect(_contrastRatio(counterColor, Colors.white),
          greaterThanOrEqualTo(4.5));
    });

    // 13. Optional tap interaction executes callback
    testWidgets('13. Activating card executes onTap callback exactly once',
        (WidgetTester tester) async {
      int tapCount = 0;

      await tester.pumpWidget(
        _buildXpTestWrapper(
          child: HobbiesXpCard(
            currentXp: 400,
            targetXp: 800,
            onTap: () => tapCount++,
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('hobbies_xp_card_inkwell')));
      await tester.pumpAndSettle();

      expect(tapCount, equals(1));
    });

    // 14. Responsive regression across viewports and scales
    testWidgets(
        '14. Renders cleanly across 300dp, 360dp, 412dp with 1.0x, 1.5x, 2.0x text scaling',
        (WidgetTester tester) async {
      final List<double> viewports = <double>[300.0, 360.0, 412.0];
      final List<double> scales = <double>[1.0, 1.5, 2.0];

      for (final double width in viewports) {
        for (final double scale in scales) {
          // Unmount previous instance to ensure complete state isolation
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpAndSettle();

          await tester.pumpWidget(
            _buildXpTestWrapper(
              width: width,
              textScale: scale,
              child: HobbiesXpCard(
                key: ValueKey<String>('xp_card_${width}_$scale'),
                currentXp: 1420,
                targetXp: 2000,
                level: 4,
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull,
              reason:
                  'Overflow in HobbiesXpCard at width $width, scale $scale');
          expect(find.text('Hobbies XP'), findsOneWidget);
          expect(find.text('Level 4'), findsOneWidget);
          expect(find.text('1420 / 2000 XP'), findsOneWidget);

          // Verify text elements stay within card bounds
          final Rect cardRect = tester.getRect(find.byType(HobbiesXpCard));
          final Rect counterRect =
              tester.getRect(find.byKey(const Key('hobbies_xp_card_counter')));
          expect(counterRect.right, lessThanOrEqualTo(cardRect.right + 0.1),
              reason: 'Counter clipped at width $width, scale $scale');
        }
      }
    });
  });
}
