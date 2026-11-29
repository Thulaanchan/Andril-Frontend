import 'dart:math' as math;

import 'package:andril_mobile/app/themes/hobbies/hobbies_colors.dart';
import 'package:andril_mobile/app/themes/hobbies/hobbies_theme.dart';
import 'package:andril_mobile/features/hobbies/home/widgets/hobbies_flight_points_preview.dart';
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

Widget _buildFpTestWrapper({
  required Widget child,
  double width = 390.0,
  double height = 200.0,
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
  group('HobbiesFlightPointsPreview Component Acceptance Tests (M3-CP-03B-04)',
      () {
    // 1. Flight Points heading and travel icon
    testWidgets('1. Displays flight takeoff icon and balance text',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildFpTestWrapper(
          child: const HobbiesFlightPointsPreview(
            flightPoints: 50,
          ),
        ),
      );

      expect(find.byIcon(Icons.flight_takeoff_rounded), findsOneWidget);
      expect(find.text('50 Flight Points'), findsOneWidget);
    });

    // 2. Null balance displays unavailable state
    testWidgets('2. Null balance displays "Balance Unavailable"',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildFpTestWrapper(
          child: const HobbiesFlightPointsPreview(
            flightPoints: null,
          ),
        ),
      );

      expect(find.text('Balance Unavailable'), findsOneWidget);
      expect(find.textContaining('Flight Points'), findsNothing);
    });

    // 3. Zero balance displays 0 Flight Points
    testWidgets('3. Explicit zero balance displays "0 Flight Points"',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildFpTestWrapper(
          child: const HobbiesFlightPointsPreview(
            flightPoints: 0,
          ),
        ),
      );

      expect(find.text('0 Flight Points'), findsOneWidget);
    });

    // 4. Positive balance displays exact supplied value
    testWidgets('4. Positive balance displays the exact supplied value',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildFpTestWrapper(
          child: const HobbiesFlightPointsPreview(
            flightPoints: 125,
          ),
        ),
      );

      expect(find.text('125 Flight Points'), findsOneWidget);
    });

    // 5. Negative balance is safely suppressed to "Balance Unavailable"
    testWidgets(
        '5. Negative balance is safely suppressed to "Balance Unavailable"',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildFpTestWrapper(
          child: const HobbiesFlightPointsPreview(
            flightPoints: -15,
          ),
        ),
      );

      expect(find.text('Balance Unavailable'), findsOneWidget);
      expect(find.text('-15 Flight Points'), findsNothing);
    });

    // 6. Large balance remains fully visible
    testWidgets(
        '6. Large balance (99999 Flight Points) renders without overflow',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildFpTestWrapper(
          width: 300.0,
          child: const HobbiesFlightPointsPreview(
            flightPoints: 99999,
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('99999 Flight Points'), findsOneWidget);
    });

    // 7. No fabricated default balance
    testWidgets('7. Does not fabricate prototype default values (e.g. 10 FP)',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildFpTestWrapper(
          child: const HobbiesFlightPointsPreview(),
        ),
      );

      expect(find.text('10 Flight Points'), findsNothing);
      expect(find.text('10 FP'), findsNothing);
      expect(find.text('Balance Unavailable'), findsOneWidget);
    });

    // 8. No XP or coin conversion behavior
    testWidgets('8. No XP or coin conversion or mentions appear in preview',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildFpTestWrapper(
          child: const HobbiesFlightPointsPreview(
            flightPoints: 100,
          ),
        ),
      );

      expect(find.textContaining('XP', findRichText: true), findsNothing);
      expect(find.textContaining('Coin', findRichText: true), findsNothing);
    });

    // 9. Accessible balance semantics
    testWidgets('9. Exposes accessible balance semantics',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildFpTestWrapper(
          child: const HobbiesFlightPointsPreview(
            flightPoints: 80,
          ),
        ),
      );

      final Semantics semantics = tester.widget<Semantics>(
        find
            .descendant(
              of: find.byType(HobbiesFlightPointsPreview),
              matching: find.byType(Semantics),
            )
            .first,
      );

      expect(semantics.properties.label,
          equals('Hobbies Flight Points: 80 Flight Points'));
    });

    // 10. Actual rendered text contrast meets WCAG AA (>= 4.5:1)
    testWidgets(
        '10. Actual rendered text contrast meets WCAG AA on capsule background',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildFpTestWrapper(
          child: const HobbiesFlightPointsPreview(
            flightPoints: 45,
          ),
        ),
      );

      const Color capsuleBg = Color(0xFFF0FDF4); // Soft Emerald Background

      final Text balanceText = tester.widget<Text>(
          find.byKey(const Key('hobbies_flight_points_preview_balance')));
      final Color balanceColor = balanceText.style!.color!;

      expect(
          _contrastRatio(balanceColor, capsuleBg), greaterThanOrEqualTo(4.5));
    });

    // 11. Optional tap interaction executes callback
    testWidgets('11. Activating preview executes onTap callback exactly once',
        (WidgetTester tester) async {
      int tapCount = 0;

      await tester.pumpWidget(
        _buildFpTestWrapper(
          child: HobbiesFlightPointsPreview(
            flightPoints: 25,
            onTap: () => tapCount++,
          ),
        ),
      );

      await tester
          .tap(find.byKey(const Key('hobbies_flight_points_preview_inkwell')));
      await tester.pumpAndSettle();

      expect(tapCount, equals(1));
    });

    // 12. Responsive regression across viewports and scales
    testWidgets(
        '12. Renders cleanly across 300dp, 360dp, 412dp with 1.0x, 1.5x, 2.0x text scaling',
        (WidgetTester tester) async {
      final List<double> viewports = <double>[300.0, 360.0, 412.0];
      final List<double> scales = <double>[1.0, 1.5, 2.0];

      for (final double width in viewports) {
        for (final double scale in scales) {
          await tester.pumpWidget(
            _buildFpTestWrapper(
              width: width,
              textScale: scale,
              child: const HobbiesFlightPointsPreview(
                flightPoints: 99999,
              ),
            ),
          );

          expect(tester.takeException(), isNull,
              reason:
                  'Overflow in HobbiesFlightPointsPreview at width $width, scale $scale');
          expect(find.text('99999 Flight Points'), findsOneWidget);
        }
      }
    });
  });
}
