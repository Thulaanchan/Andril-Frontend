import 'package:flutter/foundation.dart';

/// Filter criteria for Hobbies People Discovery (CF-02, CF-04).
@immutable
class HobbiesDiscoveryFilter {
  /// User-entered textual search query (matches name, bio, or city).
  final String searchQuery;

  /// Selected hobby category or interest tags (e.g., 'Photography', 'Hiking').
  final List<String> selectedTags;

  /// Selected coarse city or location filter.
  final String? selectedCity;

  /// Whether to filter exclusively for verified creator accounts.
  final bool onlyVerified;

  /// Creates a [HobbiesDiscoveryFilter].
  const HobbiesDiscoveryFilter({
    this.searchQuery = '',
    this.selectedTags = const <String>[],
    this.selectedCity,
    this.onlyVerified = false,
  });

  /// The count of non-default active filtering dimensions.
  int get activeFiltersCount {
    int count = 0;
    if (selectedTags.isNotEmpty) {
      count += selectedTags.length;
    }
    if (selectedCity != null && selectedCity!.trim().isNotEmpty) {
      count += 1;
    }
    if (onlyVerified) {
      count += 1;
    }
    return count;
  }

  /// Whether any active filter or search query is currently engaged.
  bool get hasActiveFilters =>
      searchQuery.trim().isNotEmpty || activeFiltersCount > 0;

  /// Creates a copy of this filter with specified properties updated.
  HobbiesDiscoveryFilter copyWith({
    String? searchQuery,
    List<String>? selectedTags,
    String? selectedCity,
    bool? onlyVerified,
    bool clearCity = false,
  }) {
    return HobbiesDiscoveryFilter(
      searchQuery: searchQuery ?? this.searchQuery,
      selectedTags: selectedTags ?? this.selectedTags,
      selectedCity: clearCity ? null : (selectedCity ?? this.selectedCity),
      onlyVerified: onlyVerified ?? this.onlyVerified,
    );
  }

  /// Returns a clean filter instance with all criteria reset to default.
  HobbiesDiscoveryFilter reset() {
    return const HobbiesDiscoveryFilter();
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HobbiesDiscoveryFilter &&
          runtimeType == other.runtimeType &&
          searchQuery == other.searchQuery &&
          listEquals(selectedTags, other.selectedTags) &&
          selectedCity == other.selectedCity &&
          onlyVerified == other.onlyVerified;

  @override
  int get hashCode => Object.hash(
        searchQuery,
        Object.hashAll(selectedTags),
        selectedCity,
        onlyVerified,
      );
}
