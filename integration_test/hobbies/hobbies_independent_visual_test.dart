// Isolated Android visual review host. Synthetic fixtures never enter production.
import 'dart:async';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:andril_mobile/features/hobbies/discovery/presentation/screens/hobbies_recommendation_preferences_screen.dart';
import 'package:andril_mobile/features/hobbies/clubs/domain/entities/hobbies_club.dart';
import 'package:andril_mobile/features/hobbies/profile/domain/entities/hobbies_profile.dart';
import 'package:andril_mobile/features/hobbies/onboarding/presentation/screens/hobbies_welcome_screen.dart';
import 'package:andril_mobile/features/hobbies/discovery/presentation/widgets/hobbies_discovery_filter_sheet.dart';
import 'package:andril_mobile/features/hobbies/discovery/domain/entities/hobbies_discovery_filter.dart';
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
  testWidgets('Android isolated Hobbies independent visual comparison', (
    tester,
  ) async {
    final photoBytes = (await rootBundle.load(
      'assets/images/hobbies/home/gallery_painting.jpg',
    )).buffer.asUint8List();
    HttpOverrides.global = HobbiesFixtureImages(photoBytes);
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    final imageContext = tester.element(find.byType(SizedBox).first);
    await tester.runAsync(() async {
      for (final provider in <ImageProvider>[
        const AssetImage('assets/images/hobbies/home/explore_hobbies.webp'),
        const AssetImage('assets/images/hobbies/home/andril_map.webp'),
        const AssetImage('assets/images/hobbies/home/gallery_painting.jpg'),
        const NetworkImage('https://fixture.invalid/photo.jpg'),
        const NetworkImage('https://fixture.invalid/second.jpg'),
      ]) {
        await precacheImage(provider, imageContext);
      }
    });
    const place = HobbiesMapAttraction(
      id: 'synthetic-attraction',
      name: 'Synthetic review attraction',
      category: 'Nature',
      description: 'Isolated visual fixture',
      latitude: 0,
      longitude: 0,
    );
    final contribution = HobbiesMapContribution(
      id: 'synthetic-contribution',
      attractionId: place.id,
      attractionName: place.name,
      caption: 'Synthetic review',
      submittedAt: DateTime.utc(2026, 12, 1),
      status: HobbiesMapContributionStatus.pending,
      capturedGpsLat: 0,
      capturedGpsLng: 0,
      gpsAccuracyMeters: 10,
    );
    final toolsScroll = ScrollController();
    final surfaces = <(String, Widget)>[
      (
        'hobbies_welcome_screen',
        HobbiesWelcomeScreen(canEnter: false, onContinue: () {}),
      ),
      (
        'hobbies_discovery_filter_sheet',
        Scaffold(
          body: SafeArea(
            child: SingleChildScrollView(
              child: HobbiesDiscoveryFilterSheet(
                initialFilter: const HobbiesDiscoveryFilter(),
                supportsLocation: false,
                supportsVerification: false,
                onApply: (_) {},
              ),
            ),
          ),
        ),
      ),
      (
        'hobbies_gallery_populated',
        const HobbiesGalleryScreen(
          status: HobbiesGalleryStatus.populated,
          items: [
            HobbiesGalleryItem(
              id: 'isolated',
              title: 'Isolated photo fixture',
              visibility: HobbiesGalleryMediaVisibility.privateOnly,
            ),
          ],
        ),
      ),
      (
        'hobbies_map_approved_photos',
        const HobbiesMapPlaceDetailsScreen(
          attraction: HobbiesMapAttraction(
            id: 'isolated',
            name: 'Isolated approved-photo fixture',
            category: 'Nature',
            description: 'Test fixture only',
            latitude: 0,
            longitude: 0,
            approvedPhotoUrls: [
              'https://fixture.invalid/photo.jpg',
              'https://fixture.invalid/second.jpg',
            ],
          ),
        ),
      ),
      ('hobbies_module_inactive_screen', const HobbiesModuleInactiveScreen()),
      ('hobbies_map_browse_screen', const HobbiesMapBrowseScreen()),
      (
        'hobbies_map_camera_capture_screen',
        const HobbiesMapCameraCaptureScreen(attraction: place),
      ),
      (
        'hobbies_map_contribution_form_screen',
        const HobbiesMapContributionFormScreen(
          attraction: place,
          capturedPhotoRef: 'synthetic-camera-ref',
          elapsedSeconds: 20,
        ),
      ),
      (
        'hobbies_map_place_details_screen',
        const HobbiesMapPlaceDetailsScreen(attraction: place),
      ),
      (
        'hobbies_map_under_review_screen',
        HobbiesMapUnderReviewScreen(
          attraction: place,
          contribution: contribution,
        ),
      ),
      (
        'hobbies_my_map_submissions_screen',
        const HobbiesMyMapSubmissionsScreen(),
      ),
      ('hobbies_club_create_screen', const HobbiesClubCreateScreen()),
      ('hobbies_club_details_screen', const HobbiesClubDetailsScreen()),
      (
        'hobbies_club_discussion_screen',
        const HobbiesClubDiscussionScreen(clubId: 'synthetic-club'),
      ),
      ('hobbies_club_management_screen', const HobbiesClubManagementScreen()),
      (
        'hobbies_club_reports_screen',
        const HobbiesClubReportsScreen(clubId: 'synthetic-club'),
      ),
      ('hobbies_clubs_discovery_screen', const HobbiesClubsDiscoveryScreen()),
      ('hobbies_connections_screen', const HobbiesConnectionsScreen()),
      ('hobbies_diary_screen', const HobbiesDiaryScreen()),
      ('hobbies_people_discovery_screen', const HobbiesPeopleDiscoveryScreen()),
      ('hobbies_visitor_profile_screen', const HobbiesVisitorProfileScreen()),
      (
        'hobbies_flight_points_history_screen',
        const HobbiesFlightPointsHistoryScreen(),
      ),
      (
        'hobbies_flight_points_overview_screen',
        const HobbiesFlightPointsOverviewScreen(),
      ),
      (
        'hobbies_photo_lightbox_screen',
        const HobbiesPhotoLightboxScreen(item: null),
      ),
      (
        'hobbies_home_screen',
        const HobbiesHomeScreen(useReferenceArtwork: true),
      ),
      ('hobbies_preferences_screen', const HobbiesPreferencesScreen()),
      ('hobbies_notifications_screen', const HobbiesNotificationsScreen()),
      ('hobbies_gallery_screen', const HobbiesGalleryScreen()),
      ('hobbies_profile_screen', const HobbiesProfileScreen()),
      ('hobbies_safety_screen', HobbiesSafetyScreen(onReviewPrivacy: () {})),
      (
        'hobbies_shared_integrations_screen',
        HobbiesSharedIntegrationsScreen(
          onContextPreferencesTap: () {},
          onReviewPrivacy: () {},
          onOpenSettings: () {},
        ),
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
                description: 'UI review only; no approved threshold inferred',
              ),
            ],
          ),
        ),
      ),
      (
        'hobbies_map_config_unavailable',
        HobbiesMapBrowseScreen(
          state: HobbiesMapBrowseState.ready,
          initialAttractions: [place],
        ),
      ),
      ('hobbies_ai_unavailable', Scaffold(body: HobbiesAiAssistantSheet())),
    ]);
    surfaces.addAll([
      (
        'hobbies_preferences_saving_synthetic',
        const HobbiesPreferencesScreen(
          contractFieldsOnly: true,
          isSaving: true,
        ),
      ),
      (
        'hobbies_preferences_retry_synthetic',
        const HobbiesPreferencesScreen(
          contractFieldsOnly: true,
          saveMessage: 'Could not save. Your draft is preserved. Please retry.',
        ),
      ),
      (
        'hobbies_preferences_conflict_synthetic',
        HobbiesPreferencesScreen(
          contractFieldsOnly: true,
          saveBlocked: true,
          saveMessage:
              'Preferences changed elsewhere. Review the saved preferences before trying again.',
          onReloadSaved: () {},
        ),
      ),
      (
        'hobbies_discovery_contract_supported',
        HobbiesPeopleDiscoveryScreen(
          supportsLocationFilter: false,
          supportsVerificationFilter: false,
          onClubsTap: () {},
        ),
      ),
      (
        'hobbies_home_tools',
        HobbiesHomeScreen(
          scrollController: toolsScroll,
          onSafetyTap: () {},
          onIntegrationsTap: () {},
          onRecommendationPreferencesTap: () {},
        ),
      ),
      ...[
        HobbiesHomeScreenState.loading,
        HobbiesHomeScreenState.error,
        HobbiesHomeScreenState.accessDenied,
      ].map(
        (state) =>
            ('hobbies_home_${state.name}', HobbiesHomeScreen(state: state)),
      ),
      (
        'hobbies_discovery_empty',
        const HobbiesPeopleDiscoveryScreen(initialPeople: []),
      ),
      (
        'hobbies_discovery_loading',
        const HobbiesPeopleDiscoveryScreen(isLoading: true),
      ),
      (
        'hobbies_discovery_error',
        HobbiesPeopleDiscoveryScreen(
          errorMessage: 'Isolated retry fixture',
          onRetry: () {},
        ),
      ),
      (
        'hobbies_recommendation_preferences_screen',
        HobbiesRecommendationPreferencesScreen(
          onReviewPrivacy: () {},
          onBack: () {},
        ),
      ),
      (
        'hobbies_clubs_ready_synthetic',
        HobbiesClubsDiscoveryScreen(
          state: HobbiesClubsState.ready,
          initialDiscoverableClubs: [
            HobbiesClub(
              id: 'fixture-club',
              name: 'Isolated photography club',
              description: 'Test fixture only',
              category: 'Photography',
            ),
          ],
          initialMyClubs: const [],
        ),
      ),
      (
        'hobbies_profile_ready_synthetic',
        HobbiesProfileScreen(
          isAuthenticated: true,
          isHobbiesActivated: true,
          currentHobbiesUserId: 'isolated-owner',
          state: HobbiesProfileState.ready,
          profile: HobbiesProfile(
            hobbiesUserId: 'isolated-owner',
            isHobbiesActivated: true,
            displayName: 'Isolated Hobbies member',
            aboutMe: 'Visual fixture only',
            interests: const ['Photography'],
          ),
        ),
      ),
      (
        'hobbies_connections_ready_synthetic',
        const HobbiesConnectionsScreen(
          initialConnections: HobbiesConnectionsScreen.samplePreviewConnections,
          initialRequests: HobbiesConnectionsScreen.samplePreviewRequests,
        ),
      ),
      (
        'hobbies_preferences_contract_readonly',
        const HobbiesPreferencesScreen(contractFieldsOnly: true),
      ),
    ]);
    var converted = false;
    for (final (name, screen) in surfaces) {
      const only = String.fromEnvironment('M3_VISUAL_ONLY');
      if (only.isNotEmpty && !only.split(',').contains(name)) continue;
      await tester.pumpWidget(
        MaterialApp(
          theme: HobbiesTheme.lightTheme,
          home: screen,
          debugShowCheckedModeBanner: false,
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 250)),
      );
      await tester.pump();
      if (!converted) {
        await binding.convertFlutterSurfaceToImage();
        converted = true;
      }
      await tester.pump();
      if (name == 'hobbies_achievements_synthetic_ready') {
        await tester.scrollUntilVisible(
          find.byKey(const Key('hobbies_xp_achievements')),
          100,
        );
        await tester.pump();
      }
      if (name == 'hobbies_home_tools') {
        toolsScroll.jumpTo(toolsScroll.position.maxScrollExtent);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(
          tester.getRect(find.text('Safety & privacy')).bottom,
          lessThan(
            tester.view.physicalSize.height / tester.view.devicePixelRatio,
          ),
        );
      }
      if (name == 'hobbies_map_approved_photos') {
        expect(
          tester
              .widgetList<RawImage>(find.byType(RawImage))
              .any((image) => image.image != null),
          isTrue,
        );
      }
      expect(tester.takeException(), isNull, reason: name);
      await binding.takeScreenshot(name);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    }
    toolsScroll.dispose();
    HttpOverrides.global = null;
  });
}

