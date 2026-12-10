import 'package:flutter/material.dart';

import 'package:andril_mobile/app/themes/hobbies/hobbies_theme.dart';
import 'package:andril_mobile/features/hobbies/presentation/widgets/andril_hobbies_scaffold.dart';
import 'package:andril_mobile/features/hobbies/presentation/widgets/hobbies_bottom_nav_bar.dart';
import '../../domain/entities/hobbies_discovery_filter.dart';
import '../../domain/entities/hobbies_discovery_person.dart';
import '../widgets/hobbies_discovery_filter_sheet.dart';
import '../widgets/hobbies_discovery_person_card.dart';
import '../widgets/hobbies_discovery_search_bar.dart';

/// ANDRIL Hobbies People Discovery Screen (CF-02, CF-04, HOB-01).
///
/// Implements creator discovery within the Hobbies module, featuring
/// search by name or coarse city, category taxonomy chip filters, and
/// a responsive two-column creator grid with WCAG AA contrast compliance.
class HobbiesPeopleDiscoveryScreen extends StatefulWidget {
  /// Initial creators list. If omitted or null, no profiles are displayed
  /// (fail-closed integration pending / empty state).
  final List<HobbiesDiscoveryPerson>? initialPeople;

  /// Sample mock creators strictly restricted to test fixtures and preview contexts.
  static const List<HobbiesDiscoveryPerson> samplePreviewPeople = [
    HobbiesDiscoveryPerson(
      id: 'hobbies_creator_01',
      displayName: 'Arjun Perera',
      primaryHobby: 'Photography',
      interests: ['Landscape', 'Analog', 'Street'],
      city: 'Colombo',
      bio: 'Analog photography enthusiast capturing daily urban moments.',
      isVerified: true,
    ),
    HobbiesDiscoveryPerson(
      id: 'hobbies_creator_02',
      displayName: 'Nivetha Raj',
      primaryHobby: 'Hiking',
      interests: ['Camping', 'Trails', 'Outdoors'],
      city: 'Kandy',
      bio: 'Exploring mountain trails and highland nature reserves.',
      isVerified: true,
    ),
    HobbiesDiscoveryPerson(
      id: 'hobbies_creator_03',
      displayName: 'Dilan Silva',
      primaryHobby: 'Pottery',
      interests: ['Ceramics', 'Sculpting', 'Handmade'],
      city: 'Galle',
      bio: 'Working with terracotta and stoneware in southern coast studios.',
      isVerified: false,
    ),
    HobbiesDiscoveryPerson(
      id: 'hobbies_creator_04',
      displayName: 'Tharushi Fernando',
      primaryHobby: 'Painting',
      interests: ['Watercolor', 'Sketching', 'Acrylic'],
      city: 'Colombo',
      bio: 'Expressive watercolor studies inspired by tropical flora.',
      isVerified: true,
    ),
    HobbiesDiscoveryPerson(
      id: 'hobbies_creator_05',
      displayName: 'Marcus Lee',
      primaryHobby: 'Chess',
      interests: ['Strategy', 'Rapid', 'Puzzles'],
      city: 'Negombo',
      bio: 'Rapid chess player enjoying weekend community tournaments.',
      isVerified: false,
    ),
    HobbiesDiscoveryPerson(
      id: 'hobbies_creator_06',
      displayName: 'Elena Rostova',
      primaryHobby: 'Gardening',
      interests: ['Bonsai', 'Herbs', 'Succulents'],
      city: 'Kandy',
      bio: 'Balcony bonsai cultivation and organic botanical crafts.',
      isVerified: false,
    ),
  ];

  /// Initial filter criteria.
  final HobbiesDiscoveryFilter initialFilter;

  /// Callback when user selects a creator card.
  final ValueChanged<String>? onPersonTap;

  /// Callback when user triggers connect for a creator.
  final ValueChanged<String>? onConnectTap;

