import 'package:flutter/material.dart';

import 'package:andril_mobile/app/themes/hobbies/hobbies_theme.dart';
import 'package:andril_mobile/features/hobbies/presentation/widgets/andril_hobbies_scaffold.dart';
import 'package:andril_mobile/features/hobbies/presentation/widgets/hobbies_bottom_nav_bar.dart';
import '../../domain/entities/hobbies_club.dart';
import '../widgets/hobbies_club_card.dart';
import '../widgets/hobbies_clubs_tab_selector.dart';

/// Presentation state options for [HobbiesClubsDiscoveryScreen].
enum HobbiesClubsState {
  /// Screen data is available and ready for presentation.
  ready,

  /// Screen is in an asynchronous loading state.
  loading,

  /// Error state displaying message and retry action.
  error,

  /// Access denied when user discovery or module permission is restricted.
  accessDenied,
}

/// Standalone Hobbies Clubs Discovery Screen (CF-06, CF-07, BRD v2.4-R1 §07.1).
///
/// Features:
/// 1. Top header with back button, module identity, and optional create CTA.
/// 2. Segmented tab selector: Discover Clubs vs My Clubs with nullable counts.
/// 3. Dynamic search input matching by name, tag, city/location, or category.
/// 4. Category filter chips for quick taxonomy filtering.
/// 5. Complete presentation states: ready, loading, error, accessDenied, empty,
///    partial tab unavailability, and integration pending.
/// 6. Decoupled navigation and action callbacks without fake local mutations.
/// 7. Overflow-free responsive layouts across 320dp, 390dp, and 412dp viewports.
class HobbiesClubsDiscoveryScreen extends StatefulWidget {
  /// Initial discoverable clubs list. If null and [initialMyClubs] is null,
  /// renders the integration-pending state.
  final List<HobbiesClub>? initialDiscoverableClubs;

  /// Initial list of clubs joined by the current user.
  final List<HobbiesClub>? initialMyClubs;

  /// Overall presentation state of the screen.
  final HobbiesClubsState state;

  /// Optional error message to display in an error state.
  final String? errorMessage;

  /// Callback to retry loading on error.
  final VoidCallback? onRetry;

  /// Callback when user taps back navigation button.
  final VoidCallback? onBackTap;

  /// Callback when user taps the Create club button.
  final VoidCallback? onCreateClubTap;

  /// Callback when user selects a bottom navigation destination.
  final ValueChanged<HobbiesNavTab>? onTabSelected;

  /// Current tab for the bottom navigation bar (defaults to clubs).
  final HobbiesNavTab currentTab;

  /// Set of available/enabled navigation destinations for [HobbiesBottomNavBar].
  final Set<HobbiesNavTab> availableNavTabs;

  /// Callback when user selects a club card.
  final ValueChanged<String>? onClubTap;

  /// Callback when user activates an action on a club card.
  final ValueChanged<String>? onClubActionTap;

  /// Sample mock clubs strictly restricted to test fixtures and preview contexts.
  static const List<HobbiesClub> samplePreviewClubs =
      HobbiesClub.samplePreviewClubs;

  /// Sample mock my clubs strictly restricted to test fixtures and preview contexts.
  static const List<HobbiesClub> samplePreviewMyClubs =
      HobbiesClub.samplePreviewMyClubs;

  const HobbiesClubsDiscoveryScreen({
    super.key,
    this.initialDiscoverableClubs,
    this.initialMyClubs,
    this.state = HobbiesClubsState.ready,
    this.errorMessage,
    this.onRetry,
    this.onBackTap,
    this.onCreateClubTap,
    this.onTabSelected,
    this.currentTab = HobbiesNavTab.clubs,
    this.availableNavTabs = const <HobbiesNavTab>{
      HobbiesNavTab.home,
      HobbiesNavTab.explore,
      HobbiesNavTab.clubs,
    },
    this.onClubTap,
    this.onClubActionTap,
  });

  @override
  State<HobbiesClubsDiscoveryScreen> createState() =>
      _HobbiesClubsDiscoveryScreenState();
}

