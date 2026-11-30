import 'package:andril_mobile/features/hobbies/discovery/domain/entities/hobbies_discovery_filter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('HobbiesDiscoveryFilter Entity Tests', () {
    test('default filter has zero active count and hasActiveFilters is false', () {
      const filter = HobbiesDiscoveryFilter();

      expect(filter.searchQuery, isEmpty);
      expect(filter.selectedTags, isEmpty);
      expect(filter.selectedCity, isNull);
      expect(filter.onlyVerified, isFalse);
      expect(filter.activeFiltersCount, equals(0));
      expect(filter.hasActiveFilters, isFalse);
    });

    test('calculates activeFiltersCount correctly across dimensions', () {
      const filter = HobbiesDiscoveryFilter(
        selectedTags: ['Photography', 'Hiking'],
        selectedCity: 'Kandy',
        onlyVerified: true,
      );

      // 2 tags + 1 city + 1 verified = 4
      expect(filter.activeFiltersCount, equals(4));
      expect(filter.hasActiveFilters, isTrue);
    });

    test('search query alone marks hasActiveFilters as true', () {
      const filter = HobbiesDiscoveryFilter(searchQuery: 'Arjun');

      expect(filter.activeFiltersCount, equals(0));
      expect(filter.hasActiveFilters, isTrue);
    });

    test('copyWith and reset work as expected', () {
      const filter = HobbiesDiscoveryFilter(
        searchQuery: 'test',
        selectedTags: ['Pottery'],
        selectedCity: 'Galle',
        onlyVerified: true,
      );

      final updated = filter.copyWith(clearCity: true);
      expect(updated.selectedCity, isNull);
      expect(updated.selectedTags, equals(['Pottery']));

      final resetFilter = updated.reset();
      expect(resetFilter.hasActiveFilters, isFalse);
      expect(resetFilter.activeFiltersCount, equals(0));
    });
  });
}