  /// Callback when user activates the Connections tab segment.
  final VoidCallback? onConnectionsTap;
  final VoidCallback? onClubsTap;
  final bool supportsLocationFilter;
  final bool supportsVerificationFilter;

  /// Callback when user taps back navigation button.
  final VoidCallback? onBackTap;

  /// Callback when user taps a bottom navigation destination.
  final ValueChanged<HobbiesNavTab>? onTabSelected;

  /// Current tab for the bottom navigation bar (defaults to explore).
  final HobbiesNavTab currentTab;

  /// Set of available/enabled navigation destinations for [HobbiesBottomNavBar].
  ///
  /// Defaults to `{HobbiesNavTab.home, HobbiesNavTab.explore}`.
  final Set<HobbiesNavTab> availableNavTabs;

  /// Whether the screen is in an asynchronous loading state.
  final bool isLoading;

  /// Optional error message to display in an error banner.
  final String? errorMessage;

  /// Callback to retry loading on error.
  final VoidCallback? onRetry;

  /// Scroll controller for the main content.
  final ScrollController? scrollController;

  /// Creates a [HobbiesPeopleDiscoveryScreen].
  const HobbiesPeopleDiscoveryScreen({
    super.key,
    this.initialPeople,
    this.initialFilter = const HobbiesDiscoveryFilter(),
    this.onPersonTap,
    this.onConnectTap,
    this.onBackTap,
    this.onConnectionsTap,
    this.onClubsTap,
    this.supportsLocationFilter = true,
    this.supportsVerificationFilter = true,
    this.onTabSelected,
    this.currentTab = HobbiesNavTab.explore,
    this.availableNavTabs = const <HobbiesNavTab>{
      HobbiesNavTab.home,
      HobbiesNavTab.explore,
    },
    this.isLoading = false,
    this.errorMessage,
    this.onRetry,
    this.scrollController,
  });

  @override
  State<HobbiesPeopleDiscoveryScreen> createState() =>
      _HobbiesPeopleDiscoveryScreenState();
}

