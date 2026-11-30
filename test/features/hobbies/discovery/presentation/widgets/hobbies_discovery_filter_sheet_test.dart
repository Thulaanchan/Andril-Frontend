import 'package:andril_mobile/features/hobbies/discovery/domain/entities/hobbies_discovery_filter.dart';
import 'package:andril_mobile/features/hobbies/discovery/presentation/widgets/hobbies_discovery_filter_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('HobbiesDiscoveryFilterSheet Widget Tests', () {
    testWidgets('renders category tags, city chips, and verified switch',
        (WidgetTester tester) async {
      HobbiesDiscoveryFilter? appliedFilter;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  HobbiesDiscoveryFilterSheet.show(
                    context,
                    initialFilter: const HobbiesDiscoveryFilter(),
                    onApply: (f) => appliedFilter = f,
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.text('Filter Creators'), findsOneWidget);
      expect(find.text('Hobby Categories'), findsOneWidget);
      expect(find.text('Location (City)'), findsOneWidget);
      expect(find.text('Verified Creators Only'), findsOneWidget);

      // Select Photography chip
      final photoChip = find.byKey(const Key('hobbies_filter_chip_Photography'));
      expect(photoChip, findsOneWidget);
      await tester.tap(photoChip);
      await tester.pumpAndSettle();

      // Select City Kandy
      final kandyChip = find.byKey(const Key('hobbies_city_chip_Kandy'));
      expect(kandyChip, findsOneWidget);
      await tester.tap(kandyChip);
      await tester.pumpAndSettle();

      // Toggle verified switch
      final verifiedSwitch = find.byKey(const Key('hobbies_filter_verified_switch'));
      await tester.tap(verifiedSwitch);
      await tester.pumpAndSettle();

      // Tap Apply Filters
      await tester.tap(find.byKey(const Key('hobbies_filter_apply_button')));
      await tester.pumpAndSettle();

      expect(appliedFilter, isNotNull);
      expect(appliedFilter!.selectedTags, contains('Photography'));
      expect(appliedFilter!.selectedCity, equals('Kandy'));
      expect(appliedFilter!.onlyVerified, isTrue);
    });

    testWidgets('reset button clears all selections',
        (WidgetTester tester) async {
      HobbiesDiscoveryFilter? appliedFilter;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  HobbiesDiscoveryFilterSheet.show(
                    context,
                    initialFilter: const HobbiesDiscoveryFilter(
                      selectedTags: ['Hiking'],
                      selectedCity: 'Colombo',
                      onlyVerified: true,
                    ),
                    onApply: (f) => appliedFilter = f,
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      // Tap Reset
      await tester.tap(find.byKey(const Key('hobbies_filter_reset_button')));
      await tester.pumpAndSettle();

      // Tap Apply
      await tester.tap(find.byKey(const Key('hobbies_filter_apply_button')));
      await tester.pumpAndSettle();

      expect(appliedFilter, isNotNull);
      expect(appliedFilter!.selectedTags, isEmpty);
      expect(appliedFilter!.selectedCity, isNull);
      expect(appliedFilter!.onlyVerified, isFalse);
    });
  });
}
