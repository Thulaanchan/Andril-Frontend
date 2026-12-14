import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:flutter/material.dart';

import '../../andril_map/data/repositories/http_hobbies_map_flight_points_repository.dart';
import '../../connections/data/repositories/http_hobbies_community_repository.dart';
import '../../presentation/widgets/hobbies_bottom_nav_bar.dart';
import '../widgets/hobbies_recommended_people.dart';
import 'hobbies_home_screen.dart';

/// Loads authoritative home dashboard data (Flight Points + discovery preview).
class HobbiesHomeRouteEntry extends StatefulWidget {
  const HobbiesHomeRouteEntry({
    super.key,
    required this.mapRepositoryBuilder,
    required this.communityRepositoryBuilder,
    this.useReferenceArtwork = false,
    this.unreadNotificationsCount,
    this.onNotificationTap,
    this.onSettingsTap,
    this.onSafetyTap,
    this.onIntegrationsTap,
    this.onRecommendationPreferencesTap,
    this.onExploreTap,
    this.onMapTap,
    this.onXpTap,
    this.onDiaryTap,
    this.onGalleryTap,
    this.onConnectionsTap,
    this.onSeeAllRecommendationsTap,
    this.onPersonTap,
    this.onNavTabSelected,
    this.currentNavTab = HobbiesNavTab.home,
    this.availableNavTabs = const {HobbiesNavTab.home},
    this.scrollController,
  });

  final HttpHobbiesMapFlightPointsRepository Function() mapRepositoryBuilder;
  final HttpHobbiesCommunityRepository Function() communityRepositoryBuilder;
  final bool useReferenceArtwork;
  final int? unreadNotificationsCount;
  final VoidCallback? onNotificationTap;
  final VoidCallback? onSettingsTap;
  final VoidCallback? onSafetyTap;
  final VoidCallback? onIntegrationsTap;
  final VoidCallback? onRecommendationPreferencesTap;
  final VoidCallback? onExploreTap;
  final VoidCallback? onMapTap;
  final VoidCallback? onXpTap;
  final VoidCallback? onDiaryTap;
  final VoidCallback? onGalleryTap;
  final VoidCallback? onConnectionsTap;
  final VoidCallback? onSeeAllRecommendationsTap;
  final ValueChanged<String>? onPersonTap;
  final ValueChanged<HobbiesNavTab>? onNavTabSelected;
  final HobbiesNavTab currentNavTab;
  final Set<HobbiesNavTab> availableNavTabs;
  final ScrollController? scrollController;

  @override
  State<HobbiesHomeRouteEntry> createState() => _HobbiesHomeRouteEntryState();
}

class _HobbiesHomeRouteEntryState extends State<HobbiesHomeRouteEntry> {
  HobbiesHomeScreenState _state = HobbiesHomeScreenState.loading;
  String? _errorMessage;
  int? _flightPoints;
  HobbiesRecommendedState _recState = HobbiesRecommendedState.loading;
  List<HobbiesRecommendedPerson>? _people;
  String? _recError;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _state = HobbiesHomeScreenState.loading;
      _errorMessage = null;
      _recState = HobbiesRecommendedState.loading;
      _recError = null;
    });
    try {
      final mapRepo = widget.mapRepositoryBuilder();
      final communityRepo = widget.communityRepositoryBuilder();
      final summaryFuture = mapRepo.getFlightPointsSummary();
      final peopleFuture = communityRepo.discoverPeople(limit: 6);
      final summary = await summaryFuture;
      List<HobbiesRecommendedPerson> people = const [];
      var recState = HobbiesRecommendedState.ready;
      String? recError;
      try {
        final discovered = await peopleFuture;
        people = discovered
            .where((p) => p.profileId.isNotEmpty)
            .map(
              (p) => HobbiesRecommendedPerson(
                id: p.profileId,
                displayName: p.displayName,
                primaryHobby: p.activityStyle ?? 'Hobbies',
              ),
            )
            .toList(growable: false);
        if (people.isEmpty) {
          recState = HobbiesRecommendedState.empty;
        }
      } on HandoffFailure catch (failure) {
        recState = failure.issue == HandoffIssue.forbidden
            ? HobbiesRecommendedState.accessDenied
            : HobbiesRecommendedState.error;
        recError = 'Unable to load recommendations.';
      }
      if (!mounted) return;
      setState(() {
        _flightPoints = summary.currentBalance;
        _state = HobbiesHomeScreenState.ready;
        _people = people;
        _recState = recState;
        _recError = recError;
      });
    } on HandoffFailure catch (failure) {
      if (!mounted) return;
      if (failure.issue == HandoffIssue.forbidden) {
        setState(() => _state = HobbiesHomeScreenState.accessDenied);
        return;
      }
      setState(() {
        _state = HobbiesHomeScreenState.error;
        _errorMessage = 'Unable to load Hobbies home.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _state = HobbiesHomeScreenState.error;
        _errorMessage = 'Unable to load Hobbies home.';
      });
    }
  }

  @override
  Widget build(BuildContext context) => HobbiesHomeScreen(
        useReferenceArtwork: widget.useReferenceArtwork,
        state: _state,
        errorMessage: _errorMessage,
        onRetry: _load,
        unreadNotificationsCount: widget.unreadNotificationsCount,
        onNotificationTap: widget.onNotificationTap,
        onSettingsTap: widget.onSettingsTap,
        onSafetyTap: widget.onSafetyTap,
        onIntegrationsTap: widget.onIntegrationsTap,
        onRecommendationPreferencesTap: widget.onRecommendationPreferencesTap,
        flightPoints: _flightPoints,
        onExploreTap: widget.onExploreTap,
        onMapTap: widget.onMapTap,
        onXpTap: widget.onXpTap,
        onConnectionsTap: widget.onConnectionsTap,
        onGalleryTap: widget.onGalleryTap,
        onDiaryTap: widget.onDiaryTap,
        recommendationsState: _recState,
        recommendedPeople: _people,
        recommendationsErrorMessage: _recError,
        onSeeAllRecommendationsTap: widget.onSeeAllRecommendationsTap,
        onPersonTap: widget.onPersonTap,
        onRecommendationRetry: _load,
        scrollController: widget.scrollController,
        onNavTabSelected: widget.onNavTabSelected,
        currentNavTab: widget.currentNavTab,
        availableNavTabs: widget.availableNavTabs,
      );
}