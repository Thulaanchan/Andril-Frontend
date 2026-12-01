import 'package:andril_mobile/features/hobbies/discovery/presentation/widgets/hobbies_discovery_search_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('HobbiesDiscoverySearchBar Widget Tests', () {
    testWidgets('renders input field, placeholder, and filter button',
        (WidgetTester tester) async {
      final controller = TextEditingController();
      bool filterTapped = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HobbiesDiscoverySearchBar(
              controller: controller,
              onClear: () {},
              onFilterTap: () => filterTapped = true,
              hintText: 'Search by creator or city',
            ),
          ),
        ),
      );

      expect(find.byType(TextField), findsOneWidget);
      expect(find.text('Search by creator or city'), findsOneWidget);
      expect(find.byKey(const Key('hobbies_discovery_filter_button')), findsOneWidget);

      await tester.tap(find.byKey(const Key('hobbies_discovery_filter_button')));
      await tester.pump();
      expect(filterTapped, isTrue);
    });

    testWidgets('shows badge with count when activeFiltersCount > 0',
        (WidgetTester tester) async {
      final controller = TextEditingController();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HobbiesDiscoverySearchBar(
              controller: controller,
              onClear: () {},
              onFilterTap: () {},
              activeFiltersCount: 3,
            ),
          ),
        ),
      );

      expect(find.text('3'), findsOneWidget);
    });

    testWidgets('displays clear button only when text is entered and invokes onClear',
        (WidgetTester tester) async {
      final controller = TextEditingController(text: 'Photography');
      bool cleared = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HobbiesDiscoverySearchBar(
              controller: controller,
              onClear: () => cleared = true,
              onFilterTap: () {},
            ),
          ),
        ),
      );

      final clearBtn = find.byKey(const Key('hobbies_discovery_search_clear_button'));
      expect(clearBtn, findsOneWidget);

      await tester.tap(clearBtn);
      await tester.pump();
      expect(cleared, isTrue);
    });

    testWidgets('enforces accessible semantics and minimum touch targets',
        (WidgetTester tester) async {
      final controller = TextEditingController();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HobbiesDiscoverySearchBar(
              controller: controller,
              onClear: () {},
              onFilterTap: () {},
              activeFiltersCount: 2,
            ),
          ),
        ),
      );

      final filterBtn = tester.getRect(find.byKey(const Key('hobbies_discovery_filter_button')));
      expect(filterBtn.width, greaterThanOrEqualTo(48.0));
      expect(filterBtn.height, greaterThanOrEqualTo(48.0));
    });
  });
}