// This test-only transport accepts fixture image hosts only; no live API/token is used.
class HobbiesFixtureImages extends HttpOverrides {
  HobbiesFixtureImages(this.bytes);
  final List<int> bytes;
  @override
  HttpClient createHttpClient(SecurityContext? context) => _PhotoClient(bytes);
}

class _PhotoClient extends Fake implements HttpClient {
  _PhotoClient(this.bytes);
  final List<int> bytes;
  @override
  set autoUncompress(bool value) {}
  @override
  Future<HttpClientRequest> getUrl(Uri uri) async {
    if (!uri.host.endsWith('.invalid'))
      throw StateError('Non-fixture image host');
    return _PhotoRequest(bytes);
  }

  @override
  void close({bool force = false}) {}
}

class _PhotoRequest extends Fake implements HttpClientRequest {
  _PhotoRequest(this.bytes);
  final List<int> bytes;
  @override
  HttpHeaders get headers => _PhotoHeaders();
  @override
  Future<HttpClientResponse> close() async => _PhotoResponse(bytes);
}

class _PhotoHeaders extends Fake implements HttpHeaders {
  @override
  void add(String name, Object value, {bool preserveHeaderCase = false}) {}
}

class _PhotoResponse extends Fake implements HttpClientResponse {
  _PhotoResponse(this.bytes);
  final List<int> bytes;
  @override
  int get statusCode => 200;
  @override
  int get contentLength => bytes.length;
  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;
  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int>)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) => Stream<List<int>>.value(bytes).listen(
    onData,
    onError: onError,
    onDone: onDone,
    cancelOnError: cancelOnError,
  );
}