class _HobbiesClubsDiscoveryScreenState
    extends State<HobbiesClubsDiscoveryScreen> {
  late final TextEditingController _searchController;
  List<HobbiesClub>? _discoverableClubs;
  List<HobbiesClub>? _myClubs;
  int _selectedTabIndex = 0; // 0 = Discover Clubs, 1 = My Clubs
  String _searchQuery = '';
  String? _selectedCategory;

  static const List<String> _defaultCategories = <String>[
    'Photography',
    'Outdoors',
    'Art & Craft',
    'Music & Sound',
    'Gardening',
    'Sports & Fitness',
    'Technology',
    'Reading & Writing',
  ];

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _discoverableClubs = widget.initialDiscoverableClubs;
    _myClubs = widget.initialMyClubs;
  }

  @override
  void didUpdateWidget(HobbiesClubsDiscoveryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialDiscoverableClubs != oldWidget.initialDiscoverableClubs) {
      _discoverableClubs = widget.initialDiscoverableClubs;
    }
    if (widget.initialMyClubs != oldWidget.initialMyClubs) {
      _myClubs = widget.initialMyClubs;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool get _isDiscoverAvailable => _discoverableClubs != null;
  bool get _isMyClubsAvailable => _myClubs != null;
  bool get _isAnyDataAvailable => _isDiscoverAvailable || _isMyClubsAvailable;
  bool get _isActiveTabAvailable =>
      _selectedTabIndex == 0 ? _isDiscoverAvailable : _isMyClubsAvailable;

  List<HobbiesClub> get _activeRawList {
    if (_selectedTabIndex == 0) {
      return _discoverableClubs ?? const <HobbiesClub>[];
    }
    return _myClubs ?? const <HobbiesClub>[];
  }

  List<HobbiesClub> get _filteredClubs {
    if (!_isActiveTabAvailable) {
      return const <HobbiesClub>[];
    }

    List<HobbiesClub> result = _activeRawList;

    if (_selectedCategory != null && _selectedTabIndex == 0) {
      result = result
          .where((c) =>
              c.category.toLowerCase() == _selectedCategory!.toLowerCase())
          .toList();
    }

    if (_searchQuery.trim().isNotEmpty) {
      final String query = _searchQuery.trim().toLowerCase();
      result = result.where((c) {
        final bool matchesName = c.name.toLowerCase().contains(query);
        final bool matchesCategory = c.category.toLowerCase().contains(query);
        final bool matchesLocation =
            c.location?.toLowerCase().contains(query) ?? false;
        final bool matchesTag =
            c.tags.any((tag) => tag.toLowerCase().contains(query));
        return matchesName || matchesCategory || matchesLocation || matchesTag;
      }).toList();
    }

    return result;
  }

  @override
  Widget build(BuildContext context) {
    return AndrilHobbiesScaffold(
      bottomNavigationBar: HobbiesBottomNavBar(
        currentTab: widget.currentTab,
        onTabSelected: widget.onTabSelected,
        availableTabs: widget.availableNavTabs,
      ),
      body: SafeArea(
        child: Column(
          children: <Widget>[
            // Top Header
            _buildHeader(),

            // Pinned Controls (rendered when at least one list is authorized)
            if (_isAnyDataAvailable && widget.state == HobbiesClubsState.ready)
              _buildControls(),

            // Main Body Content
            Expanded(
              child: _buildBody(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final bool isCreateEnabled = widget.onCreateClubTap != null;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: Color(0xFFE2E8F0)),
        ),
      ),
      child: Row(
        children: <Widget>[
          if (widget.onBackTap != null)
            IconButton(
              key: const Key('hobbies_clubs_back_button'),
              icon: const Icon(Icons.arrow_back_rounded,
                  color: HobbiesTheme.textDark),
              tooltip: 'Back',
              onPressed: widget.onBackTap,
            ),
          const SizedBox(width: 4.0),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  'Hobbies Clubs Directory',
                  style: TextStyle(
                    fontSize: 18.0,
                    fontWeight: FontWeight.w800,
                    color: HobbiesTheme.textDark,
                    letterSpacing: -0.3,
                  ),
                ),
                SizedBox(height: 2.0),
                Text(
                  'Connect with fellow hobbyists in public communities or private circles.',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: HobbiesTheme.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8.0),
          Semantics(
            button: true,
            enabled: isCreateEnabled,
            label: 'Create club',
            child: ElevatedButton.icon(
              key: const Key('hobbies_clubs_create_button'),
              onPressed: widget.onCreateClubTap,
              icon: const Icon(Icons.add_rounded, size: 16.0),
              label: const Text(
                'Create',
                style: TextStyle(fontSize: 12.0, fontWeight: FontWeight.w700),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF064E3B),
                foregroundColor: Colors.white,
                disabledBackgroundColor: const Color(0xFFE2E8F0),
                disabledForegroundColor: const Color(0xFF94A3B8),
                elevation: 0,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10.0),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControls() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16.0, 12.0, 16.0, 6.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          // Tab Selector with nullable counts (never fabricates 0 when null)
          HobbiesClubsTabSelector(
            selectedIndex: _selectedTabIndex,
            discoverCount: _discoverableClubs?.length,
            myClubsCount: _myClubs?.length,
            onTabSelected: (index) {
              setState(() {
                _selectedTabIndex = index;
              });
            },
          ),

          // Search & category controls shown only when active tab data is available
          if (_isActiveTabAvailable) ...[
            const SizedBox(height: 10.0),
            _buildSearchBar(),
            if (_selectedTabIndex == 0) ...[
              const SizedBox(height: 8.0),
              _buildCategorySelector(),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      height: 44.0,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.0),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12.0),
      child: Row(
        children: <Widget>[
          const Icon(
            Icons.search_rounded,
            size: 18.0,
            color: HobbiesTheme.textSecondary,
          ),
          const SizedBox(width: 8.0),
          Expanded(
            child: TextField(
              key: const Key('hobbies_clubs_search_input'),
              controller: _searchController,
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
              style: const TextStyle(
                fontSize: 13.0,
                color: HobbiesTheme.textDark,
              ),
              decoration: const InputDecoration(
                hintText: 'Search clubs by name, tag, or city...',
                hintStyle: TextStyle(
                  fontSize: 13.0,
                  color: HobbiesTheme.textSecondary,
                ),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          if (_searchQuery.isNotEmpty)
            GestureDetector(
              key: const Key('hobbies_clubs_clear_search_button'),
              onTap: () {
                _searchController.clear();
                setState(() {
                  _searchQuery = '';
                });
              },
              child: const Icon(
                Icons.clear_rounded,
                size: 16.0,
                color: HobbiesTheme.textSecondary,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCategorySelector() {
    return SizedBox(
      height: 34.0,
      child: ListView(
        scrollDirection: Axis.horizontal,
        physics: const ClampingScrollPhysics(),
        children: <Widget>[
          _buildCategoryChip(
            label: 'All Categories',
            isSelected: _selectedCategory == null,
            onTap: () {
              setState(() {
                _selectedCategory = null;
              });
            },
          ),
          ..._defaultCategories.map((cat) {
            final bool isSelected = _selectedCategory == cat;
            return _buildCategoryChip(
              label: cat,
              isSelected: isSelected,
              onTap: () {
                setState(() {
                  _selectedCategory = isSelected ? null : cat;
                });
              },
            );
          }),
        ],
      ),
    );
  }

  Widget _buildCategoryChip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final String keySuffix = label.toLowerCase().replaceAll(' ', '_');
    return Padding(
      padding: const EdgeInsets.only(right: 6.0),
      child: InkWell(
        key: Key('hobbies_clubs_category_$keySuffix'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(18.0),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 6.0),
          decoration: BoxDecoration(
            color:
                isSelected ? const Color(0xFF064E3B) : const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(18.0),
            border: Border.all(
              color: isSelected
                  ? const Color(0xFF064E3B)
                  : const Color(0xFFE2E8F0),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11.0,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              color: isSelected ? Colors.white : HobbiesTheme.textDark,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    switch (widget.state) {
      case HobbiesClubsState.loading:
        return _buildLoadingSkeleton();
      case HobbiesClubsState.error:
        return _buildErrorState();
      case HobbiesClubsState.accessDenied:
        return _buildAccessDeniedState();
      case HobbiesClubsState.ready:
        if (!_isAnyDataAvailable) {
          return _buildIntegrationPendingState();
        }
        return _buildClubsList();
    }
  }

  Widget _buildClubsList() {
    // Fail-closed partial availability check (D07): never show empty state when
    // the active tab's list is null/unavailable.
    if (_selectedTabIndex == 0 && !_isDiscoverAvailable) {
      return _buildTabUnavailableState(
        'Discover Clubs',
        key: const Key('hobbies_clubs_discover_unavailable_state'),
      );
    }
    if (_selectedTabIndex == 1 && !_isMyClubsAvailable) {
      return _buildTabUnavailableState(
        'My Clubs',
        key: const Key('hobbies_clubs_my_clubs_unavailable_state'),
      );
    }

    final List<HobbiesClub> clubs = _filteredClubs;

    if (clubs.isEmpty) {
      if (_searchQuery.trim().isNotEmpty ||
          (_selectedTabIndex == 0 && _selectedCategory != null)) {
        return _buildNoResultsState();
      }
      if (_selectedTabIndex == 0) {
        return _buildDiscoverEmptyState();
      } else {
        return _buildMyClubsEmptyState();
      }
    }

    return ListView.builder(
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(16.0, 6.0, 16.0, 24.0),
      itemCount: clubs.length,
      itemBuilder: (context, index) {
        final HobbiesClub club = clubs[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 12.0),
          child: HobbiesClubCard(
            club: club,
            onTap: widget.onClubTap != null
                ? () => widget.onClubTap!(club.id)
                : null,
            onActionTap: widget.onClubActionTap != null
                ? () => widget.onClubActionTap!(club.id)
                : null,
          ),
        );
      },
    );
  }

  /// Reusable scrollable placeholder adhering to the proven D05 pattern:
  /// LayoutBuilder + SingleChildScrollView + ConstrainedBox guarantees zero
  /// RenderFlex overflow across 320dp, 390dp, and 412dp viewports.
  Widget _buildScrollablePlaceholder({
    required Widget child,
    Key? key,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          key: key,
          physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics()),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: child,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTabUnavailableState(
    String title, {
    required Key key,
  }) {
    return _buildScrollablePlaceholder(
      key: key,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 56.0,
            height: 56.0,
            decoration: const BoxDecoration(
              color: Color(0xFFE6FAF4),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.sync_problem_rounded,
              color: Color(0xFF0F766E),
              size: 28.0,
            ),
          ),
          const SizedBox(height: 14.0),
          Text(
            '$title Service Pending',
            style: const TextStyle(
              fontSize: 16.0,
              fontWeight: FontWeight.w700,
              color: HobbiesTheme.textDark,
            ),
          ),
          const SizedBox(height: 6.0),
          Text(
            'Authorized $title data is currently unavailable. Please check back later.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13.0,
              color: HobbiesTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIntegrationPendingState() {
    return _buildScrollablePlaceholder(
      key: const Key('hobbies_clubs_pending_state'),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 64.0,
            height: 64.0,
            decoration: const BoxDecoration(
              color: Color(0xFFE6FAF4),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.groups_outlined,
              color: Color(0xFF0F766E),
              size: 32.0,
            ),
          ),
          const SizedBox(height: 16.0),
          const Text(
            'Clubs Integration Pending',
            style: TextStyle(
              fontSize: 17.0,
              fontWeight: FontWeight.w700,
              color: HobbiesTheme.textDark,
            ),
          ),
          const SizedBox(height: 6.0),
          const Text(
            'Hobbies club lifecycle and shared group backend services are pending deployment. Please check back later.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.0,
              color: HobbiesTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDiscoverEmptyState() {
    return _buildScrollablePlaceholder(
      key: const Key('hobbies_clubs_empty_state'),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 64.0,
            height: 64.0,
            decoration: const BoxDecoration(
              color: Color(0xFFE6FAF4),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.search_off_rounded,
              size: 32.0,
              color: Color(0xFF064E3B),
            ),
          ),
          const SizedBox(height: 14.0),
          const Text(
            'No Clubs Found',
            style: TextStyle(
              fontSize: 16.0,
              fontWeight: FontWeight.w700,
              color: HobbiesTheme.textDark,
            ),
          ),
          const SizedBox(height: 6.0),
          const Text(
            'No public clubs are currently discoverable. Please check back later.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              color: HobbiesTheme.textSecondary,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMyClubsEmptyState() {
    return _buildScrollablePlaceholder(
      key: const Key('hobbies_clubs_my_clubs_empty_state'),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 64.0,
            height: 64.0,
            decoration: const BoxDecoration(
              color: Color(0xFFE6FAF4),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.groups_outlined,
              size: 32.0,
              color: Color(0xFF064E3B),
            ),
          ),
          const SizedBox(height: 14.0),
          const Text(
            'No Clubs Joined Yet',
            style: TextStyle(
              fontSize: 16.0,
              fontWeight: FontWeight.w700,
              color: HobbiesTheme.textDark,
            ),
          ),
          const SizedBox(height: 6.0),
          const Text(
            'Discover public communities or request to join private interest circles.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              color: HobbiesTheme.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16.0),
          ElevatedButton(
            key: const Key('hobbies_clubs_discover_clubs_button'),
            onPressed: () {
              setState(() {
                _selectedTabIndex = 0;
              });
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF064E3B),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12.0),
              ),
            ),
            child: const Text('Discover Clubs'),
          ),
        ],
      ),
    );
  }

  Widget _buildNoResultsState() {
    return _buildScrollablePlaceholder(
      key: const Key('hobbies_clubs_no_results'),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 56.0,
            height: 56.0,
            decoration: const BoxDecoration(
              color: Color(0xFFF1F5F9),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.search_off_rounded,
              size: 28.0,
              color: HobbiesTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 14.0),
          const Text(
            'No Clubs Found',
            style: TextStyle(
              fontSize: 16.0,
              fontWeight: FontWeight.w700,
              color: HobbiesTheme.textDark,
            ),
          ),
          const SizedBox(height: 6.0),
          const Text(
            'Try searching with different keywords or clearing category filters.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              color: HobbiesTheme.textSecondary,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingSkeleton() {
    return ListView.builder(
      key: const Key('hobbies_clubs_loading_skeleton'),
      padding: const EdgeInsets.all(16.0),
      itemCount: 3,
      itemBuilder: (context, index) {
        return Container(
          margin: const EdgeInsets.only(bottom: 12.0),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20.0),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                height: 72.0,
                decoration: const BoxDecoration(
                  color: Color(0xFFE2E8F0),
                  borderRadius:
                      BorderRadius.vertical(top: Radius.circular(20.0)),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(14.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Container(
                      width: 160.0,
                      height: 16.0,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE2E8F0),
                        borderRadius: BorderRadius.circular(4.0),
                      ),
                    ),
                    const SizedBox(height: 8.0),
                    Container(
                      width: 100.0,
                      height: 12.0,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(4.0),
                      ),
                    ),
                    const SizedBox(height: 12.0),
                    Container(
                      width: double.infinity,
                      height: 6.0,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE2E8F0),
                        borderRadius: BorderRadius.circular(4.0),
                      ),
                    ),
                    const SizedBox(height: 14.0),
                    Container(
                      width: double.infinity,
                      height: 38.0,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(12.0),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildErrorState() {
    return _buildScrollablePlaceholder(
      key: const Key('hobbies_clubs_error_banner'),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Icon(
            Icons.error_outline_rounded,
            color: Color(0xFFDC2626),
            size: 40.0,
          ),
          const SizedBox(height: 12.0),
          Text(
            widget.errorMessage ?? 'Unable to load clubs directory',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 15.0,
              fontWeight: FontWeight.w700,
              color: HobbiesTheme.textDark,
            ),
          ),
          if (widget.onRetry != null) ...[
            const SizedBox(height: 12.0),
            OutlinedButton(
              key: const Key('hobbies_clubs_retry_button'),
              onPressed: widget.onRetry,
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF064E3B),
                side: const BorderSide(color: Color(0xFF064E3B)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10.0),
                ),
              ),
              child: const Text('Try Again'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAccessDeniedState() {
    return _buildScrollablePlaceholder(
      key: const Key('hobbies_clubs_access_denied'),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(Icons.lock_outline_rounded,
              size: 48.0, color: Color(0xFF475569)),
          SizedBox(height: 12.0),
          Text(
            'Clubs Directory Access Restricted',
            style: TextStyle(
              fontSize: 16.0,
              fontWeight: FontWeight.w800,
              color: HobbiesTheme.textDark,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 6.0),
          Text(
            'Community clubs access is currently restricted for your profile.',
            style: TextStyle(fontSize: 12.5, color: Color(0xFF475569)),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
