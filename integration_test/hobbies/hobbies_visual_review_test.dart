// Isolated Android visual review host. Synthetic fixtures never enter production.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:andril_mobile/app/themes/hobbies/hobbies_theme.dart';
import 'package:andril_mobile/features/hobbies/andril_map/domain/entities/hobbies_map_attraction.dart';
import 'package:andril_mobile/features/hobbies/andril_map/domain/entities/hobbies_map_contribution.dart';
import 'package:andril_mobile/features/hobbies/xp/domain/entities/hobbies_xp_models.dart';
import 'package:andril_mobile/features/hobbies/shared_integrations/presentation/widgets/hobbies_ai_assistant_sheet.dart';
import 'package:andril_mobile/features/hobbies/activation/presentation/screens/hobbies_module_inactive_screen.dart';
import 'package:andril_mobile/features/hobbies/andril_map/presentation/screens/hobbies_map_browse_screen.dart';
import 'package:andril_mobile/features/hobbies/andril_map/presentation/screens/hobbies_map_camera_capture_screen.dart';
import 'package:andril_mobile/features/hobbies/andril_map/presentation/screens/hobbies_map_contribution_form_screen.dart';
import 'package:andril_mobile/features/hobbies/andril_map/presentation/screens/hobbies_map_place_details_screen.dart';
import 'package:andril_mobile/features/hobbies/andril_map/presentation/screens/hobbies_map_under_review_screen.dart';
import 'package:andril_mobile/features/hobbies/andril_map/presentation/screens/hobbies_my_map_submissions_screen.dart';
import 'package:andril_mobile/features/hobbies/clubs/presentation/screens/hobbies_club_create_screen.dart';
import 'package:andril_mobile/features/hobbies/clubs/presentation/screens/hobbies_club_details_screen.dart';
import 'package:andril_mobile/features/hobbies/clubs/presentation/screens/hobbies_club_discussion_screen.dart';
import 'package:andril_mobile/features/hobbies/clubs/presentation/screens/hobbies_club_management_screen.dart';
import 'package:andril_mobile/features/hobbies/clubs/presentation/screens/hobbies_club_reports_screen.dart';
import 'package:andril_mobile/features/hobbies/clubs/presentation/screens/hobbies_clubs_discovery_screen.dart';
import 'package:andril_mobile/features/hobbies/connections/presentation/screens/hobbies_connections_screen.dart';
import 'package:andril_mobile/features/hobbies/diary/presentation/screens/hobbies_diary_screen.dart';
import 'package:andril_mobile/features/hobbies/discovery/presentation/screens/hobbies_people_discovery_screen.dart';
import 'package:andril_mobile/features/hobbies/discovery/presentation/screens/hobbies_visitor_profile_screen.dart';
import 'package:andril_mobile/features/hobbies/flight_points/presentation/screens/hobbies_flight_points_history_screen.dart';
import 'package:andril_mobile/features/hobbies/flight_points/presentation/screens/hobbies_flight_points_overview_screen.dart';
import 'package:andril_mobile/features/hobbies/gallery/presentation/screens/hobbies_photo_lightbox_screen.dart';
import 'package:andril_mobile/features/hobbies/home/screens/hobbies_home_screen.dart';
import 'package:andril_mobile/features/hobbies/interests_goals/presentation/screens/hobbies_preferences_screen.dart';
import 'package:andril_mobile/features/hobbies/notifications/presentation/screens/hobbies_notifications_screen.dart';
import 'package:andril_mobile/features/hobbies/presentation/screens/hobbies_gallery_screen.dart';
import 'package:andril_mobile/features/hobbies/profile/screens/hobbies_profile_screen.dart';
import 'package:andril_mobile/features/hobbies/safety/presentation/screens/hobbies_safety_screen.dart';
import 'package:andril_mobile/features/hobbies/shared_integrations/presentation/screens/hobbies_shared_integrations_screen.dart';
import 'package:andril_mobile/features/hobbies/xp/presentation/screens/hobbies_xp_history_screen.dart';
import 'package:andril_mobile/features/hobbies/xp/presentation/screens/hobbies_xp_overview_screen.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Android Hobbies source inventory visual review', (tester) async {
    const place = HobbiesMapAttraction(
        id: 'synthetic-attraction',
        name: 'Synthetic review attraction',
        category: 'Nature',
        description: 'Isolated visual fixture',
        latitude: 0,
        longitude: 0);
    final contribution = HobbiesMapContribution(
        id: 'synthetic-contribution',
        attractionId: place.id,
        attractionName: place.name,
        caption: 'Synthetic review',
        submittedAt: DateTime.utc(2026, 12, 1),
        status: HobbiesMapContributionStatus.pending,
        capturedGpsLat: 0,
        capturedGpsLng: 0,
        gpsAccuracyMeters: 10);
    final surfaces = <(String, Widget)>[
      ('hobbies_module_inactive_screen', const HobbiesModuleInactiveScreen()),
      ('hobbies_map_browse_screen', const HobbiesMapBrowseScreen()),
      (
        'hobbies_map_camera_capture_screen',
        const HobbiesMapCameraCaptureScreen(attraction: place)
      ),
      (
        'hobbies_map_contribution_form_screen',
        const HobbiesMapContributionFormScreen(
            attraction: place,
            capturedPhotoRef: 'synthetic-camera-ref',
            elapsedSeconds: 20)
      ),
      (
        'hobbies_map_place_details_screen',
        const HobbiesMapPlaceDetailsScreen(attraction: place)
      ),
      (
        'hobbies_map_under_review_screen',
        HobbiesMapUnderReviewScreen(
            attraction: place, contribution: contribution)
      ),
      (
        'hobbies_my_map_submissions_screen',
        const HobbiesMyMapSubmissionsScreen()
      ),
      ('hobbies_club_create_screen', const HobbiesClubCreateScreen()),
      ('hobbies_club_details_screen', const HobbiesClubDetailsScreen()),
      (
        'hobbies_club_discussion_screen',
        const HobbiesClubDiscussionScreen(clubId: 'synthetic-club')
      ),
      ('hobbies_club_management_screen', const HobbiesClubManagementScreen()),
      (
        'hobbies_club_reports_screen',
        const HobbiesClubReportsScreen(clubId: 'synthetic-club')
      ),
      ('hobbies_clubs_discovery_screen', const HobbiesClubsDiscoveryScreen()),
      ('hobbies_connections_screen', const HobbiesConnectionsScreen()),
      ('hobbies_diary_screen', const HobbiesDiaryScreen()),
      ('hobbies_people_discovery_screen', const HobbiesPeopleDiscoveryScreen()),
      ('hobbies_visitor_profile_screen', const HobbiesVisitorProfileScreen()),
      (
        'hobbies_flight_points_history_screen',
        const HobbiesFlightPointsHistoryScreen()
      ),
      (
        'hobbies_flight_points_overview_screen',
        const HobbiesFlightPointsOverviewScreen()
      ),
      (
        'hobbies_photo_lightbox_screen',
        const HobbiesPhotoLightboxScreen(item: null)
      ),
      (
        'hobbies_home_screen',
        const HobbiesHomeScreen(useReferenceArtwork: true)
      ),
      ('hobbies_preferences_screen', const HobbiesPreferencesScreen()),
      ('hobbies_notifications_screen', const HobbiesNotificationsScreen()),
      ('hobbies_gallery_screen', const HobbiesGalleryScreen()),
      ('hobbies_profile_screen', const HobbiesProfileScreen()),
      ('hobbies_safety_screen', const HobbiesSafetyScreen()),
      (
        'hobbies_shared_integrations_screen',
        const HobbiesSharedIntegrationsScreen()
      ),
      ('hobbies_xp_history_screen', const HobbiesXpHistoryScreen()),
      ('hobbies_xp_overview_screen', const HobbiesXpOverviewScreen()),
    ];
    surfaces.addAll(const [
      (
        'hobbies_achievements_synthetic_ready',
        HobbiesXpOverviewScreen(
          screenState: HobbiesXpScreenState.ready,
          profile: HobbiesXpProfile(
              currentXp: 0,
              currentLevel: 1,
              levelTitle: 'Synthetic review fixture',
              currentLevelBaseXp: 0,
              nextLevelXp: 1,
              achievements: [
                HobbiesAchievement(
                    id: 'synthetic',
                    title: 'Synthetic achievement fixture',
                    description:
                        'UI review only; no approved threshold inferred')
              ]),
        )
      ),
      (
        'hobbies_map_config_unavailable',
        HobbiesMapBrowseScreen(
          state: HobbiesMapBrowseState.ready,
          initialAttractions: [place],
        )
      ),
      ('hobbies_ai_unavailable', Scaffold(body: HobbiesAiAssistantSheet())),
    ]);
    var converted = false;
    for (final (name, screen) in surfaces) {
      await tester.pumpWidget(MaterialApp(
          theme: HobbiesTheme.lightTheme,
          home: screen,
          debugShowCheckedModeBanner: false));
      await tester.pump(const Duration(seconds: 1));
      if (!converted) {
        await binding.convertFlutterSurfaceToImage();
        converted = true;
      }
      await tester.pump();
      if (name == 'hobbies_achievements_synthetic_ready') {
        await tester.scrollUntilVisible(
            find.byKey(const Key('hobbies_xp_achievements')), 100);
        await tester.pump();
      }
      expect(tester.takeException(), isNull, reason: name);
      await binding.takeScreenshot(name);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    }
  });
}
