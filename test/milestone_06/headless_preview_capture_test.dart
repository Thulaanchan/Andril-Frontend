import 'dart:io';

import 'package:andril_mobile/app/themes/hobbies/hobbies_theme.dart';
import 'package:andril_mobile/features/hobbies/andril_map/data/mapbox/hobbies_mapbox_config.dart';
import 'package:andril_mobile/features/hobbies/andril_map/domain/entities/hobbies_map_attraction.dart';
import 'package:andril_mobile/features/hobbies/andril_map/domain/entities/hobbies_map_contribution.dart';
import 'package:andril_mobile/features/hobbies/andril_map/presentation/screens/hobbies_map_browse_screen.dart';
import 'package:andril_mobile/features/hobbies/andril_map/presentation/screens/hobbies_map_place_details_screen.dart';
import 'package:andril_mobile/features/hobbies/andril_map/presentation/screens/hobbies_map_under_review_screen.dart';
import 'package:andril_mobile/features/hobbies/clubs/domain/entities/hobbies_club.dart';
import 'package:andril_mobile/features/hobbies/clubs/presentation/screens/hobbies_club_details_screen.dart';
import 'package:andril_mobile/features/hobbies/clubs/presentation/screens/hobbies_club_discussion_screen.dart';
import 'package:andril_mobile/features/hobbies/clubs/presentation/screens/hobbies_clubs_discovery_screen.dart';
import 'package:andril_mobile/features/hobbies/connections/presentation/screens/hobbies_connections_screen.dart';
import 'package:andril_mobile/features/hobbies/discovery/domain/entities/hobbies_discovery_person.dart';
import 'package:andril_mobile/features/hobbies/discovery/presentation/screens/hobbies_people_discovery_screen.dart';
import 'package:andril_mobile/features/hobbies/flight_points/domain/entities/hobbies_flight_point_transaction.dart';
import 'package:andril_mobile/features/hobbies/flight_points/presentation/screens/hobbies_flight_points_history_screen.dart';
import 'package:andril_mobile/features/hobbies/flight_points/presentation/screens/hobbies_flight_points_overview_screen.dart';
import 'package:andril_mobile/features/hobbies/home/screens/hobbies_home_screen.dart';
import 'package:andril_mobile/features/hobbies/home/widgets/hobbies_recommended_people.dart';
import 'package:andril_mobile/features/hobbies/interests_goals/presentation/screens/hobbies_preferences_screen.dart';
import 'package:andril_mobile/features/hobbies/presentation/screens/hobbies_gallery_screen.dart';
import 'package:andril_mobile/features/hobbies/presentation/widgets/hobbies_bottom_nav_bar.dart';
import 'package:andril_mobile/features/hobbies/profile/screens/hobbies_profile_screen.dart';
import 'package:andril_mobile/features/hobbies/safety/presentation/screens/hobbies_safety_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../shared_core/onboarding/visual_test_font.dart';
import 'preview_capture.dart';

const _banner = 'TEST FIXTURE — synthetic Hobbies preview data';

const _testPlace = HobbiesMapAttraction(
  id: 'place_preview_1',
  name: 'Emerald Lookout',
  category: 'Scenic',
  description: 'Panoramic forest lookout point.',
  latitude: 6.9271,
  longitude: 79.8612,
  distanceMeters: 42.0,
  isFirstExplorerRewardAvailable: true,
  approvedPhotoUrls: <String>['https://cdn.example.test/lookout.jpg'],
);

