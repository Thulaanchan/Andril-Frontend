import 'package:flutter/material.dart';

import '../../../../../app/themes/hobbies/hobbies_colors.dart';
import '../../../../../app/themes/hobbies/hobbies_theme.dart';
import '../../../presentation/widgets/andril_hobbies_scaffold.dart';
import '../../data/mapbox/hobbies_mapbox_config.dart';
import '../../domain/entities/hobbies_map_attraction.dart';
import '../widgets/hobbies_map_dialogs.dart';
import '../widgets/hobbies_map_widgets.dart';
import '../widgets/hobbies_live_map_surface.dart';

/// Presentation states for [HobbiesMapBrowseScreen].
enum HobbiesMapBrowseState {
  ready,
  loading,
  empty,
  unavailable,
  error,
  accessDenied,
}

/// Andril Map Place Discovery Screen (HOB-02 / H28).
///
/// Architectural & Security Invariants:
/// - Fail-closed when [state] is [HobbiesMapBrowseState.unavailable] or when
///   [initialAttractions] is null (never fabricates mock places in production).
/// - Uses [HobbiesMapboxConfig] which rejects secret `sk.*` tokens and falls back
///   to [HobbiesFallbackMapSurface] when `MAPBOX_ACCESS_TOKEN` is absent.
class HobbiesMapBrowseScreen extends StatefulWidget {
  final List<HobbiesMapAttraction>? initialAttractions;
  final HobbiesMapBrowseState state;
  final String? errorMessage;
  final HobbiesMapboxConfig mapboxConfig;
  final ValueChanged<HobbiesMapAttraction>? onAttractionTap;
  final VoidCallback? onSubmissionsTap;
  final VoidCallback? onRetry;
  final VoidCallback? onBackTap;

  /// Sample mock attractions strictly restricted to widget tests and previews.
  static const List<HobbiesMapAttraction>
  samplePreviewAttractions = <HobbiesMapAttraction>[
    HobbiesMapAttraction(
      id: 'attr_golden_gate_vista',
      name: 'Golden Gate Vista Point',
      category: 'Scenic',
      description:
          'Iconic coastal overlook ideal for landscape photography and sunrise walks.',
      latitude: 37.8078,
      longitude: -122.4750,
      distanceMeters: 69.0,
      isFirstExplorerRewardAvailable: false,
      contributorCount: 14,
    ),
    HobbiesMapAttraction(
      id: 'attr_botanical_conservatory',
      name: 'Botanical Conservatory',
      category: 'Nature',
      description:
          'Glasshouse conservatory featuring rare tropical orchids and ferns.',
      latitude: 37.7726,
      longitude: -122.4603,
      distanceMeters: 240.0,
      isFirstExplorerRewardAvailable: true,
      contributorCount: 0,
    ),
  ];

  const HobbiesMapBrowseScreen({
    super.key,
    this.initialAttractions,
    this.state = HobbiesMapBrowseState.unavailable,
    this.errorMessage,
    this.mapboxConfig = const HobbiesMapboxConfig(),
    this.onAttractionTap,
    this.onSubmissionsTap,
    this.onRetry,
    this.onBackTap,
  });

  @override
  State<HobbiesMapBrowseScreen> createState() => _HobbiesMapBrowseScreenState();
}

