import 'dart:math' as math;

import 'package:andril_mobile/app/themes/hobbies/hobbies_colors.dart';
import 'package:andril_mobile/app/themes/hobbies/hobbies_theme.dart';
import 'package:andril_mobile/features/hobbies/home/widgets/hobbies_app_header.dart';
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

Widget _buildHeaderTestWrapper({
  required Widget child,
  double width = 390.0,
  double height = 200.0,
  double textScale = 1.0,
  Color backgroundColor =
      const Color(0xFF006D77), // Teal wave background simulation
}) {
  return MaterialApp(
    theme: HobbiesTheme.lightTheme,
    home: Scaffold(
      backgroundColor: backgroundColor,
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
              child: child,
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  group('HobbiesAppHeader Component Tests (M3-CP-03B-02)', () {
    // 1. Official logo renders using the registered production asset
    testWidgets(
        '1. Official logo renders using the registered production asset',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildHeaderTestWrapper(
          child: const HobbiesAppHeader(),
        ),
      );

      final Finder imageFinder = find.descendant(
        of: find.byKey(const Key('hobbies_app_header_logo')),
        matching: find.byType(Image),
      );
      expect(imageFinder, findsOneWidget);

      final Image imageWidget = tester.widget<Image>(imageFinder);
      expect(imageWidget.image, isA<AssetImage>());
      final AssetImage assetImage = imageWidget.image as AssetImage;
      expect(assetImage.assetName,
          equals('assets/branding/andril_black_logo.png'));
    });

    // 2. Andril brand title is displayed
    testWidgets('2. Andril brand title is displayed',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildHeaderTestWrapper(
          child: const HobbiesAppHeader(title: 'Andril'),
        ),
      );

      expect(find.text('Andril'), findsOneWidget);
    });

    // 3. Hobbies identity pill is displayed
    testWidgets('3. Hobbies identity pill is displayed',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildHeaderTestWrapper(
          child: const HobbiesAppHeader(modulePill: 'Hobbies'),
        ),
      );

      expect(find.byKey(const Key('hobbies_app_header_module_pill')),
          findsOneWidget);
      expect(find.text('Hobbies'), findsOneWidget);
    });

    // 4. Notification action is displayed
    testWidgets('4. Notification action is displayed',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildHeaderTestWrapper(
          child: const HobbiesAppHeader(),
        ),
      );

      expect(find.byKey(const Key('hobbies_app_header_notifications_button')),
          findsOneWidget);
      expect(find.byIcon(Icons.notifications_none_rounded), findsOneWidget);
    });

    // 5. Enabled notification callback executes exactly once
    testWidgets('5. Enabled notification callback executes exactly once',
        (WidgetTester tester) async {
      int tapCount = 0;

      await tester.pumpWidget(
        _buildHeaderTestWrapper(
          child: HobbiesAppHeader(
            onNotificationTap: () => tapCount++,
          ),
        ),
      );

      await tester.tap(
          find.byKey(const Key('hobbies_app_header_notifications_button')));
      await tester.pumpAndSettle();

      expect(tapCount, equals(1));
    });

    // 6. Missing callback disables notification interaction
    testWidgets('6. Missing callback disables notification interaction',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildHeaderTestWrapper(
          child: const HobbiesAppHeader(
            onNotificationTap: null,
          ),
        ),
      );

      final IconButton button = tester.widget<IconButton>(
          find.byKey(const Key('hobbies_app_header_notifications_button')));
      expect(button.onPressed, isNull);

      // Tapping does not throw or cause errors
      await tester.tap(
          find.byKey(const Key('hobbies_app_header_notifications_button')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    // 7. Disabled action exposes explicit accessibility semantics
    testWidgets('7. Disabled action exposes explicit accessibility semantics',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildHeaderTestWrapper(
          child: const HobbiesAppHeader(
            onNotificationTap: null,
          ),
        ),
      );

      final Semantics buttonSemantics = tester.widget<Semantics>(
        find
            .ancestor(
              of: find
                  .byKey(const Key('hobbies_app_header_notifications_button')),
              matching: find.byType(Semantics),
            )
            .first,
      );

      expect(buttonSemantics.properties.enabled, isFalse);
      expect(buttonSemantics.properties.button, isTrue);
      expect(buttonSemantics.properties.label,
          contains('Notifications (Unavailable)'));
    });

    // 8. Missing unread count hides the badge
    testWidgets('8. Missing unread count hides the badge',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildHeaderTestWrapper(
          child: const HobbiesAppHeader(
            unreadNotificationsCount: null,
          ),
        ),
      );

      expect(find.byKey(const Key('hobbies_app_header_unread_badge')),
          findsNothing);
    });

    // 9. Zero unread count hides the badge
    testWidgets('9. Zero unread count hides the badge',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildHeaderTestWrapper(
          child: const HobbiesAppHeader(
            unreadNotificationsCount: 0,
          ),
        ),
      );

      expect(find.byKey(const Key('hobbies_app_header_unread_badge')),
          findsNothing);
    });

    // 10. Positive unread count displays correctly
    testWidgets('10. Positive unread count displays correctly',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildHeaderTestWrapper(
          child: const HobbiesAppHeader(
            unreadNotificationsCount: 7,
          ),
        ),
      );

      expect(find.byKey(const Key('hobbies_app_header_unread_badge')),
          findsOneWidget);
      expect(find.text('7'), findsOneWidget);
    });

    // 11. Invalid negative count is safely handled
    testWidgets('11. Invalid negative count is safely suppressed without badge',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildHeaderTestWrapper(
          child: const HobbiesAppHeader(
            unreadNotificationsCount: -4,
          ),
        ),
      );

      expect(find.byKey(const Key('hobbies_app_header_unread_badge')),
          findsNothing);
      expect(tester.takeException(), isNull);
    });

    // 12. Large unread count uses a bounded display format
    testWidgets('12. Large unread count uses bounded "99+" format',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildHeaderTestWrapper(
          child: const HobbiesAppHeader(
            unreadNotificationsCount: 142,
          ),
        ),
      );

      expect(find.byKey(const Key('hobbies_app_header_unread_badge')),
          findsOneWidget);
      expect(find.text('99+'), findsOneWidget);
      expect(find.text('142'), findsNothing);
    });

    // 13. Narrow viewport renders without overflow
    testWidgets('13. Adapts to narrow 300dp viewport without layout overflow',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildHeaderTestWrapper(
          width: 300.0,
          child: const HobbiesAppHeader(
            title: 'Andril',
            modulePill: 'Hobbies',
            unreadNotificationsCount: 5,
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('Andril'), findsOneWidget);
      expect(find.text('Hobbies'), findsOneWidget);
      expect(find.text('5'), findsOneWidget);
    });

    // 14. Standard viewport renders without overflow
    testWidgets(
        '14. Renders cleanly on standard 412dp viewport without overflow',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildHeaderTestWrapper(
          width: 412.0,
          child: const HobbiesAppHeader(
            title: 'Andril',
            modulePill: 'Hobbies',
            unreadNotificationsCount: 12,
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('Andril'), findsOneWidget);
      expect(find.text('Hobbies'), findsOneWidget);
      expect(find.text('12'), findsOneWidget);
    });

    // 15. Enlarged text renders without overflow
    testWidgets('15. Supports enlarged text scale up to 2.0x without overflow',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildHeaderTestWrapper(
          width: 360.0,
          textScale: 2.0,
          child: const HobbiesAppHeader(
            title: 'Andril',
            modulePill: 'Hobbies',
            unreadNotificationsCount: 99,
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('Andril'), findsOneWidget);
      expect(find.text('Hobbies'), findsOneWidget);
      expect(find.text('99'), findsOneWidget);
    });

    // 16. Interactive touch target is at least 48dp
    testWidgets('16. Notification action enforces minimum 48dp touch target',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildHeaderTestWrapper(
          child: HobbiesAppHeader(
            onNotificationTap: () {},
          ),
        ),
      );

      final Size buttonSize = tester.getSize(
          find.byKey(const Key('hobbies_app_header_notifications_button')));
      expect(buttonSize.width, greaterThanOrEqualTo(48.0));
      expect(buttonSize.height, greaterThanOrEqualTo(48.0));
    });

    // 17. Actual foreground and background text contrast meets WCAG AA
    testWidgets(
        '17. Actual foreground and background text contrast meets WCAG AA',
        (WidgetTester tester) async {
      // Test dark foreground mode on light background (#ECFDF5)
      await tester.pumpWidget(
        _buildHeaderTestWrapper(
          backgroundColor: HobbiesColors.background,
          child: const HobbiesAppHeader(
            useDarkForeground: true,
            unreadNotificationsCount: 3,
          ),
        ),
      );

      final Text titleText = tester.widget<Text>(find.text('Andril'));
      final Color titleColor = titleText.style!.color!;
      expect(titleColor, equals(HobbiesTheme.textDark));

      final double titleContrast =
          _contrastRatio(titleColor, HobbiesColors.background);
      expect(titleContrast, greaterThanOrEqualTo(4.5));

      // Test badge text contrast (white text on errorColor #DC2626)
      final Text badgeText = tester.widget<Text>(find.text('3'));
      final Color badgeTextColor = badgeText.style!.color!;
      expect(badgeTextColor, equals(Colors.white));

      final Container badgeContainer = tester.widget<Container>(
          find.byKey(const Key('hobbies_app_header_unread_badge')));
      final BoxDecoration badgeDec = badgeContainer.decoration as BoxDecoration;
      final Color badgeBgColor = badgeDec.color!;
      expect(badgeBgColor, equals(HobbiesTheme.errorColor));

      final double badgeContrast = _contrastRatio(badgeTextColor, badgeBgColor);
      expect(badgeContrast, greaterThanOrEqualTo(4.5));

      // Test light foreground on wave header background (default startColor #01999A / endColor #006D77)
      const Color waveEndColor = Color(0xFF006D77);
      final double waveWhiteContrast =
          _contrastRatio(Colors.white, waveEndColor);
      expect(waveWhiteContrast, greaterThanOrEqualTo(4.5));
    });

    // 18. No unrelated module identities or fabricated notification data appear
    testWidgets(
        '18. No unrelated module identities or fabricated notification data appear',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildHeaderTestWrapper(
          child: const HobbiesAppHeader(
            unreadNotificationsCount: null,
          ),
        ),
      );

      // Verify no other module names appear
      expect(find.textContaining('Learning', findRichText: true), findsNothing);
      expect(find.textContaining('Social', findRichText: true), findsNothing);
      expect(find.textContaining('Dating', findRichText: true), findsNothing);

      // Verify no hardcoded prototype default unread count (e.g. 2) appears when count is null
      expect(find.text('2'), findsNothing);
      expect(find.byKey(const Key('hobbies_app_header_unread_badge')),
          findsNothing);
    });

    // 19. Responsive header layout at 300dp width and 2.0x text scale (enabled state with badge)
    testWidgets(
        '19. Header fits 300dp viewport at 2.0x text scale with enabled notifications and badge without overflow',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildHeaderTestWrapper(
          width: 300.0,
          textScale: 2.0,
          child: HobbiesAppHeader(
            title: 'Andril',
            modulePill: 'Hobbies',
            unreadNotificationsCount: 7,
            onNotificationTap: () {},
          ),
        ),
      );

      // Verify no overflow exception was thrown
      expect(tester.takeException(), isNull);

      // Verify branding and pill text widgets are present
      expect(find.text('Andril'), findsOneWidget);
      expect(find.text('Hobbies'), findsOneWidget);
      expect(find.text('7'), findsOneWidget);

      // Verify physical layout bounding boxes to ensure no clipping or overlap
      final Rect headerRect = tester.getRect(find.byType(HobbiesAppHeader));
      final Rect logoRect =
          tester.getRect(find.byKey(const Key('hobbies_app_header_logo')));
      final Rect titleRect = tester.getRect(find.text('Andril'));
      final Rect pillRect = tester
          .getRect(find.byKey(const Key('hobbies_app_header_module_pill')));
      final Rect bellRect = tester.getRect(
          find.byKey(const Key('hobbies_app_header_notifications_button')));

      // Header width matches 300.0 constraint
      expect(headerRect.width, closeTo(300.0, 0.000001));

      // Logo respects 36dp size
      expect(logoRect.width, closeTo(36.0, 0.000001));
      expect(logoRect.height, closeTo(36.0, 0.000001));

      // Interactive notification touch target meets minimum 48x48dp requirement
      final Size bellSize = tester.getSize(
          find.byKey(const Key('hobbies_app_header_notifications_button')));
      expect(bellSize.width, greaterThanOrEqualTo(48.0 - 0.000001));
      expect(bellSize.height, greaterThanOrEqualTo(48.0 - 0.000001));
      expect(bellRect.width, greaterThanOrEqualTo(48.0 - 0.000001));
      expect(bellRect.height, greaterThanOrEqualTo(48.0 - 0.000001));

      // Title and module pill are horizontally contained between logo and bell
      expect(titleRect.left, greaterThanOrEqualTo(logoRect.right - 0.000001));
      expect(
          titleRect.right, lessThanOrEqualTo(bellRect.left + 8.0 + 0.000001));
      expect(pillRect.left, greaterThanOrEqualTo(logoRect.right - 0.000001));
      expect(pillRect.right, lessThanOrEqualTo(bellRect.left + 8.0 + 0.000001));

      // Vertically contained within the header bounds
      expect(titleRect.bottom, lessThanOrEqualTo(headerRect.bottom + 0.000001));
      expect(pillRect.bottom, lessThanOrEqualTo(headerRect.bottom + 0.000001));
    });

    // 20. Responsive header layout at 300dp width and 2.0x text scale (disabled notifications)
    testWidgets(
        '20. Header fits 300dp viewport at 2.0x text scale with disabled notifications without overflow',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildHeaderTestWrapper(
          width: 300.0,
          textScale: 2.0,
          child: const HobbiesAppHeader(
            title: 'Andril',
            modulePill: 'Hobbies',
            unreadNotificationsCount: null,
            onNotificationTap: null,
          ),
        ),
      );

      // Zero layout overflow
      expect(tester.takeException(), isNull);

      // Wordmark and module identity are both visible
      expect(find.text('Andril'), findsOneWidget);
      expect(find.text('Hobbies'), findsOneWidget);
      expect(find.byKey(const Key('hobbies_app_header_unread_badge')),
          findsNothing);

      // Verify semantics label reflects disabled state
      final Semantics buttonSemantics = tester.widget<Semantics>(
        find
            .ancestor(
              of: find
                  .byKey(const Key('hobbies_app_header_notifications_button')),
              matching: find.byType(Semantics),
            )
            .first,
      );
      expect(buttonSemantics.properties.enabled, isFalse);
      expect(buttonSemantics.properties.label,
          equals('Notifications (Unavailable)'));

      // Verify touch target remains at least 48x48dp even when disabled
      final Size bellSize = tester.getSize(
          find.byKey(const Key('hobbies_app_header_notifications_button')));
      expect(bellSize.width, greaterThanOrEqualTo(48.0 - 0.000001));
      expect(bellSize.height, greaterThanOrEqualTo(48.0 - 0.000001));

      // Verify title and pill containment
      final Rect headerRect = tester.getRect(find.byType(HobbiesAppHeader));
      final Rect titleRect = tester.getRect(find.text('Andril'));
      final Rect pillRect = tester
          .getRect(find.byKey(const Key('hobbies_app_header_module_pill')));

      expect(titleRect.left, greaterThanOrEqualTo(headerRect.left - 0.000001));
      expect(pillRect.left, greaterThanOrEqualTo(headerRect.left - 0.000001));
      expect(titleRect.right, lessThanOrEqualTo(headerRect.right + 0.000001));
      expect(pillRect.right, lessThanOrEqualTo(headerRect.right + 0.000001));
    });
  });
}