class _HobbiesPeopleDiscoveryScreenState
    extends State<HobbiesPeopleDiscoveryScreen> {
  late final TextEditingController _searchController;
  late HobbiesDiscoveryFilter _currentFilter;
  late List<HobbiesDiscoveryPerson> _allPeople;

  // 0 = People (Active), 1 = My Connections, 2 = Clubs & Groups
  int _selectedSegmentIndex = 0;

  @override
  void initState() {
    super.initState();
    _currentFilter = widget.initialFilter;
    _searchController = TextEditingController(text: _currentFilter.searchQuery);
    _allPeople = widget.initialPeople ?? const <HobbiesDiscoveryPerson>[];
  }

  @override
  void didUpdateWidget(HobbiesPeopleDiscoveryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialPeople != oldWidget.initialPeople) {
      _allPeople = widget.initialPeople ?? const <HobbiesDiscoveryPerson>[];
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    setState(() {
      _currentFilter = _currentFilter.copyWith(searchQuery: query);
    });
  }

  void _onClearSearch() {
    _searchController.clear();
    setState(() {
      _currentFilter = _currentFilter.copyWith(searchQuery: '');
    });
  }

  void _openFilterSheet() {
    HobbiesDiscoveryFilterSheet.show(
      context,
      initialFilter: _currentFilter,
      supportsLocation: widget.supportsLocationFilter,
      supportsVerification: widget.supportsVerificationFilter,
      availableTags: widget.initialPeople?.expand((person) => person.interests).toSet().toList(),
      onApply: (HobbiesDiscoveryFilter newFilter) {
        setState(() {
          _currentFilter = newFilter;
          _searchController.text = newFilter.searchQuery;
        });
      },
    );
  }

  void _removeTag(String tag) {
    final updatedTags = List<String>.from(_currentFilter.selectedTags)
      ..remove(tag);
    setState(() {
      _currentFilter = _currentFilter.copyWith(selectedTags: updatedTags);
    });
  }

  void _clearCity() {
    setState(() {
      _currentFilter = _currentFilter.copyWith(clearCity: true);
    });
  }

  void _handleConnect(String personId) {
    widget.onConnectTap?.call(personId);
  }

  List<HobbiesDiscoveryPerson> get _filteredPeople {
    final query = _currentFilter.searchQuery.trim().toLowerCase();
    final selectedTags = _currentFilter.selectedTags;
    final selectedCity = widget.supportsLocationFilter ? _currentFilter.selectedCity : null;
    final onlyVerified = widget.supportsVerificationFilter && _currentFilter.onlyVerified;

    return _allPeople.where((person) {
      // 1. Text Query Matching (Name, Primary Hobby, Interests, City)
      if (query.isNotEmpty) {
        final nameMatch = person.displayName.toLowerCase().contains(query);
        final hobbyMatch = person.primaryHobby.toLowerCase().contains(query);
        final cityMatch = person.city.toLowerCase().contains(query);
        final interestMatch = person.interests.any(
          (t) => t.toLowerCase().contains(query),
        );
        if (!nameMatch && !hobbyMatch && !cityMatch && !interestMatch) {
          return false;
        }
      }

      // 2. Category / Interest Tags Matching
      if (selectedTags.isNotEmpty) {
        final matchesAnyTag = selectedTags.any(
          (tag) =>
              person.primaryHobby.equalsIgnoreCase(tag) ||
              person.interests.any((i) => i.equalsIgnoreCase(tag)),
        );
        if (!matchesAnyTag) {
          return false;
        }
      }

      // 3. City Location Matching
      if (selectedCity != null && selectedCity.isNotEmpty) {
        if (!person.city.equalsIgnoreCase(selectedCity)) {
          return false;
        }
      }

      // 4. Verified Only Matching
      if (onlyVerified && !person.isVerified) {
        return false;
      }

      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredPeople;
    final hasActiveFilterCriteria = _currentFilter.hasActiveFilters;

    return AndrilHobbiesScaffold(
      bottomNavigationBar: HobbiesBottomNavBar(
        currentTab: widget.currentTab,
        onTabSelected: widget.onTabSelected,
        availableTabs: widget.availableNavTabs,
      ),
      body: SafeArea(
        top: true,
        bottom: false,
        child: Column(
          children: [
            // Top App Bar with Back & Title
            Padding(
              padding: const EdgeInsets.fromLTRB(16.0, 12.0, 16.0, 8.0),
              child: Row(
                children: [
                  Semantics(
                    label: 'Back to Hobbies Home',
                    button: true,
                    child: IconButton(
                      key: const Key('hobbies_discovery_back_button'),
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        color: HobbiesTheme.textDark,
                        size: 24.0,
                      ),
                      onPressed:
                          widget.onBackTap ??
                          () => Navigator.of(context).maybePop(),
                      splashRadius: 22.0,
                    ),
                  ),
                  const SizedBox(width: 8.0),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Discover People',
                          style: TextStyle(
                            fontSize: 20.0,
                            fontWeight: FontWeight.w800,
                            color: HobbiesTheme.textDark,
                            letterSpacing: -0.3,
                          ),
                        ),
                        Text(
                          'Find hobby people who share your interests',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w400,
                            color: HobbiesTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Search Bar & Filter Trigger
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 4.0,
              ),
              child: HobbiesDiscoverySearchBar(
                controller: _searchController,
                hintText: widget.supportsLocationFilter
                    ? 'Search by name or location'
                    : 'Search hobby people',
                onChanged: _onSearchChanged,
                onClear: _onClearSearch,
                onFilterTap: _openFilterSheet,
                activeFiltersCount: _currentFilter.activeFiltersCount,
              ),
            ),

            // Segmented Tab Selector (People | My Connections | Clubs)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 8.0,
              ),
              child: Container(
                height: 42.0,
                padding: const EdgeInsets.all(3.0),
                decoration: BoxDecoration(
                  color: const Color(0xFFE6FAF4),
                  borderRadius: BorderRadius.circular(12.0),
                  border: Border.all(
                    color: const Color(0xFFCCFBF1),
                    width: 1.0,
                  ),
                ),
                child: Row(
                  children: [
                    _buildSegmentTab(0, 'People'),
                    _buildSegmentTab(1, 'Connections'),
                    _buildSegmentTab(2, 'Clubs & Circles'),
                  ],
                ),
              ),
            ),

            // Active Filters Banner (Chips for active categories and location)
            if (hasActiveFilterCriteria)
              Container(
                height: 38.0,
                margin: const EdgeInsets.only(bottom: 6.0),
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  children: [
                    if (_currentFilter.selectedCity != null)
                      _buildActiveFilterChip(
                        label: 'City: ${_currentFilter.selectedCity}',
                        onDeleted: _clearCity,
                      ),
                    ..._currentFilter.selectedTags.map(
                      (tag) => _buildActiveFilterChip(
                        label: tag,
                        onDeleted: () => _removeTag(tag),
                      ),
                    ),
                    if (_currentFilter.onlyVerified)
                      _buildActiveFilterChip(
                        label: 'Verified Only',
                        onDeleted: () => setState(() {
                          _currentFilter = _currentFilter.copyWith(
                            onlyVerified: false,
                          );
                        }),
                      ),
                  ],
                ),
              ),

            // Error Banner (if error present)
            if (widget.errorMessage != null)
              Container(
                margin: const EdgeInsets.symmetric(
                  horizontal: 16.0,
                  vertical: 4.0,
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12.0,
                  vertical: 8.0,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEE2E2),
                  borderRadius: BorderRadius.circular(10.0),
                  border: Border.all(color: const Color(0xFFFCA5A5)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      color: Color(0xFFDC2626),
                      size: 20.0,
                    ),
                    const SizedBox(width: 8.0),
                    Expanded(
                      child: Text(
                        widget.errorMessage!,
                        style: const TextStyle(
                          color: Color(0xFF991B1B),
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                    if (widget.onRetry != null)
                      TextButton(
                        onPressed: widget.onRetry,
                        child: const Text(
                          'Retry',
                          style: TextStyle(
                            color: Color(0xFF991B1B),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
              ),

            // Main Content Area
            Expanded(
              child: widget.isLoading
                  ? _buildLoadingSkeleton()
                  : (filtered.isEmpty
                        ? _buildEmptyState()
                        : _buildCreatorGrid(filtered)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSegmentTab(int index, String title) {
    final bool isSelected = _selectedSegmentIndex == index;
    return Expanded(
      child: InkWell(
        key: Key('hobbies_discovery_segment_$index'),
        onTap: () {
          if (index == 1 && widget.onConnectionsTap != null) {
            widget.onConnectionsTap!();
            return;
          }
          if (index == 2 && widget.onClubsTap != null) {
            widget.onClubsTap!();
            return;
          }
          setState(() {
            _selectedSegmentIndex = index;
          });
        },
        borderRadius: BorderRadius.circular(10.0),
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFF064E3B) : Colors.transparent,
            borderRadius: BorderRadius.circular(10.0),
          ),
          child: Text(
            title,
            style: TextStyle(
              fontSize: 12.0,
              fontWeight: FontWeight.w700,
              color: isSelected ? Colors.white : const Color(0xFF064E3B),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActiveFilterChip({
    required String label,
    required VoidCallback onDeleted,
  }) {
    return Container(
      margin: const EdgeInsets.only(right: 6.0),
      child: Chip(
        label: Text(label),
        deleteIcon: const Icon(Icons.close_rounded, size: 14.0),
        onDeleted: onDeleted,
        backgroundColor: const Color(0xFFE6FAF4),
        deleteIconColor: const Color(0xFF0F766E),
        labelStyle: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: Color(0xFF0F766E),
        ),
        visualDensity: VisualDensity.compact,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.0),
          side: const BorderSide(color: Color(0xFF99F6E4)),
        ),
      ),
    );
  }

  Widget _buildCreatorGrid(List<HobbiesDiscoveryPerson> people) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double width = constraints.maxWidth;
        // Two columns on standard mobile; adapt on wider layouts
        final int crossAxisCount = width >= 600 ? 3 : 2;

        return GridView.builder(
          key: const Key('hobbies_discovery_grid'),
          controller: widget.scrollController,
          padding: const EdgeInsets.fromLTRB(16.0, 8.0, 16.0, 80.0),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: 12.0,
            mainAxisSpacing: 12.0,
            childAspectRatio: 0.52,
          ),
          itemCount: people.length,
          itemBuilder: (BuildContext context, int index) {
            final person = people[index];

            return HobbiesDiscoveryPersonCard(
              person: person,
              onTap: widget.onPersonTap == null
                  ? null
                  : () => widget.onPersonTap!(person.id),
              onConnect: widget.onConnectTap == null
                  ? null
                  : () => _handleConnect(person.id),
            );
          },
        );
      },
    );
  }

  Widget _buildLoadingSkeleton() {
    return GridView.builder(
      key: const Key('hobbies_discovery_loading_skeleton'),
      padding: const EdgeInsets.all(16.0),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12.0,
        mainAxisSpacing: 12.0,
        childAspectRatio: 0.72,
      ),
      itemCount: 4,
      itemBuilder: (BuildContext context, int index) {
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16.0),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          padding: const EdgeInsets.all(12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44.0,
                height: 44.0,
                decoration: const BoxDecoration(
                  color: Color(0xFFE2E8F0),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(height: 12.0),
              Container(
                width: 90.0,
                height: 14.0,
                decoration: BoxDecoration(
                  color: const Color(0xFFE2E8F0),
                  borderRadius: BorderRadius.circular(4.0),
                ),
              ),
              const SizedBox(height: 6.0),
              Container(
                width: 60.0,
                height: 10.0,
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(4.0),
                ),
              ),
              const Spacer(),
              Container(
                width: double.infinity,
                height: 36.0,
                decoration: BoxDecoration(
                  color: const Color(0xFFE2E8F0),
                  borderRadius: BorderRadius.circular(8.0),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildEmptyState() {
    final bool hasDataSupplied = _allPeople.isNotEmpty;
    final bool hasFilter = _currentFilter.hasActiveFilters;

    return Center(
      key: const Key('hobbies_discovery_empty_state'),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 64.0,
              height: 64.0,
              decoration: const BoxDecoration(
                color: Color(0xFFE6FAF4),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.people_outline_rounded,
                color: Color(0xFF0F766E),
                size: 32.0,
              ),
            ),
            const SizedBox(height: 16.0),
            Text(
              hasDataSupplied
                  ? 'No Creators Found'
                  : 'People discovery unavailable',
              style: const TextStyle(
                fontSize: 17.0,
                fontWeight: FontWeight.w700,
                color: HobbiesTheme.textDark,
              ),
            ),
            const SizedBox(height: 6.0),
            Text(
              hasDataSupplied
                  ? 'Try adjusting your search keywords or clearing active category filters.'
                  : 'Authorized creator profiles are not currently available. Please check back later.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13.0,
                color: HobbiesTheme.textSecondary,
              ),
            ),
            if (hasFilter) ...[
              const SizedBox(height: 16.0),
              OutlinedButton(
                key: const Key('hobbies_discovery_clear_filters_btn'),
                onPressed: () {
                  _searchController.clear();
                  setState(() {
                    _currentFilter = const HobbiesDiscoveryFilter();
                  });
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF064E3B),
                  side: const BorderSide(color: Color(0xFF064E3B)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10.0),
                  ),
                ),
                child: const Text('Reset All Filters'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

extension _StringCaseInsensitive on String {
  bool equalsIgnoreCase(String other) => toLowerCase() == other.toLowerCase();
}