class _HobbiesMapBrowseScreenState extends State<HobbiesMapBrowseScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedCategory = 'All';
  bool _isListView = false;
  HobbiesMapAttraction? _selectedAttraction;

  @override
  void initState() {
    super.initState();
    final List<HobbiesMapAttraction>? items = widget.initialAttractions;
    if (items != null && items.isNotEmpty) {
      _selectedAttraction = items.first;
    }
  }

  @override
  void didUpdateWidget(HobbiesMapBrowseScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialAttractions != widget.initialAttractions) {
      final List<HobbiesMapAttraction>? items = widget.initialAttractions;
      _selectedAttraction = (items != null && items.isNotEmpty)
          ? items.first
          : null;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<String> get _categories {
    final Set<String> cats = <String>{'All'};
    for (final HobbiesMapAttraction a
        in widget.initialAttractions ?? const <HobbiesMapAttraction>[]) {
      cats.add(a.category);
    }
    return cats.toList(growable: false);
  }

  List<HobbiesMapAttraction> get _filteredAttractions {
    final List<HobbiesMapAttraction> source =
        widget.initialAttractions ?? const <HobbiesMapAttraction>[];
    final String q = _searchQuery.trim().toLowerCase();
    return source
        .where((HobbiesMapAttraction a) {
          if (_selectedCategory != 'All' && a.category != _selectedCategory) {
            return false;
          }
          if (q.isNotEmpty) {
            return a.name.toLowerCase().contains(q) ||
                a.category.toLowerCase().contains(q) ||
                a.description.toLowerCase().contains(q);
          }
          return true;
        })
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    return AndrilHobbiesScaffold(
      title: 'Andril Map',
      onBack: widget.onBackTap,
      showWave: true,
      actions: <Widget>[
        IconButton(
          key: const Key('hobbies_map_guide_btn'),
          icon: const Icon(Icons.help_outline_rounded),
          tooltip: 'Contribution rules',
          onPressed: () {
            showDialog<void>(
              context: context,
              builder: (_) => const HobbiesMapContributionGuideDialog(),
            );
          },
        ),
        if (widget.onSubmissionsTap != null)
          IconButton(
            key: const Key('hobbies_map_submissions_btn'),
            icon: const Icon(Icons.photo_library_outlined),
            tooltip: 'My map submissions',
            onPressed: widget.onSubmissionsTap,
          ),
      ],
      body: _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    switch (widget.state) {
      case HobbiesMapBrowseState.loading:
        return const Center(
          key: Key('hobbies_map_loading_state'),
          child: CircularProgressIndicator(color: HobbiesColors.primary),
        );
      case HobbiesMapBrowseState.accessDenied:
        return const Center(
          key: Key('hobbies_map_access_denied_state'),
          child: SingleChildScrollView(
            child: Padding(
              padding: EdgeInsets.all(24.0),
              child: Text(
                'Access to Andril Map requires an active Hobbies profile.',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        );
      case HobbiesMapBrowseState.error:
        return Center(
          key: const Key('hobbies_map_error_state'),
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const Icon(
                    Icons.cloud_off_outlined,
                    size: 48.0,
                    color: HobbiesTheme.errorColor,
                  ),
                  const SizedBox(height: 12.0),
                  Text(
                    widget.errorMessage ?? 'Unable to load map attractions.',
                    textAlign: TextAlign.center,
                  ),
                  if (widget.onRetry != null) ...<Widget>[
                    const SizedBox(height: 14.0),
                    ElevatedButton(
                      key: const Key('hobbies_map_retry_btn'),
                      onPressed: widget.onRetry,
                      child: const Text('Retry'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      case HobbiesMapBrowseState.unavailable:
        return _buildUnavailableState(context);
      case HobbiesMapBrowseState.empty:
        return _buildEmptyState();
      case HobbiesMapBrowseState.ready:
        if (widget.initialAttractions == null) {
          return _buildUnavailableState(context);
        }
        final List<HobbiesMapAttraction> filtered = _filteredAttractions;
        return Stack(
          children: <Widget>[
            if (filtered.isEmpty)
              _buildEmptyState()
            else if (_isListView)
              ListView.separated(
                key: const Key('hobbies_map_list_view'),
                padding: const EdgeInsets.fromLTRB(0, 124.0, 0, 24.0),
                itemCount: filtered.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12.0),
                itemBuilder: (BuildContext context, int index) {
                  final HobbiesMapAttraction item = filtered[index];
                  return HobbiesMapPlaceCard(
                    attraction: item,
                    onViewDetails: () => widget.onAttractionTap?.call(item),
                  );
                },
              )
            else
              HobbiesLiveMapSurface(
                key: ValueKey(
                  Object.hash(
                    widget.initialAttractions,
                    widget.mapboxConfig,
                    filtered.map((place) => place.id).join('|'),
                  ),
                ),
                config: widget.mapboxConfig,
                attractions: filtered,
                onSelectAttraction: (HobbiesMapAttraction attr) {
                  setState(() => _selectedAttraction = attr);
                },
              ),
            Positioned(
              top: 10.0,
              left: 16.0,
              right: 16.0,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  HobbiesMapSearchBar(
                    controller: _searchController,
                    onChanged: (String val) =>
                        setState(() => _searchQuery = val),
                    onClear: () {
                      _searchController.clear();
                      setState(() => _searchQuery = '');
                    },
                    isListView: _isListView,
                    onToggleView: () =>
                        setState(() => _isListView = !_isListView),
                  ),
                  const SizedBox(height: 8.0),
                  HobbiesMapCategoryChips(
                    categories: _categories,
                    selectedCategory: _selectedCategory,
                    onSelectCategory: (String cat) =>
                        setState(() => _selectedCategory = cat),
                  ),
                ],
              ),
            ),
            if (!_isListView &&
                _selectedAttraction != null &&
                filtered.contains(_selectedAttraction))
              Positioned(
                bottom: 12.0,
                left: 0,
                right: 0,
                child: HobbiesMapPlaceCard(
                  attraction: _selectedAttraction!,
                  onViewDetails: () =>
                      widget.onAttractionTap?.call(_selectedAttraction!),
                  onDismiss: () => setState(() => _selectedAttraction = null),
                ),
              ),
          ],
        );
    }
  }

  Widget _buildUnavailableState(BuildContext context) {
    return const Center(
      key: Key('hobbies_map_unavailable_state'),
      child: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                Icons.map_outlined,
                size: 56.0,
                color: HobbiesTheme.textSecondary,
              ),
              const SizedBox(height: 14.0),
              const Text(
                'Andril Map is unavailable',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18.0,
                  fontWeight: FontWeight.w800,
                  color: HobbiesTheme.textDark,
                ),
              ),
              const SizedBox(height: 8.0),
              const Text(
                'Approved places will appear here when the map service is ready. Please try again later.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.0,
                  color: HobbiesTheme.textSecondary,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      key: const Key('hobbies_map_empty_state'),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Icon(
                Icons.search_off_rounded,
                size: 48.0,
                color: HobbiesTheme.textSecondary,
              ),
              const SizedBox(height: 12.0),
              const Text(
                'No Matching Attractions',
                style: TextStyle(
                  fontSize: 16.0,
                  fontWeight: FontWeight.w700,
                  color: HobbiesTheme.textDark,
                ),
              ),
              const SizedBox(height: 8.0),
              OutlinedButton(
                onPressed: () {
                  _searchController.clear();
                  setState(() {
                    _searchQuery = '';
                    _selectedCategory = 'All';
                  });
                },
                child: const Text('Reset Filters'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