void main() {
  setUpAll(loadVisualTestFont);

  Future<void> cap(
    WidgetTester tester,
    String file,
    Widget child, {
    Size? physicalSize,
  }) async {
    await captureMilestone06Preview(
      tester: tester,
      fileName: file,
      child: child,
      theme: HobbiesTheme.lightTheme,
      banner: _banner,
      physicalSize: physicalSize ?? const Size(412 * 2.0, 892 * 2.0),
    );
    expect(
      File('${milestone06PreviewDirectory().path}${Platform.pathSeparator}$file')
          .existsSync(),
      isTrue,
    );
  }

  testWidgets('hobbies home states', (tester) async {
    await cap(
      tester,
      'hobbies_home_unavailable.png',
      const HobbiesHomeScreen(state: HobbiesHomeScreenState.unavailable),
    );
    await cap(
      tester,
      'hobbies_home_loading.png',
      const HobbiesHomeScreen(state: HobbiesHomeScreenState.loading),
    );
    await cap(
      tester,
      'hobbies_home_error.png',
      const HobbiesHomeScreen(
        state: HobbiesHomeScreenState.error,
        errorMessage: 'Unable to load Hobbies home.',
      ),
    );
    await cap(
      tester,
      'hobbies_home_access_denied.png',
      const HobbiesHomeScreen(state: HobbiesHomeScreenState.accessDenied),
    );
    await cap(
      tester,
      'hobbies_home_ready_fixture.png',
      const HobbiesHomeScreen(
        state: HobbiesHomeScreenState.ready,
        flightPoints: 99,
        recommendationsState: HobbiesRecommendedState.ready,
        recommendedPeople: <HobbiesRecommendedPerson>[
          HobbiesRecommendedPerson(
            id: 'user_preview_01',
            displayName: 'Ada Preview',
            primaryHobby: 'Photography',
          ),
        ],
        availableNavTabs: <HobbiesNavTab>{
          HobbiesNavTab.home,
          HobbiesNavTab.explore,
        },
      ),
    );
  });

  testWidgets('profile preferences discovery', (tester) async {
    await cap(
      tester,
      'hobbies_profile_unavailable.png',
      const HobbiesProfileScreen(),
    );
    await cap(
      tester,
      'hobbies_preferences_ready_fixture.png',
      const HobbiesPreferencesScreen(
        screenState: HobbiesPreferencesScreenState.ready,
      ),
    );
    await cap(
      tester,
      'hobbies_people_discovery_empty_fixture.png',
      const HobbiesPeopleDiscoveryScreen(
        initialPeople: <HobbiesDiscoveryPerson>[],
        isLoading: false,
      ),
    );
    await cap(
      tester,
      'hobbies_people_discovery_error_fixture.png',
      const HobbiesPeopleDiscoveryScreen(
        isLoading: false,
        errorMessage: 'People discovery is temporarily unavailable.',
      ),
    );
  });

  testWidgets('connections clubs shared groups', (tester) async {
    await cap(
      tester,
      'hobbies_connections_fixture.png',
      const HobbiesConnectionsScreen(
        initialConnections: HobbiesConnectionsScreen.samplePreviewConnections,
        state: HobbiesConnectionsState.ready,
      ),
    );
    await cap(
      tester,
      'hobbies_clubs_discovery_fixture.png',
      const HobbiesClubsDiscoveryScreen(
        state: HobbiesClubsState.ready,
        initialDiscoverableClubs: HobbiesClub.samplePreviewClubs,
        initialMyClubs: HobbiesClub.samplePreviewMyClubs,
      ),
    );
    await cap(
      tester,
      'hobbies_club_details_fixture.png',
      HobbiesClubDetailsScreen(
        club: HobbiesClub.samplePreviewClubs.first,
        state: HobbiesClubDetailsState.ready,
      ),
    );
    await cap(
      tester,
      'hobbies_club_discussion_unauthorized_fixture.png',
      const HobbiesClubDiscussionScreen(
        clubId: 'club_preview_01',
        clubName: 'Weekend Trail Runners',
        isMemberAuthorized: false,
        isBackendAvailable: true,
      ),
    );
  });

  testWidgets('gallery map place reviews contribution', (tester) async {
    await cap(
      tester,
      'hobbies_gallery_populated_fixture.png',
      HobbiesGalleryScreen(
        status: HobbiesGalleryStatus.populated,
        items: HobbiesGalleryMockFixtures.sampleItems,
      ),
    );
    await cap(
      tester,
      'hobbies_map_browse_fixture.png',
      const HobbiesMapBrowseScreen(
        state: HobbiesMapBrowseState.ready,
        initialAttractions: HobbiesMapBrowseScreen.samplePreviewAttractions,
        mapboxConfig: HobbiesMapboxConfig(),
      ),
      physicalSize: const Size(520 * 2.0, 892 * 2.0),
    );
    await cap(
      tester,
      'hobbies_map_place_details_fixture.png',
      const HobbiesMapPlaceDetailsScreen(attraction: _testPlace),
    );
    await cap(
      tester,
      'hobbies_map_contribution_under_review_fixture.png',
      HobbiesMapUnderReviewScreen(
        attraction: _testPlace,
        contribution: HobbiesMapContribution(
          id: 'sub_preview_1',
          attractionId: _testPlace.id,
          attractionName: _testPlace.name,
          caption: 'Morning mist',
          submittedAt: DateTime(2026, 12, 1),
          status: HobbiesMapContributionStatus.pending,
          awardedFlightPoints: 0,
          capturedGpsLat: _testPlace.latitude,
          capturedGpsLng: _testPlace.longitude,
          gpsAccuracyMeters: 10.0,
        ),
      ),
    );
  });

  testWidgets('flight points safety', (tester) async {
    await cap(
      tester,
      'hobbies_flight_points_unavailable.png',
      const HobbiesFlightPointsOverviewScreen(
        state: HobbiesFlightPointsState.unavailable,
      ),
    );
    await cap(
      tester,
      'hobbies_flight_points_ready_fixture.png',
      const HobbiesFlightPointsOverviewScreen(
        state: HobbiesFlightPointsState.ready,
        summary: HobbiesFlightPointsSummary(
          currentBalance: 99,
          lifetimeEarned: 120,
          approvedPlacesCount: 4,
          pendingContributionsCount: 1,
          isAuthoritative: true,
        ),
      ),
    );
    await cap(
      tester,
      'hobbies_flight_points_history_fixture.png',
      HobbiesFlightPointsHistoryScreen(
        state: HobbiesFlightPointsState.ready,
        transactions: <HobbiesFlightPointTransaction>[
          HobbiesFlightPointTransaction(
            id: 'fp_tx_preview_1',
            type: HobbiesFlightPointTransactionType.approvedContribution,
            pointsDelta: 5,
            title: 'Map contribution approved',
            description: 'Emerald Lookout',
            timestamp: DateTime(2026, 11, 28),
            referenceId: 'sub_preview_1',
            attractionName: 'Emerald Lookout',
          ),
        ],
      ),
    );
    await cap(
      tester,
      'hobbies_safety_unavailable.png',
      const HobbiesSafetyScreen(),
    );
  });
}