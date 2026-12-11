import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/features/hobbies/andril_map/data/repositories/http_hobbies_map_flight_points_repository.dart';
import 'package:andril_mobile/features/hobbies/connections/data/repositories/http_hobbies_community_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:andril_mobile/app/router/hobbies_router.dart';
import 'package:andril_mobile/app/themes/hobbies/hobbies_theme.dart';
import 'package:andril_mobile/features/hobbies/clubs/domain/entities/hobbies_club.dart';
import 'package:andril_mobile/features/hobbies/clubs/domain/entities/hobbies_club_creation_policy.dart';
import 'package:andril_mobile/features/hobbies/clubs/domain/entities/hobbies_club_join_request_preview.dart';
import 'package:andril_mobile/features/hobbies/clubs/domain/entities/hobbies_club_member_preview.dart';
import 'package:andril_mobile/features/hobbies/clubs/presentation/screens/hobbies_club_create_screen.dart';
import 'package:andril_mobile/features/hobbies/clubs/presentation/screens/hobbies_club_details_screen.dart';
import 'package:andril_mobile/features/hobbies/clubs/presentation/screens/hobbies_club_management_screen.dart';
import 'package:andril_mobile/features/hobbies/clubs/presentation/screens/hobbies_clubs_discovery_screen.dart';
import 'package:andril_mobile/features/hobbies/connections/presentation/screens/hobbies_connections_screen.dart';
import 'package:andril_mobile/features/hobbies/discovery/presentation/screens/hobbies_people_discovery_screen.dart';
import 'package:andril_mobile/features/hobbies/gallery/domain/entities/hobbies_media.dart';
import 'package:andril_mobile/features/hobbies/gallery/domain/repositories/hobbies_gallery_repository.dart';
import 'package:andril_mobile/features/hobbies/gallery/domain/usecases/get_hobbies_gallery_media_usecase.dart';
import 'package:andril_mobile/features/hobbies/gallery/presentation/viewmodels/hobbies_gallery_viewmodel.dart';
import 'package:andril_mobile/features/hobbies/gallery/presentation/widgets/hobbies_gallery_binding.dart';
import 'package:andril_mobile/features/hobbies/home/screens/hobbies_home_screen.dart';
import 'package:andril_mobile/features/hobbies/home/widgets/hobbies_xp_card.dart';
import 'package:andril_mobile/features/hobbies/presentation/screens/hobbies_gallery_screen.dart';
import 'package:andril_mobile/features/hobbies/presentation/widgets/hobbies_bottom_nav_bar.dart';
import 'package:andril_mobile/features/hobbies/profile/domain/entities/hobbies_profile.dart';
import 'package:andril_mobile/features/hobbies/profile/screens/hobbies_profile_screen.dart';

import '../shared_core/authentication/foundation_fakes.dart';

class _HobbiesRouterSessionSource extends FakeSessionSource
    implements BackendSessionSource {
  _HobbiesRouterSessionSource()
      : super(
          restored: const SessionEvent(
            SessionEventKind.initial,
            subject: 'hobbies-router-subject',
          ),
        );

  @override
  BackendCredential? get backendCredential => const BackendCredential(
        'hobbies-router-subject',
        'controlled.router.jwt',
        emailConfirmed: true,
      );

  @override
  Future<void> refreshBackendCredential(BackendCredential rejected) async {}
}

class _HobbiesRouterHttpAdapter implements HttpClientAdapter {
  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (options.path.contains('flight-points/balance')) {
      return ResponseBody.fromString(
        jsonEncode({'netBalance': 42}),
        200,
        headers: const {'content-type': ['application/json']},
      );
    }
    if (options.path.contains('/hobbies/people')) {
      return ResponseBody.fromString(
        jsonEncode({'people': []}),
        200,
        headers: const {'content-type': ['application/json']},
      );
    }
    return ResponseBody.fromString('{"title":"Not Found"}', 404);
  }
}

Future<({
  SessionController session,
  AndrilApiClient api,
  HttpHobbiesMapFlightPointsRepository Function() mapRepo,
  HttpHobbiesCommunityRepository Function() communityRepo,
  void Function() dispose,
})> _hobbiesHomeRepositoryBuilders() async {
  final session = SessionController(_HobbiesRouterSessionSource());
  await session.start();
  session.setModuleAdmission(
    owner: session.backendSession!,
    module: 'hobbies',
    authorized: true,
    setActive: true,
  );
  session.setActiveModule('hobbies');
  final api = AndrilApiClient(
    AppConfig.fromValues(
      environment: 'development',
      supabaseUrl: 'https://synthetic.supabase.co',
      publicKey: 'sb_publishable_synthetic',
      apiBaseUrl: 'https://andril.invalid:8443/',
    ),
    session,
    adapter: _HobbiesRouterHttpAdapter(),
  );
  return (
    session: session,
    api: api,
    mapRepo: () => HttpHobbiesMapFlightPointsRepository(
      sessionController: session,
      apiClient: api,
    ),
    communityRepo: () => HttpHobbiesCommunityRepository(
      sessionController: session,
      apiClient: api,
    ),
    dispose: () {
      api.close();
      session.dispose();
    },
  );
}

/// Test access policy implementation for verifying static route guards.
class _TestHobbiesAccessPolicy implements HobbiesAccessPolicy {
  @override
  final bool isAuthenticated;

  @override
  final bool isHobbiesActivated;

  const _TestHobbiesAccessPolicy({
    required this.isAuthenticated,
    required this.isHobbiesActivated,
  });
}

/// Reactive test access policy for verifying runtime session/access changes.
class _MutableReactiveHobbiesAccessPolicy extends ChangeNotifier
    implements HobbiesAccessPolicy {
  @override
  bool isAuthenticated;

  @override
  bool isHobbiesActivated;

  _MutableReactiveHobbiesAccessPolicy({
    required this.isAuthenticated,
    required this.isHobbiesActivated,
  });

  void setAuthenticated(bool value) {
    if (isAuthenticated != value) {
      isAuthenticated = value;
      notifyListeners();
    }
  }

  void setHobbiesActivated(bool value) {
    if (isHobbiesActivated != value) {
      isHobbiesActivated = value;
      notifyListeners();
    }
  }
}

/// Fake repository for simulating media retrieval in routing tests.
class _FakeHobbiesGalleryRepository implements HobbiesGalleryRepository {
  List<HobbiesMedia> mediaToReturn;
  Completer<List<HobbiesMedia>>? completer;
  int callCount = 0;

  _FakeHobbiesGalleryRepository({
    List<HobbiesMedia>? media,
    this.completer,
  }) : mediaToReturn = media ?? <HobbiesMedia>[];

  @override
  Future<List<HobbiesMedia>> listMedia() async {
    callCount++;
    if (completer != null) {
      return completer!.future;
    }
    return mediaToReturn;
  }
}

Widget _buildHobbiesRouterApp(GoRouter router) {
  return MaterialApp.router(
    theme: HobbiesTheme.lightTheme,
    routerConfig: router,
  );
}

void main() {
  group('HobbiesRouter (M3-CP-02C-07-R01)', () {
    final DateTime testDate = DateTime(2026, 11, 27, 10, 0);

    final HobbiesMedia testItem1 = HobbiesMedia(
      id: 'hob-media-01',
      title: 'Ceramic Glazing Workshop',
      caption: 'Handmade pottery with teal glaze finish.',
      mediaUrl: 'https://cdn.example.internal/media/pottery.jpg',
      hobbyTag: 'Pottery',
      createdAt: testDate,
    );

    final HobbiesMedia testItem2 = HobbiesMedia(
      id: 'hob-media-02',
      title: 'Bonsai Pruning Technique',
      caption: 'Japanese maple shaping.',
      mediaUrl: 'https://cdn.example.internal/media/bonsai.jpg',
      hobbyTag: 'Gardening',
      createdAt: testDate,
    );

    const authorizedPolicy = _TestHobbiesAccessPolicy(
      isAuthenticated: true,
      isHobbiesActivated: true,
    );

    // -------------------------------------------------------------------------
    // 1. Gallery route registration
    // -------------------------------------------------------------------------
    testWidgets('1. Gallery route registration resolves successfully',
        (WidgetTester tester) async {
      final fakeRepo =
          _FakeHobbiesGalleryRepository(media: <HobbiesMedia>[testItem1]);
      final useCase = GetHobbiesGalleryMediaUseCase(fakeRepo);

      final router = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.gallery,
        galleryViewModelBuilder: () => HobbiesGalleryViewModel(useCase),
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path,
          HobbiesRoutes.gallery);
      expect(find.byType(HobbiesGalleryBinding), findsOneWidget);
      expect(find.byType(HobbiesGalleryScreen), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // 2. Authorized Hobbies navigation opens Gallery Binding
    // -------------------------------------------------------------------------
    testWidgets('2. Authorized Hobbies navigation opens Gallery Binding',
        (WidgetTester tester) async {
      final fakeRepo =
          _FakeHobbiesGalleryRepository(media: <HobbiesMedia>[testItem1]);
      final useCase = GetHobbiesGalleryMediaUseCase(fakeRepo);

      final router = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.home,
        galleryViewModelBuilder: () => HobbiesGalleryViewModel(useCase),
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      expect(
          router.routeInformationProvider.value.uri.path, HobbiesRoutes.home);
      expect(find.byType(HobbiesHomeScreen), findsOneWidget);
      expect(find.text('Andril'), findsOneWidget);
      final galleryCardFinder =
          find.byKey(const Key('hobbies_home_gallery_card'));
      await tester.ensureVisible(galleryCardFinder);
      await tester.pumpAndSettle();
      expect(galleryCardFinder, findsOneWidget);

      // Tap on the Photo Gallery card
      await tester.tap(galleryCardFinder);
      await tester.pumpAndSettle();

      // Verify Gallery Binding is displayed after tapping
      final bindingFinder = find.byType(HobbiesGalleryBinding);
      expect(bindingFinder, findsOneWidget);

      // Verify active Gallery route via GoRouterState obtained from the Gallery widget context
      final BuildContext galleryContext = tester.element(bindingFinder);
      final GoRouterState galleryState = GoRouterState.of(galleryContext);
      expect(galleryState.matchedLocation, equals(HobbiesRoutes.gallery));

      // Verify expected synthetic Gallery media is visible
      expect(find.text('Ceramic Glazing Workshop'), findsOneWidget);

      // Verify the navigation stack supports returning to Home
      expect(router.canPop(), isTrue);
      expect(Navigator.canPop(galleryContext), isTrue);
    });

    // -------------------------------------------------------------------------
    // 3. Back navigation returns correctly
    // -------------------------------------------------------------------------
    testWidgets('3. Back navigation returns correctly to Hobbies Home',
        (WidgetTester tester) async {
      final fakeRepo =
          _FakeHobbiesGalleryRepository(media: <HobbiesMedia>[testItem1]);
      final useCase = GetHobbiesGalleryMediaUseCase(fakeRepo);

      final router = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.home,
        galleryViewModelBuilder: () => HobbiesGalleryViewModel(useCase),
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      // Navigate to gallery via push from Hobbies Home
      final galleryCardFinder =
          find.byKey(const Key('hobbies_home_gallery_card'));
      await tester.ensureVisible(galleryCardFinder);
      await tester.pumpAndSettle();
      await tester.tap(galleryCardFinder);
      await tester.pumpAndSettle();

      // Verify Gallery opens successfully
      final bindingFinder = find.byType(HobbiesGalleryBinding);
      expect(bindingFinder, findsOneWidget);

      // Verify active Gallery route via GoRouterState obtained from the Gallery widget context
      final BuildContext galleryContext = tester.element(bindingFinder);
      final GoRouterState galleryState = GoRouterState.of(galleryContext);
      expect(galleryState.matchedLocation, equals(HobbiesRoutes.gallery));
      expect(find.text('Ceramic Glazing Workshop'), findsOneWidget);

      // Verify BackButton is visible
      final backButtonFinder = find.byType(BackButton);
      expect(backButtonFinder, findsOneWidget);

      // Tap the AppBar leading back button
      await tester.tap(backButtonFinder);
      await tester.pumpAndSettle();

      // Verify tapping BackButton returns to Hobbies Home
      expect(
          router.routeInformationProvider.value.uri.path, HobbiesRoutes.home);
      expect(find.byType(HobbiesHomeScreen), findsOneWidget);
      expect(find.text('Andril'), findsOneWidget);

      // Verify Gallery Binding and previous Gallery media are removed
      expect(find.byType(HobbiesGalleryBinding), findsNothing);
      expect(find.text('Ceramic Glazing Workshop'), findsNothing);
    });

    // -------------------------------------------------------------------------
    // 4. Inactive or unauthorized Hobbies access does not expose Gallery media
    // -------------------------------------------------------------------------
    testWidgets(
        '4. Inactive or unauthorized Hobbies access does not expose media',
        (WidgetTester tester) async {
      final fakeRepo =
          _FakeHobbiesGalleryRepository(media: <HobbiesMedia>[testItem1]);
      final useCase = GetHobbiesGalleryMediaUseCase(fakeRepo);

      // 4a. Unauthenticated access fails closed to welcome screen
      const unauthPolicy = _TestHobbiesAccessPolicy(
        isAuthenticated: false,
        isHobbiesActivated: false,
      );

      final unauthRouter = createHobbiesRouter(
        accessPolicy: unauthPolicy,
        initialLocation: HobbiesRoutes.gallery,
        galleryViewModelBuilder: () => HobbiesGalleryViewModel(useCase),
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(unauthRouter));
      await tester.pumpAndSettle();

      expect(unauthRouter.routeInformationProvider.value.uri.path,
          HobbiesRoutes.welcome);
      expect(find.byType(HobbiesGalleryBinding), findsNothing);
      expect(find.text('Ceramic Glazing Workshop'), findsNothing);
      expect(fakeRepo.callCount, equals(0));

      // 4b. Authenticated but unactivated access fails closed to access-denied screen
      const unactivatedPolicy = _TestHobbiesAccessPolicy(
        isAuthenticated: true,
        isHobbiesActivated: false,
      );

      final unactivatedRouter = createHobbiesRouter(
        accessPolicy: unactivatedPolicy,
        initialLocation: HobbiesRoutes.gallery,
        galleryViewModelBuilder: () => HobbiesGalleryViewModel(useCase),
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(unactivatedRouter));
      await tester.pumpAndSettle();

      expect(unactivatedRouter.routeInformationProvider.value.uri.path,
          HobbiesRoutes.accessDenied);
      expect(find.byType(HobbiesGalleryBinding), findsNothing);
      expect(find.text('Ceramic Glazing Workshop'), findsNothing);
      expect(fakeRepo.callCount, equals(0));
    });

    // -------------------------------------------------------------------------
    // 5. Missing required dependencies fail closed without fabricated data
    // -------------------------------------------------------------------------
    testWidgets(
        '5. Missing required dependencies fail closed without fabricated data',
        (WidgetTester tester) async {
      // No galleryViewModelBuilder provided
      final router = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.gallery,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path,
          HobbiesRoutes.gallery);
      // Must render pending screen, not crash or fabricate mock fixtures
      expect(find.text('Gallery Integration Pending'), findsOneWidget);
      expect(find.byType(HobbiesGalleryBinding), findsNothing);
      expect(find.text('Mock Photo'), findsNothing);
    });

    // -------------------------------------------------------------------------
    // 6. Initial retrieval occurs once
    // -------------------------------------------------------------------------
    testWidgets('6. Initial retrieval occurs exactly once upon entering route',
        (WidgetTester tester) async {
      final fakeRepo =
          _FakeHobbiesGalleryRepository(media: <HobbiesMedia>[testItem1]);
      final useCase = GetHobbiesGalleryMediaUseCase(fakeRepo);

      final router = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.gallery,
        galleryViewModelBuilder: () => HobbiesGalleryViewModel(useCase),
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      expect(fakeRepo.callCount, equals(1));
      expect(find.text('Ceramic Glazing Workshop'), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // 7. Parent rebuilds do not trigger duplicate retrieval
    // -------------------------------------------------------------------------
    testWidgets('7. Parent rebuilds do not trigger duplicate retrieval',
        (WidgetTester tester) async {
      final fakeRepo =
          _FakeHobbiesGalleryRepository(media: <HobbiesMedia>[testItem1]);
      final useCase = GetHobbiesGalleryMediaUseCase(fakeRepo);

      final router = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.gallery,
        galleryViewModelBuilder: () => HobbiesGalleryViewModel(useCase),
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();
      expect(fakeRepo.callCount, equals(1));

      // Trigger parent widget rebuild
      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      expect(fakeRepo.callCount, equals(1));
    });

    // -------------------------------------------------------------------------
    // 8. Route-owned ViewModel disposal is correct where applicable
    // -------------------------------------------------------------------------
    testWidgets('8. Route-owned ViewModel disposal occurs on route unmount',
        (WidgetTester tester) async {
      final fakeRepo =
          _FakeHobbiesGalleryRepository(media: <HobbiesMedia>[testItem1]);
      final useCase = GetHobbiesGalleryMediaUseCase(fakeRepo);
      HobbiesGalleryViewModel? createdViewModel;

      final router = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.gallery,
        galleryViewModelBuilder: () {
          createdViewModel = HobbiesGalleryViewModel(useCase);
          return createdViewModel!;
        },
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();
      expect(createdViewModel, isNotNull);
      expect(createdViewModel!.isDisposed, isFalse);

      // Navigate away from the route
      router.go(HobbiesRoutes.home);
      await tester.pumpAndSettle();

      // Route-owned ViewModel must be disposed
      expect(createdViewModel!.isDisposed, isTrue);
    });

    // -------------------------------------------------------------------------
    // 9. Arbitrary state.extra ViewModel is ignored and cannot supply private media
    // -------------------------------------------------------------------------
    testWidgets(
        '9. Arbitrary state.extra ViewModel is ignored and cannot supply private media',
        (WidgetTester tester) async {
      final trustedRepo =
          _FakeHobbiesGalleryRepository(media: <HobbiesMedia>[testItem1]);
      final trustedUseCase = GetHobbiesGalleryMediaUseCase(trustedRepo);

      final untrustedRepo =
          _FakeHobbiesGalleryRepository(media: <HobbiesMedia>[testItem2]);
      final untrustedUseCase = GetHobbiesGalleryMediaUseCase(untrustedRepo);
      final untrustedViewModel = HobbiesGalleryViewModel(untrustedUseCase);

      // 9a. With trusted builder present, state.extra is ignored in favor of builder
      final routerWithBuilder = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.home,
        galleryViewModelBuilder: () => HobbiesGalleryViewModel(trustedUseCase),
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(routerWithBuilder));
      await tester.pumpAndSettle();

      // Attempt to push gallery supplying arbitrary ViewModel via extra
      routerWithBuilder.push(HobbiesRoutes.gallery, extra: untrustedViewModel);
      await tester.pumpAndSettle();

      // Trusted media from builder appears; untrusted extra media NEVER appears
      expect(find.text('Ceramic Glazing Workshop'), findsOneWidget);
      expect(find.text('Bonsai Pruning Technique'), findsNothing);
      expect(untrustedRepo.callCount, equals(0));

      // 9b. Without trusted builder, passing state.extra still fails closed to pending screen
      final routerWithoutBuilder = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.home,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(routerWithoutBuilder));
      await tester.pumpAndSettle();

      routerWithoutBuilder.push(HobbiesRoutes.gallery,
          extra: untrustedViewModel);
      await tester.pumpAndSettle();

      // Displays safe pending screen; arbitrary ViewModel is ignored
      expect(find.text('Gallery Integration Pending'), findsOneWidget);
      expect(find.byType(HobbiesGalleryBinding), findsNothing);
      expect(find.text('Bonsai Pruning Technique'), findsNothing);
      expect(untrustedRepo.callCount, equals(0));

      untrustedViewModel.dispose();
    });

    // -------------------------------------------------------------------------
    // 10. Reopening the Gallery does not expose stale profile media
    // -------------------------------------------------------------------------
    testWidgets(
        '10. Reopening the Gallery produces fresh instance without stale data',
        (WidgetTester tester) async {
      int instanceCount = 0;
      final fakeRepo1 =
          _FakeHobbiesGalleryRepository(media: <HobbiesMedia>[testItem1]);
      final useCase1 = GetHobbiesGalleryMediaUseCase(fakeRepo1);

      final fakeRepo2 =
          _FakeHobbiesGalleryRepository(media: <HobbiesMedia>[testItem2]);
      final useCase2 = GetHobbiesGalleryMediaUseCase(fakeRepo2);

      final router = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.home,
        galleryViewModelBuilder: () {
          instanceCount++;
          if (instanceCount == 1) {
            return HobbiesGalleryViewModel(useCase1);
          } else {
            return HobbiesGalleryViewModel(useCase2);
          }
        },
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      // First visit to Gallery
      router.go(HobbiesRoutes.gallery);
      await tester.pumpAndSettle();
      expect(find.text('Ceramic Glazing Workshop'), findsOneWidget);
      expect(find.text('Bonsai Pruning Technique'), findsNothing);

      // Leave Gallery
      router.go(HobbiesRoutes.home);
      await tester.pumpAndSettle();

      // Second visit to Gallery (simulating profile switch or fresh session)
      router.go(HobbiesRoutes.gallery);
      await tester.pumpAndSettle();
      expect(find.text('Bonsai Pruning Technique'), findsOneWidget);
      expect(find.text('Ceramic Glazing Workshop'), findsNothing);
    });

    // -------------------------------------------------------------------------
    // 11. Existing Hobbies navigation remains functional
    // -------------------------------------------------------------------------
    testWidgets(
        '11. Existing Hobbies navigation destinations remain functional',
        (WidgetTester tester) async {
      final router = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.welcome,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      // Welcome screen renders
      expect(find.text('Explore your passions'), findsOneWidget);
      expect(find.byKey(const Key('hobbies_welcome_continue_button')),
          findsOneWidget);

      // Tap enter
      await tester.ensureVisible(
          find.byKey(const Key('hobbies_welcome_continue_button')));
      await tester.pumpAndSettle();
      await tester
          .tap(find.byKey(const Key('hobbies_welcome_continue_button')));
      await tester.pumpAndSettle();

      // Resolves to Hobbies Home
      expect(
          router.routeInformationProvider.value.uri.path, HobbiesRoutes.home);
      expect(find.byType(HobbiesHomeScreen), findsOneWidget);
      expect(find.text('Andril'), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // 12. No cross-module route or profile-data leakage
    // -------------------------------------------------------------------------
    testWidgets('12. Non-hobbies locations fail closed to Hobbies Welcome',
        (WidgetTester tester) async {
      final router = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: '/learning/home',
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      // Non-hobbies path is isolated and redirected to Hobbies Welcome
      expect(router.routeInformationProvider.value.uri.path,
          HobbiesRoutes.welcome);
      expect(find.text('Learning Home'), findsNothing);
      expect(find.text('Explore your passions'), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // 13. Safe behavior when the backend integration is unavailable
    // -------------------------------------------------------------------------
    testWidgets(
        '13. Production policy fails closed pending backend integration',
        (WidgetTester tester) async {
      const prodPolicy = ProductionHobbiesAccessPolicy();
      expect(prodPolicy.isAuthenticated, isFalse);
      expect(prodPolicy.isHobbiesActivated, isFalse);

      final router = createHobbiesRouter(
        accessPolicy: prodPolicy,
        initialLocation: HobbiesRoutes.home,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      // Protected home route redirects to welcome under production default policy
      expect(router.routeInformationProvider.value.uri.path,
          HobbiesRoutes.welcome);
      expect(find.text('Explore your passions'), findsOneWidget);
      expect(find.text('Hobbies Home'), findsNothing);
    });

    // -------------------------------------------------------------------------
    // 14. Welcome button achieves required WCAG AA normal-text contrast (>= 4.5:1)
    // -------------------------------------------------------------------------
    testWidgets('14. Welcome button achieves required WCAG AA contrast',
        (WidgetTester tester) async {
      final router = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.welcome,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      // Find the welcome continue button
      final buttonFinder =
          find.byKey(const Key('hobbies_welcome_continue_button'));
      expect(buttonFinder, findsOneWidget);
      final FilledButton buttonWidget =
          tester.widget<FilledButton>(buttonFinder);

      // Resolve the actual enabled-state button colors without fallbacks
      final Color? background =
          buttonWidget.style?.backgroundColor?.resolve(<WidgetState>{});
      final Color? foreground =
          buttonWidget.style?.foregroundColor?.resolve(<WidgetState>{});

      // Assert both resolved colors are non-null before evaluating their values
      expect(background, isNotNull);
      expect(foreground, isNotNull);

      // Verify exact theme token adherence
      expect(background, equals(const Color(0xFF087D3D)));
      expect(foreground, equals(Colors.white));

      // Calculate contrast ratio using Flutter Color.computeLuminance()
      final double l1 = background!.computeLuminance();
      final double l2 = foreground!.computeLuminance();
      final double contrastRatio =
          (math.max(l1, l2) + 0.05) / (math.min(l1, l2) + 0.05);

      // WCAG AA requirement for normal text is at least 4.5:1
      expect(contrastRatio, greaterThanOrEqualTo(4.5));
    });

    // -------------------------------------------------------------------------
    // 15. Reactive access invalidation: Logout while Gallery is open
    // -------------------------------------------------------------------------
    testWidgets(
        '15. Logout while Gallery is open immediately removes protected content',
        (WidgetTester tester) async {
      final fakeRepo =
          _FakeHobbiesGalleryRepository(media: <HobbiesMedia>[testItem1]);
      final useCase = GetHobbiesGalleryMediaUseCase(fakeRepo);
      HobbiesGalleryViewModel? createdViewModel;

      final reactivePolicy = _MutableReactiveHobbiesAccessPolicy(
        isAuthenticated: true,
        isHobbiesActivated: true,
      );

      final router = createHobbiesRouter(
        accessPolicy: reactivePolicy,
        initialLocation: HobbiesRoutes.gallery,
        galleryViewModelBuilder: () {
          createdViewModel = HobbiesGalleryViewModel(useCase);
          return createdViewModel!;
        },
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path,
          HobbiesRoutes.gallery);
      expect(find.text('Ceramic Glazing Workshop'), findsOneWidget);
      expect(createdViewModel!.isDisposed, isFalse);

      // Trigger user logout while Gallery is currently mounted
      reactivePolicy.setAuthenticated(false);
      await tester.pumpAndSettle();

      // Must fail closed to welcome, removing protected content immediately
      expect(router.routeInformationProvider.value.uri.path,
          HobbiesRoutes.welcome);
      expect(find.byType(HobbiesGalleryBinding), findsNothing);
      expect(find.text('Ceramic Glazing Workshop'), findsNothing);
      expect(find.text('Explore your passions'), findsOneWidget);
      // Route unmount must dispose the route-owned ViewModel
      expect(createdViewModel!.isDisposed, isTrue);
    });

    // -------------------------------------------------------------------------
    // 16. Reactive access invalidation: Module deactivation while Gallery is open
    // -------------------------------------------------------------------------
    testWidgets(
        '16. Module deactivation while Gallery is open immediately invalidates access',
        (WidgetTester tester) async {
      final fakeRepo =
          _FakeHobbiesGalleryRepository(media: <HobbiesMedia>[testItem1]);
      final useCase = GetHobbiesGalleryMediaUseCase(fakeRepo);
      HobbiesGalleryViewModel? createdViewModel;

      final reactivePolicy = _MutableReactiveHobbiesAccessPolicy(
        isAuthenticated: true,
        isHobbiesActivated: true,
      );

      final router = createHobbiesRouter(
        accessPolicy: reactivePolicy,
        initialLocation: HobbiesRoutes.gallery,
        galleryViewModelBuilder: () {
          createdViewModel = HobbiesGalleryViewModel(useCase);
          return createdViewModel!;
        },
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path,
          HobbiesRoutes.gallery);
      expect(find.text('Ceramic Glazing Workshop'), findsOneWidget);

      // Trigger Hobbies module deactivation
      reactivePolicy.setHobbiesActivated(false);
      await tester.pumpAndSettle();

      // Must fail closed to access denied screen
      expect(router.routeInformationProvider.value.uri.path,
          HobbiesRoutes.accessDenied);
      expect(find.byType(HobbiesGalleryBinding), findsNothing);
      expect(find.text('Ceramic Glazing Workshop'), findsNothing);
      expect(find.text('Hobbies setup required'), findsOneWidget);
      expect(createdViewModel!.isDisposed, isTrue);
    });

    // -------------------------------------------------------------------------
    // 17. Delayed media responses after access invalidation are safely dropped
    // -------------------------------------------------------------------------
    testWidgets(
        '17. Stale delayed media responses after access invalidation are dropped',
        (WidgetTester tester) async {
      final completer = Completer<List<HobbiesMedia>>();
      final fakeRepo = _FakeHobbiesGalleryRepository(completer: completer);
      final useCase = GetHobbiesGalleryMediaUseCase(fakeRepo);

      final reactivePolicy = _MutableReactiveHobbiesAccessPolicy(
        isAuthenticated: true,
        isHobbiesActivated: true,
      );

      final router = createHobbiesRouter(
        accessPolicy: reactivePolicy,
        initialLocation: HobbiesRoutes.gallery,
        galleryViewModelBuilder: () => HobbiesGalleryViewModel(useCase),
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      // Single frame pump: request is in-flight
      await tester.pump();
      expect(fakeRepo.callCount, equals(1));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      // Identity session invalidated while request is in-flight
      reactivePolicy.setAuthenticated(false);
      await tester.pumpAndSettle();

      // Redirected to Welcome
      expect(router.routeInformationProvider.value.uri.path,
          HobbiesRoutes.welcome);
      expect(find.byType(HobbiesGalleryBinding), findsNothing);

      // Complete delayed response after unmount
      completer.complete(<HobbiesMedia>[testItem1]);
      await tester.pumpAndSettle();

      // Must complete without exceptions and never leak or render media
      expect(tester.takeException(), isNull);
      expect(find.text('Ceramic Glazing Workshop'), findsNothing);
      expect(find.text('Explore your passions'), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // 18. Hero Banner Slide 3 Gallery entry navigates to Gallery
    // -------------------------------------------------------------------------
    testWidgets('18. Hero Banner Slide 3 Gallery entry navigates to Gallery',
        (WidgetTester tester) async {
      final fakeRepo =
          _FakeHobbiesGalleryRepository(media: <HobbiesMedia>[testItem1]);
      final useCase = GetHobbiesGalleryMediaUseCase(fakeRepo);

      final router = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.home,
        galleryViewModelBuilder: () => HobbiesGalleryViewModel(useCase),
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      expect(find.byType(HobbiesHomeScreen), findsOneWidget);

      // Perform genuine horizontal swipe gestures on the Hero Banner PageView to reach Slide 3
      final pageViewFinder =
          find.byKey(const Key('hobbies_hero_banner_page_view'));
      await tester.ensureVisible(pageViewFinder);
      await tester.pumpAndSettle();

      final Size pageSize = tester.getSize(pageViewFinder);
      final Offset center = tester.getCenter(pageViewFinder);

      // Slide 1 -> Slide 2
      await tester.dragFrom(center, Offset(-(pageSize.width * 0.70), 0.0));
      await tester.pumpAndSettle();

      // Slide 2 -> Slide 3
      await tester.dragFrom(center, Offset(-(pageSize.width * 0.70), 0.0));
      await tester.pumpAndSettle();

      // Find Slide 3 CTA button and tap it
      final bannerGalleryBtn =
          find.byKey(const Key('hobbies_hero_banner_gallery_btn'));
      await tester.ensureVisible(bannerGalleryBtn);
      await tester.pumpAndSettle();
      expect(bannerGalleryBtn, findsOneWidget);
      await tester.tap(bannerGalleryBtn);
      await tester.pumpAndSettle();

      // Verify Gallery is opened
      final bindingFinder = find.byType(HobbiesGalleryBinding);
      expect(bindingFinder, findsOneWidget);
      expect(find.text('Ceramic Glazing Workshop'), findsOneWidget);

      // Verify pop returns to Home
      expect(router.canPop(), isTrue);
      router.pop();
      await tester.pumpAndSettle();
      expect(find.byType(HobbiesHomeScreen), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // 19. Bottom Gallery Entry Card navigates to Gallery
    // -------------------------------------------------------------------------
    testWidgets('19. Bottom Gallery Entry Card navigates to Gallery',
        (WidgetTester tester) async {
      final fakeRepo =
          _FakeHobbiesGalleryRepository(media: <HobbiesMedia>[testItem1]);
      final useCase = GetHobbiesGalleryMediaUseCase(fakeRepo);

      final router = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.home,
        galleryViewModelBuilder: () => HobbiesGalleryViewModel(useCase),
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      expect(find.byType(HobbiesHomeScreen), findsOneWidget);

      // Scroll down to ensure bottom gallery entry card is visible
      final entryCardFinder =
          find.byKey(const Key('hobbies_home_gallery_entry_card'));
      await tester.ensureVisible(entryCardFinder);
      await tester.pumpAndSettle();

      expect(entryCardFinder, findsOneWidget);
      await tester.tap(entryCardFinder);
      await tester.pumpAndSettle();

      // Verify Gallery is opened
      final bindingFinder = find.byType(HobbiesGalleryBinding);
      expect(bindingFinder, findsOneWidget);
      expect(find.text('Ceramic Glazing Workshop'), findsOneWidget);

      // Verify pop returns to Home
      expect(router.canPop(), isTrue);
      router.pop();
      await tester.pumpAndSettle();
      expect(find.byType(HobbiesHomeScreen), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // 20. Reactive logout while Home is open immediately removes protected content
    // -------------------------------------------------------------------------
    testWidgets(
        '20. Reactive logout while Home is open immediately removes protected content',
        (WidgetTester tester) async {
      final reactivePolicy = _MutableReactiveHobbiesAccessPolicy(
        isAuthenticated: true,
        isHobbiesActivated: true,
      );

      final router = createHobbiesRouter(
        accessPolicy: reactivePolicy,
        initialLocation: HobbiesRoutes.home,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      expect(find.byType(HobbiesHomeScreen), findsOneWidget);

      // Session revoked
      reactivePolicy.setAuthenticated(false);
      await tester.pumpAndSettle();

      // Redirected to Welcome and Home is removed
      expect(router.routeInformationProvider.value.uri.path,
          HobbiesRoutes.welcome);
      expect(find.byType(HobbiesHomeScreen), findsNothing);
      expect(find.text('Explore your passions'), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // 21. Reactive Hobbies deactivation while Home is open immediately invalidates access
    // -------------------------------------------------------------------------
    testWidgets(
        '21. Reactive Hobbies deactivation while Home is open immediately invalidates access',
        (WidgetTester tester) async {
      final reactivePolicy = _MutableReactiveHobbiesAccessPolicy(
        isAuthenticated: true,
        isHobbiesActivated: true,
      );

      final router = createHobbiesRouter(
        accessPolicy: reactivePolicy,
        initialLocation: HobbiesRoutes.home,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      expect(find.byType(HobbiesHomeScreen), findsOneWidget);

      // Module deactivated
      reactivePolicy.setHobbiesActivated(false);
      await tester.pumpAndSettle();

      // Redirected to Access Denied and Home is removed
      expect(router.routeInformationProvider.value.uri.path,
          HobbiesRoutes.accessDenied);
      expect(find.byType(HobbiesHomeScreen), findsNothing);
      expect(find.text('Hobbies setup required'), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // 22. Notification entry point opens safely; other unsupported actions stay disabled.
    // -------------------------------------------------------------------------
    testWidgets(
        '22. Notifications and unavailable destinations open safely without service identity',
        (WidgetTester tester) async {
      final router = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.home,
        notificationsResolver: () => null,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      expect(find.byType(HobbiesHomeScreen), findsOneWidget);

      // Missing notification identity opens a safe unavailable screen.
      final notificationBtn =
          find.byKey(const Key('hobbies_app_header_notifications_button'));
      expect(notificationBtn, findsOneWidget);
      expect(tester.widget<IconButton>(notificationBtn).onPressed, isNotNull);
      await tester.tap(notificationBtn);
      await tester.pumpAndSettle();

      expect(find.text('Notifications unavailable'), findsOneWidget);
      router.pop();
      await tester.pumpAndSettle();
      expect(find.byType(HobbiesHomeScreen), findsOneWidget);

      // Navigation remains available; the destination withholds unverified data.
      final xpCard = find.byKey(const Key('hobbies_xp_card_inkwell'));
      expect(xpCard, findsOneWidget);
      await tester.ensureVisible(xpCard);
      await tester.pumpAndSettle();

      final Semantics xpSemantics = tester.widget<Semantics>(
        find
            .descendant(
              of: find.byType(HobbiesXpCard),
              matching: find.byType(Semantics),
            )
            .first,
      );
      expect(xpSemantics.properties.enabled, isTrue);
      expect(xpSemantics.properties.button, isTrue);

      await tester.tap(xpCard);
      await tester.pumpAndSettle();
      expect(find.text('Hobbies XP Unavailable'), findsOneWidget);
      router.pop();
      await tester.pumpAndSettle();

      expect(
          router.routeInformationProvider.value.uri.path, HobbiesRoutes.home);
      expect(find.byType(HobbiesHomeScreen), findsOneWidget);

      // Diary renders an honest unavailable persistence state.
      final diaryCard =
          find.byKey(const Key('hobbies_quick_action_diary_card'));
      expect(diaryCard, findsOneWidget);
      await tester.ensureVisible(diaryCard);
      await tester.pumpAndSettle();

      final Semantics diarySemantics = tester.widget<Semantics>(
        find
            .descendant(
              of: diaryCard,
              matching: find.byType(Semantics),
            )
            .first,
      );
      expect(diarySemantics.properties.enabled, isTrue);

      await tester.tap(diaryCard);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('hobbies_diary_unavailable_banner')),
          findsOneWidget);
      router.pop();
      await tester.pumpAndSettle();

      expect(
          router.routeInformationProvider.value.uri.path, HobbiesRoutes.home);
      expect(find.byType(HobbiesHomeScreen), findsOneWidget);

      // Map remains reachable without fabricating attraction data.
      final mapCard = find.byKey(const Key('hobbies_quick_action_map_card'));
      expect(mapCard, findsOneWidget);
      await tester.ensureVisible(mapCard);
      await tester.pumpAndSettle();

      final Semantics mapSemantics = tester.widget<Semantics>(
        find
            .descendant(
              of: mapCard,
              matching: find.byType(Semantics),
            )
            .first,
      );
      expect(mapSemantics.properties.enabled, isTrue);

      await tester.tap(mapCard);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('hobbies_map_unavailable_state')),
          findsOneWidget);
      router.pop();
      await tester.pumpAndSettle();

      expect(
          router.routeInformationProvider.value.uri.path, HobbiesRoutes.home);
      expect(find.byType(HobbiesHomeScreen), findsOneWidget);
      expect(router.canPop(), isFalse);
    });

    // -------------------------------------------------------------------------
    // 23. No duplicate Gallery entry keys across Home screen
    // -------------------------------------------------------------------------
    testWidgets('23. No duplicate Gallery entry keys across Home screen',
        (WidgetTester tester) async {
      final router = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.home,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      // Swipe Hero Banner PageView to Slide 3 using genuine swipe gestures
      // so Slide 3 Gallery CTA is rendered into the active widget tree
      final pageViewFinder =
          find.byKey(const Key('hobbies_hero_banner_page_view'));
      await tester.ensureVisible(pageViewFinder);
      await tester.pumpAndSettle();

      final Size pageSize = tester.getSize(pageViewFinder);
      final Offset center = tester.getCenter(pageViewFinder);

      // Slide 1 -> Slide 2
      await tester.dragFrom(center, Offset(-(pageSize.width * 0.70), 0.0));
      await tester.pumpAndSettle();

      // Slide 2 -> Slide 3
      await tester.dragFrom(center, Offset(-(pageSize.width * 0.70), 0.0));
      await tester.pumpAndSettle();

      // Verify each of the three distinct Gallery entry keys appears exactly once
      expect(
          find.byKey(const Key('hobbies_home_gallery_card')), findsOneWidget);
      expect(find.byKey(const Key('hobbies_hero_banner_gallery_btn')),
          findsOneWidget);
      expect(find.byKey(const Key('hobbies_home_gallery_entry_card')),
          findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // 24. Integrated Home route renders bottom navigation with Home selected
    // -------------------------------------------------------------------------
    testWidgets(
        '24. Integrated Home route renders exactly one HobbiesBottomNavBar with Home selected',
        (WidgetTester tester) async {
      final router = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.home,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      expect(find.byType(HobbiesHomeScreen), findsOneWidget);
      expect(find.byType(HobbiesBottomNavBar), findsOneWidget);
      expect(find.byKey(HobbiesBottomNavBar.rootKey), findsOneWidget);

      final Semantics homeTab =
          tester.widget<Semantics>(find.byKey(HobbiesNavTab.home.key));
      expect(homeTab.properties.selected, isTrue);

      final Semantics exploreTab =
          tester.widget<Semantics>(find.byKey(HobbiesNavTab.explore.key));
      expect(exploreTab.properties.selected, isFalse);
      expect(exploreTab.properties.enabled, isTrue);

      final Semantics clubsTab =
          tester.widget<Semantics>(find.byKey(HobbiesNavTab.clubs.key));
      expect(clubsTab.properties.selected, isFalse);
      expect(clubsTab.properties.enabled, isTrue);

      final Semantics chatTab =
          tester.widget<Semantics>(find.byKey(HobbiesNavTab.chat.key));
      expect(chatTab.properties.selected, isFalse);
      expect(chatTab.properties.enabled, isFalse);

      final Semantics profileTab =
          tester.widget<Semantics>(find.byKey(HobbiesNavTab.profile.key));
      expect(profileTab.properties.selected, isFalse);
      expect(profileTab.properties.enabled, isTrue);
    });

    // -------------------------------------------------------------------------
    // 25. Gallery navigation hides/covers Home bottom navigation bar
    // -------------------------------------------------------------------------
    testWidgets(
        '25. Navigating to Gallery route hides or covers the Home bottom navigation bar',
        (WidgetTester tester) async {
      final fakeRepo =
          _FakeHobbiesGalleryRepository(media: <HobbiesMedia>[testItem1]);
      final useCase = GetHobbiesGalleryMediaUseCase(fakeRepo);

      final router = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.home,
        galleryViewModelBuilder: () => HobbiesGalleryViewModel(useCase),
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      expect(find.byType(HobbiesBottomNavBar), findsOneWidget);

      // Navigate to Gallery via Home Quick Action Gallery card
      final galleryCard = find.byKey(const Key('hobbies_home_gallery_card'));
      await tester.ensureVisible(galleryCard);
      await tester.pumpAndSettle();
      await tester.tap(galleryCard);
      await tester.pumpAndSettle();

      // Verify Gallery destination is mounted via its binding (context.push())
      expect(find.byType(HobbiesGalleryBinding), findsOneWidget);
      expect(find.text('Ceramic Glazing Workshop'), findsOneWidget);
      expect(router.canPop(), isTrue);

      // Bottom navigation bar must not be visible while Gallery is active
      expect(find.byType(HobbiesBottomNavBar), findsNothing);

      // Pop back to Home
      router.pop();
      await tester.pumpAndSettle();

      expect(find.byType(HobbiesHomeScreen), findsOneWidget);
      expect(find.byType(HobbiesBottomNavBar), findsOneWidget);

      // Home tab remains selected after returning from Gallery
      final Semantics restoredHomeTab =
          tester.widget<Semantics>(find.byKey(HobbiesNavTab.home.key));
      expect(restoredHomeTab.properties.selected, isTrue);

      // Explore and Clubs tabs remain enabled
      final Semantics exploreTab =
          tester.widget<Semantics>(find.byKey(HobbiesNavTab.explore.key));
      expect(exploreTab.properties.enabled, isTrue);

      final Semantics clubsTab =
          tester.widget<Semantics>(find.byKey(HobbiesNavTab.clubs.key));
      expect(clubsTab.properties.enabled, isTrue);

      final Semantics profileTab =
          tester.widget<Semantics>(find.byKey(HobbiesNavTab.profile.key));
      expect(profileTab.properties.enabled, isTrue);

      // Remaining unavailable tab (Chat owned by M4) stays disabled
      final Semantics chatTabSemantics =
          tester.widget<Semantics>(find.byKey(HobbiesNavTab.chat.key));
      expect(chatTabSemantics.properties.enabled, isFalse,
          reason: 'Chat tab must remain disabled after Gallery pop');
    });

    // -------------------------------------------------------------------------
    // 26. Logout or deactivation evicts protected Home content and bottom navigation
    // -------------------------------------------------------------------------
    testWidgets(
        '26. Reactive logout or deactivation removes Home and BottomNavBar from tree',
        (WidgetTester tester) async {
      final reactivePolicy = _MutableReactiveHobbiesAccessPolicy(
        isAuthenticated: true,
        isHobbiesActivated: true,
      );

      final router = createHobbiesRouter(
        accessPolicy: reactivePolicy,
        initialLocation: HobbiesRoutes.home,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      expect(find.byType(HobbiesHomeScreen), findsOneWidget);
      expect(find.byType(HobbiesBottomNavBar), findsOneWidget);

      // Trigger logout
      reactivePolicy.setAuthenticated(false);
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path,
          HobbiesRoutes.welcome);
      expect(find.byType(HobbiesHomeScreen), findsNothing);
      expect(find.byType(HobbiesBottomNavBar), findsNothing);

      // Re-authenticate and deactivate hobbies
      reactivePolicy.setAuthenticated(true);
      await tester.pumpAndSettle();

      router.go(HobbiesRoutes.home);
      await tester.pumpAndSettle();
      expect(find.byType(HobbiesHomeScreen), findsOneWidget);
      expect(find.byType(HobbiesBottomNavBar), findsOneWidget);

      reactivePolicy.setHobbiesActivated(false);
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path,
          HobbiesRoutes.accessDenied);
      expect(find.byType(HobbiesHomeScreen), findsNothing);
      expect(find.byType(HobbiesBottomNavBar), findsNothing);
    });

    // -------------------------------------------------------------------------
    // 27. Navigation to /hobbies/people resolves HobbiesPeopleDiscoveryScreen
    // -------------------------------------------------------------------------
    testWidgets(
        '27. Authorized navigation to HobbiesRoutes.peopleDiscovery opens discovery screen',
        (WidgetTester tester) async {
      const accessPolicy = _TestHobbiesAccessPolicy(
        isAuthenticated: true,
        isHobbiesActivated: true,
      );

      final router = createHobbiesRouter(
        accessPolicy: accessPolicy,
        initialLocation: HobbiesRoutes.home,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      expect(find.byType(HobbiesHomeScreen), findsOneWidget);

      // Navigate to /hobbies/people
      router.go(HobbiesRoutes.peopleDiscovery);
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path,
          HobbiesRoutes.peopleDiscovery);
      expect(find.byType(HobbiesPeopleDiscoveryScreen), findsOneWidget);

      // Tap back button
      await tester.tap(find.byKey(const Key('hobbies_discovery_back_button')));
      await tester.pumpAndSettle();

      expect(
          router.routeInformationProvider.value.uri.path, HobbiesRoutes.home);
      expect(find.byType(HobbiesHomeScreen), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // 28. Unauthorized access to /hobbies/people fails closed
    // -------------------------------------------------------------------------
    testWidgets(
        '28. Unauthorized access to HobbiesRoutes.peopleDiscovery fails closed',
        (WidgetTester tester) async {
      // Unauthenticated
      final unauthRouter = createHobbiesRouter(
        accessPolicy: const _TestHobbiesAccessPolicy(
          isAuthenticated: false,
          isHobbiesActivated: false,
        ),
        initialLocation: HobbiesRoutes.peopleDiscovery,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(unauthRouter));
      await tester.pumpAndSettle();

      expect(unauthRouter.routeInformationProvider.value.uri.path,
          HobbiesRoutes.welcome);
      expect(find.byType(HobbiesPeopleDiscoveryScreen), findsNothing);

      // Authenticated but unactivated
      final unactivatedRouter = createHobbiesRouter(
        accessPolicy: const _TestHobbiesAccessPolicy(
          isAuthenticated: true,
          isHobbiesActivated: false,
        ),
        initialLocation: HobbiesRoutes.peopleDiscovery,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(unactivatedRouter));
      await tester.pumpAndSettle();

      expect(unactivatedRouter.routeInformationProvider.value.uri.path,
          HobbiesRoutes.accessDenied);
      expect(find.byType(HobbiesPeopleDiscoveryScreen), findsNothing);
    });

    // -------------------------------------------------------------------------
    // 29. Home Hero Banner Explore button navigates to /hobbies/people
    // -------------------------------------------------------------------------
    testWidgets(
        '29. Home Hero Banner Explore button navigates to HobbiesRoutes.peopleDiscovery',
        (WidgetTester tester) async {
      final router = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.home,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      expect(find.byType(HobbiesHomeScreen), findsOneWidget);

      final exploreBtn =
          find.byKey(const Key('hobbies_hero_banner_explore_btn'));
      await tester.ensureVisible(exploreBtn);
      await tester.pumpAndSettle();
      expect(exploreBtn, findsOneWidget);

      await tester.tap(exploreBtn);
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path,
          HobbiesRoutes.peopleDiscovery);
      expect(find.byType(HobbiesPeopleDiscoveryScreen), findsOneWidget);
      expect(find.byType(HobbiesHomeScreen), findsNothing);
    });

    // -------------------------------------------------------------------------
    // 30. Home Explore section header See all navigates to /hobbies/people
    // -------------------------------------------------------------------------
    testWidgets(
        '30. Home Explore section header See all navigates to HobbiesRoutes.peopleDiscovery',
        (WidgetTester tester) async {
      final router = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.home,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      expect(find.byType(HobbiesHomeScreen), findsOneWidget);

      final seeAllBtn = find.byKey(const Key('hobbies_home_explore_see_all'));
      await tester.ensureVisible(seeAllBtn);
      await tester.pumpAndSettle();
      expect(seeAllBtn, findsOneWidget);

      await tester.tap(seeAllBtn);
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path,
          HobbiesRoutes.peopleDiscovery);
      expect(find.byType(HobbiesPeopleDiscoveryScreen), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // 31. Home Bottom Navigation Explore tab navigates to /hobbies/people
    // -------------------------------------------------------------------------
    testWidgets(
        '31. Home Bottom Navigation Explore tab navigates to HobbiesRoutes.peopleDiscovery',
        (WidgetTester tester) async {
      final router = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.home,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      expect(find.byType(HobbiesHomeScreen), findsOneWidget);

      final exploreTabFinder = find.byKey(HobbiesNavTab.explore.key);
      expect(exploreTabFinder, findsOneWidget);

      await tester.tap(exploreTabFinder);
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path,
          HobbiesRoutes.peopleDiscovery);
      expect(find.byType(HobbiesPeopleDiscoveryScreen), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // 32. People Discovery Bottom Navigation Home tab returns to /hobbies/home
    // -------------------------------------------------------------------------
    testWidgets(
        '32. People Discovery Bottom Navigation Home tab returns to HobbiesRoutes.home',
        (WidgetTester tester) async {
      final router = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.peopleDiscovery,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      expect(find.byType(HobbiesPeopleDiscoveryScreen), findsOneWidget);

      final homeTabFinder = find.byKey(HobbiesNavTab.home.key);
      expect(homeTabFinder, findsOneWidget);

      await tester.tap(homeTabFinder);
      await tester.pumpAndSettle();

      expect(
          router.routeInformationProvider.value.uri.path, HobbiesRoutes.home);
      expect(find.byType(HobbiesHomeScreen), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // 33. Repeated selection of active bottom navigation tab does not duplicate routes
    // -------------------------------------------------------------------------
    testWidgets(
        '33. Repeated selection of active bottom navigation tab safely no-ops',
        (WidgetTester tester) async {
      final router = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.home,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      expect(find.byType(HobbiesHomeScreen), findsOneWidget);

      // Tap Home while on Home
      await tester.tap(find.byKey(HobbiesNavTab.home.key));
      await tester.pumpAndSettle();
      expect(
          router.routeInformationProvider.value.uri.path, HobbiesRoutes.home);

      // Navigate to Discovery
      await tester.tap(find.byKey(HobbiesNavTab.explore.key));
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path,
          HobbiesRoutes.peopleDiscovery);

      // Tap Explore while on Discovery
      await tester.tap(find.byKey(HobbiesNavTab.explore.key));
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path,
          HobbiesRoutes.peopleDiscovery);
      expect(find.byType(HobbiesPeopleDiscoveryScreen), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // 34. Home Recommended People See all navigates to /hobbies/people
    // -------------------------------------------------------------------------
    testWidgets(
        '34. Home Recommended People See all navigates to HobbiesRoutes.peopleDiscovery',
        (WidgetTester tester) async {
      final homeSupport = await _hobbiesHomeRepositoryBuilders();
      addTearDown(homeSupport.dispose);
      final router = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.home,
        mapRepositoryBuilder: homeSupport.mapRepo,
        communityRepositoryBuilder: homeSupport.communityRepo,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();

      expect(find.byType(HobbiesHomeScreen), findsOneWidget);

      final seeAllRecBtn =
          find.byKey(const Key('hobbies_recommended_people_see_all'));
      expect(seeAllRecBtn, findsOneWidget);
      await tester.ensureVisible(seeAllRecBtn);
      await tester.pumpAndSettle();
      expect(seeAllRecBtn, findsOneWidget);

      await tester.tap(seeAllRecBtn);
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path,
          HobbiesRoutes.peopleDiscovery);
      expect(find.byType(HobbiesPeopleDiscoveryScreen), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // 35. People Discovery renders bottom navigation bar with Explore selected
    // -------------------------------------------------------------------------
    testWidgets(
        '35. People Discovery renders bottom navigation bar with Explore selected and Home enabled',
        (WidgetTester tester) async {
      final router = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.peopleDiscovery,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      expect(find.byType(HobbiesPeopleDiscoveryScreen), findsOneWidget);
      expect(find.byType(HobbiesBottomNavBar), findsOneWidget);

      final Semantics exploreTab =
          tester.widget<Semantics>(find.byKey(HobbiesNavTab.explore.key));
      expect(exploreTab.properties.selected, isTrue);

      final Semantics homeTab =
          tester.widget<Semantics>(find.byKey(HobbiesNavTab.home.key));
      expect(homeTab.properties.selected, isFalse);
      expect(homeTab.properties.enabled, isTrue);

      final Semantics clubsTab =
          tester.widget<Semantics>(find.byKey(HobbiesNavTab.clubs.key));
      expect(clubsTab.properties.selected, isFalse);
      expect(clubsTab.properties.enabled, isTrue);

      final Semantics profileTab =
          tester.widget<Semantics>(find.byKey(HobbiesNavTab.profile.key));
      expect(profileTab.properties.enabled, isTrue);

      final Semantics chatTab =
          tester.widget<Semantics>(find.byKey(HobbiesNavTab.chat.key));
      expect(chatTab.properties.enabled, isFalse,
          reason: 'Chat tab must be disabled on Discovery');
    });

    // -------------------------------------------------------------------------
    // 36. Home Connections quick action card navigates to /hobbies/connections
    // -------------------------------------------------------------------------
    testWidgets(
        '36. Home Connections quick action card navigates to /hobbies/connections',
        (WidgetTester tester) async {
      final router = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.home,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      expect(find.byType(HobbiesHomeScreen), findsOneWidget);

      final connectionsCard =
          find.byKey(const Key('hobbies_quick_action_connections_card'));
      expect(connectionsCard, findsOneWidget);
      await tester.ensureVisible(connectionsCard);
      await tester.pumpAndSettle();

      final Semantics connectionsSemantics = tester.widget<Semantics>(
        find
            .descendant(
              of: connectionsCard,
              matching: find.byType(Semantics),
            )
            .first,
      );
      expect(connectionsSemantics.properties.enabled, isTrue);

      await tester.tap(connectionsCard);
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path,
          HobbiesRoutes.connections);
      expect(find.byType(HobbiesConnectionsScreen), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // 37. People Discovery Connections segment navigates to /hobbies/connections
    // -------------------------------------------------------------------------
    testWidgets(
        '37. People Discovery Connections segment navigates to /hobbies/connections',
        (WidgetTester tester) async {
      final router = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.peopleDiscovery,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      expect(find.byType(HobbiesPeopleDiscoveryScreen), findsOneWidget);

      final segmentConnections =
          find.byKey(const Key('hobbies_discovery_segment_1'));
      expect(segmentConnections, findsOneWidget);

      await tester.tap(segmentConnections);
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path,
          HobbiesRoutes.connections);
      expect(find.byType(HobbiesConnectionsScreen), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // 38. Connections screen Back button returns to /hobbies/home
    // -------------------------------------------------------------------------
    testWidgets('38. Connections screen Back button returns to /hobbies/home',
        (WidgetTester tester) async {
      final router = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.connections,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      expect(find.byType(HobbiesConnectionsScreen), findsOneWidget);

      final backBtn = find.byKey(const Key('hobbies_connections_back_button'));
      expect(backBtn, findsOneWidget);

      await tester.tap(backBtn);
      await tester.pumpAndSettle();

      expect(
          router.routeInformationProvider.value.uri.path, HobbiesRoutes.home);
      expect(find.byType(HobbiesHomeScreen), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // 39. Connections screen bottom navigation bar switches tabs
    // -------------------------------------------------------------------------
    testWidgets('39. Connections screen bottom navigation bar switches tabs',
        (WidgetTester tester) async {
      final router = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.connections,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      expect(find.byType(HobbiesConnectionsScreen), findsOneWidget);
      expect(find.byType(HobbiesBottomNavBar), findsOneWidget);

      // Tap Explore tab
      await tester.tap(find.byKey(HobbiesNavTab.explore.key));
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path,
          HobbiesRoutes.peopleDiscovery);
      expect(find.byType(HobbiesPeopleDiscoveryScreen), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // 40. Direct navigation to /hobbies/connections fails closed for unauthenticated
    // -------------------------------------------------------------------------
    testWidgets(
        '40. Direct navigation to /hobbies/connections fails closed to welcome for unauthenticated user',
        (WidgetTester tester) async {
      final router = createHobbiesRouter(
        accessPolicy: const _TestHobbiesAccessPolicy(
          isAuthenticated: false,
          isHobbiesActivated: false,
        ),
        initialLocation: HobbiesRoutes.connections,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path,
          HobbiesRoutes.welcome);
      expect(find.byType(HobbiesConnectionsScreen), findsNothing);
    });

    // -------------------------------------------------------------------------
    // 41. Direct navigation to /hobbies/connections fails closed for unactivated
    // -------------------------------------------------------------------------
    testWidgets(
        '41. Direct navigation to /hobbies/connections fails closed to access denied for unactivated user',
        (WidgetTester tester) async {
      final router = createHobbiesRouter(
        accessPolicy: const _TestHobbiesAccessPolicy(
          isAuthenticated: true,
          isHobbiesActivated: false,
        ),
        initialLocation: HobbiesRoutes.connections,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path,
          HobbiesRoutes.accessDenied);
      expect(find.byType(HobbiesConnectionsScreen), findsNothing);
    });

    // -------------------------------------------------------------------------
    // 42. Reactive session revocation while on /hobbies/connections
    // -------------------------------------------------------------------------
    testWidgets(
        '42. Reactive session revocation while on /hobbies/connections redirects to welcome',
        (WidgetTester tester) async {
      final policy = _MutableReactiveHobbiesAccessPolicy(
        isAuthenticated: true,
        isHobbiesActivated: true,
      );

      final router = createHobbiesRouter(
        accessPolicy: policy,
        initialLocation: HobbiesRoutes.connections,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path,
          HobbiesRoutes.connections);
      expect(find.byType(HobbiesConnectionsScreen), findsOneWidget);

      policy.setAuthenticated(false);
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path,
          HobbiesRoutes.welcome);
      expect(find.byType(HobbiesConnectionsScreen), findsNothing);
    });

    // -------------------------------------------------------------------------
    // 43. Direct navigation to /hobbies/clubs for authorized user
    // -------------------------------------------------------------------------
    testWidgets(
        '43. Direct navigation to /hobbies/clubs renders clubs screen for authenticated and activated user',
        (WidgetTester tester) async {
      final router = createHobbiesRouter(
        accessPolicy: const _TestHobbiesAccessPolicy(
          isAuthenticated: true,
          isHobbiesActivated: true,
        ),
        initialLocation: HobbiesRoutes.clubs,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      expect(
          router.routeInformationProvider.value.uri.path, HobbiesRoutes.clubs);
      expect(find.byType(HobbiesClubsDiscoveryScreen), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // 44. Direct navigation to /hobbies/clubs fails closed for unauthenticated
    // -------------------------------------------------------------------------
    testWidgets(
        '44. Direct navigation to /hobbies/clubs fails closed to welcome for unauthenticated user',
        (WidgetTester tester) async {
      final router = createHobbiesRouter(
        accessPolicy: const _TestHobbiesAccessPolicy(
          isAuthenticated: false,
          isHobbiesActivated: false,
        ),
        initialLocation: HobbiesRoutes.clubs,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path,
          HobbiesRoutes.welcome);
      expect(find.byType(HobbiesClubsDiscoveryScreen), findsNothing);
    });

    // -------------------------------------------------------------------------
    // 45. Direct navigation to /hobbies/clubs fails closed for unactivated
    // -------------------------------------------------------------------------
    testWidgets(
        '45. Direct navigation to /hobbies/clubs fails closed to access denied for unactivated user',
        (WidgetTester tester) async {
      final router = createHobbiesRouter(
        accessPolicy: const _TestHobbiesAccessPolicy(
          isAuthenticated: true,
          isHobbiesActivated: false,
        ),
        initialLocation: HobbiesRoutes.clubs,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path,
          HobbiesRoutes.accessDenied);
      expect(find.byType(HobbiesClubsDiscoveryScreen), findsNothing);
    });

    // -------------------------------------------------------------------------
    // 46. Reactive session revocation while on /hobbies/clubs
    // -------------------------------------------------------------------------
    testWidgets(
        '46. Reactive session revocation while on /hobbies/clubs redirects to welcome',
        (WidgetTester tester) async {
      final policy = _MutableReactiveHobbiesAccessPolicy(
        isAuthenticated: true,
        isHobbiesActivated: true,
      );

      final router = createHobbiesRouter(
        accessPolicy: policy,
        initialLocation: HobbiesRoutes.clubs,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      expect(
          router.routeInformationProvider.value.uri.path, HobbiesRoutes.clubs);
      expect(find.byType(HobbiesClubsDiscoveryScreen), findsOneWidget);

      policy.setAuthenticated(false);
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path,
          HobbiesRoutes.welcome);
      expect(find.byType(HobbiesClubsDiscoveryScreen), findsNothing);
    });

    // -------------------------------------------------------------------------
    // 47. Clubs screen Back button returns to /hobbies/home
    // -------------------------------------------------------------------------
    testWidgets('47. Clubs screen Back button returns to /hobbies/home',
        (WidgetTester tester) async {
      final router = createHobbiesRouter(
        accessPolicy: const _TestHobbiesAccessPolicy(
          isAuthenticated: true,
          isHobbiesActivated: true,
        ),
        initialLocation: HobbiesRoutes.clubs,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      expect(
          router.routeInformationProvider.value.uri.path, HobbiesRoutes.clubs);
      expect(find.byType(HobbiesClubsDiscoveryScreen), findsOneWidget);

      await tester.tap(find.byKey(const Key('hobbies_clubs_back_button')));
      await tester.pumpAndSettle();

      expect(
          router.routeInformationProvider.value.uri.path, HobbiesRoutes.home);
      expect(find.byType(HobbiesHomeScreen), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // 48. Clubs screen bottom navigation bar switches tabs
    // -------------------------------------------------------------------------
    testWidgets(
        '48. Clubs screen bottom navigation bar switches tabs to explore and home',
        (WidgetTester tester) async {
      final router = createHobbiesRouter(
        accessPolicy: const _TestHobbiesAccessPolicy(
          isAuthenticated: true,
          isHobbiesActivated: true,
        ),
        initialLocation: HobbiesRoutes.clubs,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      expect(
          router.routeInformationProvider.value.uri.path, HobbiesRoutes.clubs);

      // Tap Explore tab
      await tester.tap(find.byKey(HobbiesNavTab.explore.key));
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path,
          HobbiesRoutes.peopleDiscovery);
      expect(find.byType(HobbiesPeopleDiscoveryScreen), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // 49. Home Bottom Navigation Clubs tab navigates to /hobbies/clubs & back
    // -------------------------------------------------------------------------
    testWidgets(
        '49. Home Bottom Navigation Clubs tab navigates to /hobbies/clubs and returns to Home',
        (WidgetTester tester) async {
      final router = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.home,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      expect(
          router.routeInformationProvider.value.uri.path, HobbiesRoutes.home);

      await tester.tap(find.byKey(HobbiesNavTab.clubs.key));
      await tester.pumpAndSettle();

      expect(
          router.routeInformationProvider.value.uri.path, HobbiesRoutes.clubs);
      expect(find.byType(HobbiesClubsDiscoveryScreen), findsOneWidget);

      final Semantics clubsTab =
          tester.widget<Semantics>(find.byKey(HobbiesNavTab.clubs.key));
      expect(clubsTab.properties.selected, isTrue);
      expect(clubsTab.properties.enabled, isTrue);

      final Semantics profileTab =
          tester.widget<Semantics>(find.byKey(HobbiesNavTab.profile.key));
      expect(profileTab.properties.enabled, isTrue);

      final Semantics chatTab =
          tester.widget<Semantics>(find.byKey(HobbiesNavTab.chat.key));
      expect(chatTab.properties.enabled, isFalse,
          reason: 'Chat tab must remain disabled on Clubs');

      // Return to Home via bottom nav Home tab
      await tester.tap(find.byKey(HobbiesNavTab.home.key));
      await tester.pumpAndSettle();

      expect(
          router.routeInformationProvider.value.uri.path, HobbiesRoutes.home);
      expect(find.byType(HobbiesHomeScreen), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // 50. People Discovery Bottom Navigation Clubs tab navigates to /hobbies/clubs
    // -------------------------------------------------------------------------
    testWidgets(
        '50. People Discovery Bottom Navigation Clubs tab navigates to /hobbies/clubs and returns',
        (WidgetTester tester) async {
      final router = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.peopleDiscovery,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path,
          HobbiesRoutes.peopleDiscovery);

      await tester.tap(find.byKey(HobbiesNavTab.clubs.key));
      await tester.pumpAndSettle();

      expect(
          router.routeInformationProvider.value.uri.path, HobbiesRoutes.clubs);
      expect(find.byType(HobbiesClubsDiscoveryScreen), findsOneWidget);

      final Semantics clubsTab =
          tester.widget<Semantics>(find.byKey(HobbiesNavTab.clubs.key));
      expect(clubsTab.properties.selected, isTrue);

      // Return to People Discovery via Explore tab
      await tester.tap(find.byKey(HobbiesNavTab.explore.key));
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path,
          HobbiesRoutes.peopleDiscovery);
      expect(find.byType(HobbiesPeopleDiscoveryScreen), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // 51. Connections Bottom Navigation Clubs tab navigates to /hobbies/clubs
    // -------------------------------------------------------------------------
    testWidgets(
        '51. Connections Bottom Navigation Clubs tab navigates to /hobbies/clubs',
        (WidgetTester tester) async {
      final router = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.connections,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path,
          HobbiesRoutes.connections);

      final Semantics clubsTabOnConnections =
          tester.widget<Semantics>(find.byKey(HobbiesNavTab.clubs.key));
      expect(clubsTabOnConnections.properties.enabled, isTrue);

      await tester.tap(find.byKey(HobbiesNavTab.clubs.key));
      await tester.pumpAndSettle();

      expect(
          router.routeInformationProvider.value.uri.path, HobbiesRoutes.clubs);
      expect(find.byType(HobbiesClubsDiscoveryScreen), findsOneWidget);

      final Semantics clubsTabOnClubs =
          tester.widget<Semantics>(find.byKey(HobbiesNavTab.clubs.key));
      expect(clubsTabOnClubs.properties.selected, isTrue);
    });

    // -------------------------------------------------------------------------
    // 52. Active-tab idempotence while on /hobbies/clubs
    // -------------------------------------------------------------------------
    testWidgets(
        '52. Tapping already active Clubs tab on /hobbies/clubs safely no-ops',
        (WidgetTester tester) async {
      final router = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.clubs,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      expect(
          router.routeInformationProvider.value.uri.path, HobbiesRoutes.clubs);

      await tester.tap(find.byKey(HobbiesNavTab.clubs.key));
      await tester.pumpAndSettle();

      expect(
          router.routeInformationProvider.value.uri.path, HobbiesRoutes.clubs);
      expect(find.byType(HobbiesClubsDiscoveryScreen), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // 53. Direct navigation to /hobbies/clubs/:clubId fails closed if unauthenticated
    // -------------------------------------------------------------------------
    testWidgets(
        '53. Direct navigation to /hobbies/clubs/:clubId fails closed to welcome for unauthenticated user',
        (WidgetTester tester) async {
      final router = createHobbiesRouter(
        accessPolicy: const _TestHobbiesAccessPolicy(
          isAuthenticated: false,
          isHobbiesActivated: false,
        ),
        initialLocation: HobbiesRoutes.clubDetailsLocation('hobbies_club_01'),
        clubDetailsResolver: (_) => HobbiesClub.samplePreviewClubs.first,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path,
          HobbiesRoutes.welcome);
      expect(find.byType(HobbiesClubDetailsScreen), findsNothing);
    });

    // -------------------------------------------------------------------------
    // 54. Direct navigation to /hobbies/clubs/:clubId fails closed if unactivated
    // -------------------------------------------------------------------------
    testWidgets(
        '54. Direct navigation to /hobbies/clubs/:clubId fails closed to access denied for unactivated user',
        (WidgetTester tester) async {
      final router = createHobbiesRouter(
        accessPolicy: const _TestHobbiesAccessPolicy(
          isAuthenticated: true,
          isHobbiesActivated: false,
        ),
        initialLocation: HobbiesRoutes.clubDetailsLocation('hobbies_club_01'),
        clubDetailsResolver: (_) => HobbiesClub.samplePreviewClubs.first,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path,
          HobbiesRoutes.accessDenied);
      expect(find.byType(HobbiesClubDetailsScreen), findsNothing);
    });

    // -------------------------------------------------------------------------
    // 55. Authorized navigation to /hobbies/clubs/:clubId without resolver fails closed
    // -------------------------------------------------------------------------
    testWidgets(
        '55. Authorized navigation to /hobbies/clubs/:clubId without resolver renders unavailable pending state without mock exposure',
        (WidgetTester tester) async {
      final router = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.clubDetailsLocation('hobbies_club_01'),
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      expect(find.byType(HobbiesClubDetailsScreen), findsOneWidget);
      expect(
        find.byKey(const Key('hobbies_club_details_unavailable_state')),
        findsOneWidget,
      );
      expect(find.text('Colombo Analog Photographers'), findsNothing);
    });

    // -------------------------------------------------------------------------
    // 56. Arbitrary state.extra payload on /hobbies/clubs/:clubId is strictly ignored
    // -------------------------------------------------------------------------
    testWidgets(
        '56. Arbitrary state.extra passed to /hobbies/clubs/:clubId is ignored and cannot inject Club details',
        (WidgetTester tester) async {
      final router = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.clubs,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      router.go(
        HobbiesRoutes.clubDetailsLocation('hobbies_club_01'),
        extra: HobbiesClub.samplePreviewClubs.first,
      );
      await tester.pumpAndSettle();

      expect(find.byType(HobbiesClubDetailsScreen), findsOneWidget);
      expect(
        find.byKey(const Key('hobbies_club_details_unavailable_state')),
        findsOneWidget,
      );
      expect(find.text('Colombo Analog Photographers'), findsNothing);
    });

    // -------------------------------------------------------------------------
    // 57. Trusted clubDetailsResolver renders details, checks ID match, and returns safely
    // -------------------------------------------------------------------------
    testWidgets(
        '57. Trusted clubDetailsResolver renders details, rejects mismatched IDs, and returns to /hobbies/clubs',
        (WidgetTester tester) async {
      final router = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.clubDetailsLocation('hobbies_club_01'),
        clubDetailsResolver: (id) => HobbiesClub.samplePreviewClubs.first,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      expect(find.byType(HobbiesClubDetailsScreen), findsOneWidget);
      expect(find.text('Colombo Analog Photographers'), findsOneWidget);

      // Mismatched route ID fails closed to accessDenied
      router.go(HobbiesRoutes.clubDetailsLocation('spoofed_id'));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('hobbies_club_details_access_denied')),
        findsOneWidget,
      );
      expect(find.text('Colombo Analog Photographers'), findsNothing);

      // Back button returns safely to /hobbies/clubs
      await tester
          .tap(find.byKey(const Key('hobbies_club_details_back_button')));
      await tester.pumpAndSettle();

      expect(
        router.routeInformationProvider.value.uri.path,
        HobbiesRoutes.clubs,
      );
      expect(find.byType(HobbiesClubsDiscoveryScreen), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // 58. Reactive session revocation on /hobbies/clubs/:clubId redirects and purges
    // -------------------------------------------------------------------------
    testWidgets(
        '58. Reactive session revocation while on /hobbies/clubs/:clubId redirects to welcome',
        (WidgetTester tester) async {
      final policy = _MutableReactiveHobbiesAccessPolicy(
        isAuthenticated: true,
        isHobbiesActivated: true,
      );

      final router = createHobbiesRouter(
        accessPolicy: policy,
        initialLocation: HobbiesRoutes.clubDetailsLocation('hobbies_club_01'),
        clubDetailsResolver: (_) => HobbiesClub.samplePreviewClubs.first,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      expect(find.text('Colombo Analog Photographers'), findsOneWidget);

      policy.setAuthenticated(false);
      await tester.pumpAndSettle();

      expect(
        router.routeInformationProvider.value.uri.path,
        HobbiesRoutes.welcome,
      );
      expect(find.byType(HobbiesClubDetailsScreen), findsNothing);
      expect(find.text('Colombo Analog Photographers'), findsNothing);
    });

    // -------------------------------------------------------------------------
    // 59. /hobbies/clubs/create fails closed for unauthenticated and unactivated
    // -------------------------------------------------------------------------
    testWidgets(
        '59. Direct navigation to /hobbies/clubs/create fails closed when unauthenticated or unactivated',
        (WidgetTester tester) async {
      final unauthRouter = createHobbiesRouter(
        accessPolicy: const _TestHobbiesAccessPolicy(
          isAuthenticated: false,
          isHobbiesActivated: false,
        ),
        initialLocation: HobbiesRoutes.clubCreate,
        clubCreationQuotaResolver: () =>
            HobbiesClubCreationQuota.sampleAvailableFreeQuota,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(unauthRouter));
      await tester.pumpAndSettle();

      expect(
        unauthRouter.routeInformationProvider.value.uri.path,
        HobbiesRoutes.welcome,
      );
      expect(find.byType(HobbiesClubCreateScreen), findsNothing);

      final unactivatedRouter = createHobbiesRouter(
        accessPolicy: const _TestHobbiesAccessPolicy(
          isAuthenticated: true,
          isHobbiesActivated: false,
        ),
        initialLocation: HobbiesRoutes.clubCreate,
        clubCreationQuotaResolver: () =>
            HobbiesClubCreationQuota.sampleAvailableFreeQuota,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(unactivatedRouter));
      await tester.pumpAndSettle();

      expect(
        unactivatedRouter.routeInformationProvider.value.uri.path,
        HobbiesRoutes.accessDenied,
      );
      expect(find.byType(HobbiesClubCreateScreen), findsNothing);
    });

    // -------------------------------------------------------------------------
    // 60. /hobbies/clubs/create rejects missing quota & arbitrary state.extra
    // -------------------------------------------------------------------------
    testWidgets(
        '60. /hobbies/clubs/create fails closed without quota resolver and ignores state.extra',
        (WidgetTester tester) async {
      final router = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.clubs,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      // Discovery Create button is disabled when quota resolver is absent
      final createButton = tester.widget<ButtonStyleButton>(
        find.byKey(const Key('hobbies_clubs_create_button')),
      );
      expect(createButton.onPressed, isNull);

      // Direct navigation with arbitrary state.extra must still fail closed
      router.go(
        HobbiesRoutes.clubCreate,
        extra: HobbiesClubCreationQuota.sampleAvailableFreeQuota,
      );
      await tester.pumpAndSettle();

      expect(find.byType(HobbiesClubCreateScreen), findsOneWidget);
      expect(
        find.byKey(const Key('hobbies_club_create_unavailable_state')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('hobbies_club_create_name_input')),
        findsNothing,
      );
    });

    // -------------------------------------------------------------------------
    // 61. Guarded Discovery -> Create navigation and safe return
    // -------------------------------------------------------------------------
    testWidgets(
        '61. Authorized Create control navigates to /hobbies/clubs/create and returns safely',
        (WidgetTester tester) async {
      final router = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.clubs,
        clubCreationQuotaResolver: () =>
            HobbiesClubCreationQuota.sampleAvailableFreeQuota,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('hobbies_clubs_create_button')));
      await tester.pumpAndSettle();

      expect(find.byType(HobbiesClubCreateScreen), findsOneWidget);
      expect(
        GoRouterState.of(
          tester.element(find.byType(HobbiesClubCreateScreen)),
        ).uri.path,
        HobbiesRoutes.clubCreate,
      );
      expect(
        GoRouterState.of(
          tester.element(find.byType(HobbiesClubCreateScreen)),
        ).matchedLocation,
        HobbiesRoutes.clubCreate,
      );
      expect(router.canPop(), isTrue);
      expect(find.text('Free Plan: 2 of 5 Clubs Created'), findsOneWidget);

      await tester.tap(
        find.byKey(const Key('hobbies_club_create_back_button')),
      );
      await tester.pumpAndSettle();

      expect(router.canPop(), isFalse);
      expect(
        router.routerDelegate.currentConfiguration.uri.path,
        HobbiesRoutes.clubs,
      );
      expect(find.byType(HobbiesClubsDiscoveryScreen), findsOneWidget);
      expect(
        GoRouterState.of(
          tester.element(find.byType(HobbiesClubsDiscoveryScreen)),
        ).uri.path,
        HobbiesRoutes.clubs,
      );
    });

    // -------------------------------------------------------------------------
    // 62. /hobbies/clubs/create renders quotaReached when Free 5/5 reached
    // -------------------------------------------------------------------------
    testWidgets(
        '62. /hobbies/clubs/create displays Free limit reached state when 5 of 5 clubs exist',
        (WidgetTester tester) async {
      final router = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.clubCreate,
        clubCreationQuotaResolver: () =>
            HobbiesClubCreationQuota.sampleFreeLimitReachedQuota,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      expect(find.byType(HobbiesClubCreateScreen), findsOneWidget);
      expect(
        find.byKey(const Key('hobbies_club_create_quota_reached_state')),
        findsOneWidget,
      );
      expect(
        find.text('Creation Quota: 5 of 5 Clubs Active'),
        findsOneWidget,
      );
    });

    // -------------------------------------------------------------------------
    // 63. /hobbies/clubs/:clubId/manage fails closed for unauth & unactivated
    // -------------------------------------------------------------------------
    testWidgets(
        '63. Direct navigation to /hobbies/clubs/:clubId/manage fails closed when unauthenticated or unactivated',
        (WidgetTester tester) async {
      final ownerClub = HobbiesClub.samplePreviewMyClubs.first;

      final unauthRouter = createHobbiesRouter(
        accessPolicy: const _TestHobbiesAccessPolicy(
          isAuthenticated: false,
          isHobbiesActivated: false,
        ),
        initialLocation: HobbiesRoutes.clubManageLocation(ownerClub.id),
        clubDetailsResolver: (_) => ownerClub,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(unauthRouter));
      await tester.pumpAndSettle();

      expect(
        unauthRouter.routeInformationProvider.value.uri.path,
        HobbiesRoutes.welcome,
      );
      expect(find.byType(HobbiesClubManagementScreen), findsNothing);

      final unactivatedRouter = createHobbiesRouter(
        accessPolicy: const _TestHobbiesAccessPolicy(
          isAuthenticated: true,
          isHobbiesActivated: false,
        ),
        initialLocation: HobbiesRoutes.clubManageLocation(ownerClub.id),
        clubDetailsResolver: (_) => ownerClub,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(unactivatedRouter));
      await tester.pumpAndSettle();

      expect(
        unactivatedRouter.routeInformationProvider.value.uri.path,
        HobbiesRoutes.accessDenied,
      );
      expect(find.byType(HobbiesClubManagementScreen), findsNothing);
    });

    // -------------------------------------------------------------------------
    // 64. /hobbies/clubs/:clubId/manage ignores state.extra and rejects ID mismatch
    // -------------------------------------------------------------------------
    testWidgets(
        '64. /hobbies/clubs/:clubId/manage ignores arbitrary state.extra and rejects mismatched Club IDs',
        (WidgetTester tester) async {
      final ownerClub = HobbiesClub.samplePreviewMyClubs.first;

      final noResolverRouter = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.clubs,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(noResolverRouter));
      await tester.pumpAndSettle();

      noResolverRouter.go(
        HobbiesRoutes.clubManageLocation(ownerClub.id),
        extra: ownerClub,
      );
      await tester.pumpAndSettle();

      expect(find.byType(HobbiesClubManagementScreen), findsOneWidget);
      expect(
        find.byKey(const Key('hobbies_club_manage_unavailable_state')),
        findsOneWidget,
      );
      expect(find.text('Island Acoustic Guitar Circle'), findsNothing);

      final mismatchRouter = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.clubManageLocation('spoofed_club_id'),
        clubDetailsResolver: (_) => ownerClub,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(mismatchRouter));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('hobbies_club_manage_access_denied')),
        findsOneWidget,
      );
      expect(find.text('Island Acoustic Guitar Circle'), findsNothing);
    });

    // -------------------------------------------------------------------------
    // 65. Non-owner Club Details disables Manage Club and management route denies
    // -------------------------------------------------------------------------
    testWidgets(
        '65. Non-owner club keeps Manage Club disabled and /manage route denies access',
        (WidgetTester tester) async {
      final memberClub = HobbiesClub.samplePreviewMyClubs.last;

      final router = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.clubDetailsLocation(memberClub.id),
        clubDetailsResolver: (_) => memberClub,
        clubMembersResolver: (_) =>
            HobbiesClubMemberPreview.samplePreviewMembers,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('hobbies_club_details_manage_action')),
        findsNothing,
      );

      router.go(HobbiesRoutes.clubManageLocation(memberClub.id));
      await tester.pumpAndSettle();

      expect(find.byType(HobbiesClubManagementScreen), findsOneWidget);
      expect(
        find.byKey(const Key('hobbies_club_manage_access_denied')),
        findsOneWidget,
      );
      expect(find.text('Urban Gardening Collective'), findsNothing);
      expect(find.text('Arjun Perera'), findsNothing);
    });

    // -------------------------------------------------------------------------
    // 66. Authorized owner Club Details navigates to Management and returns safely
    // -------------------------------------------------------------------------
    testWidgets(
        '66. Authorized owner Club Details Manage Club navigates to /manage and returns safely',
        (WidgetTester tester) async {
      final ownerClub = HobbiesClub.samplePreviewMyClubs.first;

      final router = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.clubDetailsLocation(ownerClub.id),
        clubDetailsResolver: (_) => ownerClub,
        clubManagementAuthorityResolver: (id) => id == ownerClub.id,
        currentHobbiesUserIdResolver: () => 'hobbies_owner_01',
        clubMembersResolver: (_) =>
            HobbiesClubMemberPreview.sampleManageableMembers,
        clubJoinRequestsResolver: (_) =>
            HobbiesClubJoinRequestPreview.samplePreviewJoinRequests,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const Key('hobbies_club_details_manage_action')),
      );
      await tester.pumpAndSettle();

      expect(find.byType(HobbiesClubManagementScreen), findsOneWidget);
      expect(
        GoRouterState.of(
          tester.element(find.byType(HobbiesClubManagementScreen)),
        ).uri.path,
        HobbiesRoutes.clubManageLocation(ownerClub.id),
      );
      expect(router.canPop(), isTrue);
      expect(find.text('Island Acoustic Guitar Circle'), findsOneWidget);
      expect(find.text('Kavindu Perera'), findsOneWidget);

      await tester.tap(
        find.byKey(const Key('hobbies_club_manage_back_button')),
      );
      await tester.pumpAndSettle();

      expect(router.canPop(), isFalse);
      expect(
        router.routerDelegate.currentConfiguration.uri.path,
        HobbiesRoutes.clubDetailsLocation(ownerClub.id),
      );
      expect(find.byType(HobbiesClubDetailsScreen), findsOneWidget);
      expect(
        GoRouterState.of(
          tester.element(find.byType(HobbiesClubDetailsScreen)),
        ).uri.path,
        HobbiesRoutes.clubDetailsLocation(ownerClub.id),
      );
    });

    // -------------------------------------------------------------------------
    // 67. Reactive session revocation purges Create and Management screens
    // -------------------------------------------------------------------------
    testWidgets(
        '67. Reactive session revocation while on Create or Manage redirects to welcome and purges content',
        (WidgetTester tester) async {
      final policy = _MutableReactiveHobbiesAccessPolicy(
        isAuthenticated: true,
        isHobbiesActivated: true,
      );
      final ownerClub = HobbiesClub.samplePreviewMyClubs.first;

      final manageRouter = createHobbiesRouter(
        accessPolicy: policy,
        initialLocation: HobbiesRoutes.clubManageLocation(ownerClub.id),
        clubDetailsResolver: (_) => ownerClub,
        clubManagementAuthorityResolver: (id) => id == ownerClub.id,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(manageRouter));
      await tester.pumpAndSettle();

      expect(find.byType(HobbiesClubManagementScreen), findsOneWidget);
      expect(find.text('Island Acoustic Guitar Circle'), findsOneWidget);

      policy.setAuthenticated(false);
      await tester.pumpAndSettle();

      expect(
        manageRouter.routeInformationProvider.value.uri.path,
        HobbiesRoutes.welcome,
      );
      expect(find.byType(HobbiesClubManagementScreen), findsNothing);
      expect(find.text('Island Acoustic Guitar Circle'), findsNothing);

      final createPolicy = _MutableReactiveHobbiesAccessPolicy(
        isAuthenticated: true,
        isHobbiesActivated: true,
      );
      final createRouter = createHobbiesRouter(
        accessPolicy: createPolicy,
        initialLocation: HobbiesRoutes.clubCreate,
        clubCreationQuotaResolver: () =>
            HobbiesClubCreationQuota.sampleAvailableFreeQuota,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(createRouter));
      await tester.pumpAndSettle();
      expect(find.byType(HobbiesClubCreateScreen), findsOneWidget);

      createPolicy.setAuthenticated(false);
      await tester.pumpAndSettle();

      expect(
        createRouter.routeInformationProvider.value.uri.path,
        HobbiesRoutes.welcome,
      );
      expect(find.byType(HobbiesClubCreateScreen), findsNothing);
    });

    // -------------------------------------------------------------------------
    // 68. D11: Null, false, non-owner, and unknown closure fail closed
    // -------------------------------------------------------------------------
    testWidgets(
        '68. Management entry and route fail closed on null, false, unknown closure, and non-owner authority (D11)',
        (WidgetTester tester) async {
      final ownerClub = HobbiesClub.samplePreviewMyClubs.first;

      // Null authority resolver -> Manage button disabled & /manage denied
      final nullAuthorityRouter = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.clubDetailsLocation(ownerClub.id),
        clubDetailsResolver: (_) => ownerClub,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(nullAuthorityRouter));
      await tester.pumpAndSettle();

      final manageBtnNull = tester.widget<ButtonStyleButton>(
        find.byKey(const Key('hobbies_club_details_manage_action')),
      );
      expect(manageBtnNull.onPressed, isNull);

      nullAuthorityRouter.go(HobbiesRoutes.clubManageLocation(ownerClub.id));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('hobbies_club_manage_access_denied')),
        findsOneWidget,
      );
      expect(find.text('Island Acoustic Guitar Circle'), findsNothing);

      // Explicit false authority -> denied even for owner
      final falseAuthorityRouter = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.clubManageLocation(ownerClub.id),
        clubDetailsResolver: (_) => ownerClub,
        clubManagementAuthorityResolver: (_) => false,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(falseAuthorityRouter));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('hobbies_club_manage_access_denied')),
        findsOneWidget,
      );
      expect(find.text('Island Acoustic Guitar Circle'), findsNothing);

      // Unknown closure status (isClosed == null) -> denied even with true authority
      final unknownClosureClub = ownerClub.copyWith(isClosed: null);
      final unknownClosureRouter = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation:
            HobbiesRoutes.clubManageLocation(unknownClosureClub.id),
        clubDetailsResolver: (_) => unknownClosureClub,
        clubManagementAuthorityResolver: (_) => true,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(unknownClosureRouter));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('hobbies_club_manage_access_denied')),
        findsOneWidget,
      );

      // Non-owner member -> denied even with true authority
      final memberClub = HobbiesClub.samplePreviewMyClubs.last;
      final memberWithTrueAuthRouter = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.clubManageLocation(memberClub.id),
        clubDetailsResolver: (_) => memberClub,
        clubManagementAuthorityResolver: (_) => true,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(memberWithTrueAuthRouter));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('hobbies_club_manage_access_denied')),
        findsOneWidget,
      );
    });

    // -------------------------------------------------------------------------
    // 69. D11: Reactive withdrawal of management authority revokes /manage view
    // -------------------------------------------------------------------------
    testWidgets(
        '69. Reactive management authority withdrawal immediately revokes /manage route access (D11)',
        (WidgetTester tester) async {
      final ownerClub = HobbiesClub.samplePreviewMyClubs.first;
      final authRefresh = ValueNotifier<bool>(true);
      addTearDown(authRefresh.dispose);

      final router = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.clubManageLocation(ownerClub.id),
        clubDetailsResolver: (_) => ownerClub,
        clubManagementAuthorityResolver: (_) => authRefresh.value,
        refreshListenable: authRefresh,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      expect(find.text('Island Acoustic Guitar Circle'), findsOneWidget);

      authRefresh.value = false;
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('hobbies_club_manage_access_denied')),
        findsOneWidget,
      );
      expect(find.text('Island Acoustic Guitar Circle'), findsNothing);
    });

    // -------------------------------------------------------------------------
    // 70. D11: Reactive authority withdrawal revokes pushed /manage route
    // -------------------------------------------------------------------------
    testWidgets(
        '70. Reactive management authority withdrawal revokes pushed /manage route and disables Manage CTA on return (D11)',
        (WidgetTester tester) async {
      final ownerClub = HobbiesClub.samplePreviewMyClubs.first;
      final authRefresh = ValueNotifier<bool>(true);
      addTearDown(authRefresh.dispose);

      final router = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.clubDetailsLocation(ownerClub.id),
        clubDetailsResolver: (_) => ownerClub,
        clubManagementAuthorityResolver: (_) => authRefresh.value,
        currentHobbiesUserIdResolver: () => 'hobbies_owner_01',
        clubMembersResolver: (_) =>
            HobbiesClubMemberPreview.sampleManageableMembers,
        clubJoinRequestsResolver: (_) =>
            HobbiesClubJoinRequestPreview.samplePreviewJoinRequests,
        refreshListenable: authRefresh,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const Key('hobbies_club_details_manage_action')),
      );
      await tester.pumpAndSettle();

      expect(find.byType(HobbiesClubManagementScreen), findsOneWidget);
      expect(find.text('Island Acoustic Guitar Circle'), findsOneWidget);
      expect(find.text('Kavindu Perera'), findsOneWidget);
      expect(router.canPop(), isTrue);

      authRefresh.value = false;
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('hobbies_club_manage_access_denied')),
        findsOneWidget,
      );
      expect(find.text('Island Acoustic Guitar Circle'), findsNothing);
      expect(find.text('Kavindu Perera'), findsNothing);

      await tester.tap(
        find.byKey(const Key('hobbies_club_manage_back_button')),
      );
      await tester.pumpAndSettle();

      expect(find.byType(HobbiesClubDetailsScreen), findsOneWidget);
      final manageBtn = tester.widget<ButtonStyleButton>(
        find.byKey(const Key('hobbies_club_details_manage_action')),
      );
      expect(manageBtn.onPressed, isNull);
    });

    // -------------------------------------------------------------------------
    // 71. M3-CP-03E-09: /hobbies/profile fails closed when unauthenticated or inactive
    // -------------------------------------------------------------------------
    testWidgets(
        '71. Direct navigation to /hobbies/profile fails closed with zero resolver calls for unauthenticated and inactive users',
        (WidgetTester tester) async {
      int profileCalls = 0;
      int galleryCalls = 0;

      final unauthRouter = createHobbiesRouter(
        accessPolicy: const _TestHobbiesAccessPolicy(
          isAuthenticated: false,
          isHobbiesActivated: false,
        ),
        initialLocation: HobbiesRoutes.profile,
        currentHobbiesUserIdResolver: () => 'hobbies_owner_01',
        hobbiesProfileResolver: () {
          profileCalls++;
          return HobbiesProfile.samplePreviewProfile(
            hobbiesUserId: 'hobbies_owner_01',
          );
        },
        profileGalleryPreviewResolver: () {
          galleryCalls++;
          return HobbiesProfileGalleryPreviewResult(
            hobbiesUserId: 'hobbies_owner_01',
            isAuthorizedByBoundary: true,
            items: <HobbiesMedia>[testItem1],
          );
        },
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(unauthRouter));
      await tester.pumpAndSettle();
      expect(unauthRouter.routeInformationProvider.value.uri.path,
          HobbiesRoutes.welcome);
      expect(find.byType(HobbiesProfileScreen), findsNothing);
      expect(profileCalls, 0);
      expect(galleryCalls, 0);

      final inactiveRouter = createHobbiesRouter(
        accessPolicy: const _TestHobbiesAccessPolicy(
          isAuthenticated: true,
          isHobbiesActivated: false,
        ),
        initialLocation: HobbiesRoutes.profile,
        currentHobbiesUserIdResolver: () => 'hobbies_owner_01',
        hobbiesProfileResolver: () {
          profileCalls++;
          return HobbiesProfile.samplePreviewProfile(
            hobbiesUserId: 'hobbies_owner_01',
          );
        },
        profileGalleryPreviewResolver: () {
          galleryCalls++;
          return HobbiesProfileGalleryPreviewResult(
            hobbiesUserId: 'hobbies_owner_01',
            isAuthorizedByBoundary: true,
            items: <HobbiesMedia>[testItem1],
          );
        },
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(inactiveRouter));
      await tester.pumpAndSettle();
      expect(inactiveRouter.routeInformationProvider.value.uri.path,
          HobbiesRoutes.accessDenied);
      expect(find.byType(HobbiesProfileScreen), findsNothing);
      expect(profileCalls, 0);
      expect(galleryCalls, 0);
    });

    // -------------------------------------------------------------------------
    // 72. M3-CP-03E-09: Profile Bottom Nav transitions and safe return
    // -------------------------------------------------------------------------
    testWidgets(
        '72. Bottom Navigation Profile tab navigates from Home, Explore, and Clubs to /hobbies/profile',
        (WidgetTester tester) async {
      final profile = HobbiesProfile.samplePreviewProfile(
        hobbiesUserId: 'hobbies_owner_01',
      );
      final router = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.home,
        currentHobbiesUserIdResolver: () => 'hobbies_owner_01',
        hobbiesProfileResolver: () => profile,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(HobbiesNavTab.profile.key));
      await tester.pumpAndSettle();

      expect(router.routeInformationProvider.value.uri.path,
          HobbiesRoutes.profile);
      expect(find.byType(HobbiesProfileScreen), findsOneWidget);
      expect(find.text('Nethmi Perera'), findsOneWidget);

      final Semantics profileTab =
          tester.widget<Semantics>(find.byKey(HobbiesNavTab.profile.key));
      expect(profileTab.properties.selected, isTrue);

      // Navigate back to Home cleanly
      await tester.tap(find.byKey(const Key('hobbies_profile_back_button')));
      await tester.pumpAndSettle();

      expect(
          router.routeInformationProvider.value.uri.path, HobbiesRoutes.home);
      expect(find.byType(HobbiesHomeScreen), findsOneWidget);

      // Explore -> Profile
      await tester.tap(find.byKey(HobbiesNavTab.explore.key));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(HobbiesNavTab.profile.key));
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path,
          HobbiesRoutes.profile);

      // Profile -> Clubs -> Profile
      await tester.tap(find.byKey(HobbiesNavTab.clubs.key));
      await tester.pumpAndSettle();
      expect(
          router.routeInformationProvider.value.uri.path, HobbiesRoutes.clubs);
      await tester.tap(find.byKey(HobbiesNavTab.profile.key));
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path,
          HobbiesRoutes.profile);
    });

    // -------------------------------------------------------------------------
    // 73. P01-T07 & P01-T13: Missing identity denies without resolver calls;
    //     valid identity with omitted profile resolver ignores state.extra
    // -------------------------------------------------------------------------
    testWidgets(
        '73. Missing identity resolver denies /hobbies/profile with zero resolver calls and state.extra is ignored (P01-T07, P01-T13)',
        (WidgetTester tester) async {
      int profileCalls = 0;
      int galleryCalls = 0;

      // P01-T07 & P01-T13: Supplied profile/gallery data without trusted identity denies exposure.
      final missingIdentityRouter = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.profile,
        hobbiesProfileResolver: () {
          profileCalls++;
          return HobbiesProfile.samplePreviewProfile(
            hobbiesUserId: 'hobbies_owner_01',
          );
        },
        profileGalleryPreviewResolver: () {
          galleryCalls++;
          return HobbiesProfileGalleryPreviewResult(
            hobbiesUserId: 'hobbies_owner_01',
            isAuthorizedByBoundary: true,
            items: <HobbiesMedia>[testItem1],
          );
        },
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(missingIdentityRouter));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('hobbies_profile_access_denied')),
        findsOneWidget,
      );
      expect(find.text('Nethmi Perera'), findsNothing);
      expect(find.text('Ceramic Glazing Workshop'), findsNothing);
      expect(profileCalls, 0);
      expect(galleryCalls, 0);

      // Valid identity + omitted profile resolver stays unavailable and ignores state.extra.
      final unintegratedRouter = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.home,
        currentHobbiesUserIdResolver: () => 'hobbies_owner_01',
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(unintegratedRouter));
      await tester.pumpAndSettle();

      unintegratedRouter.go(
        HobbiesRoutes.profile,
        extra: <String, Object?>{
          'hobbiesUserId': 'forged_user',
          'displayName': 'Spoofed Name',
          'moduleId': 'social',
        },
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('hobbies_profile_unavailable')),
        findsOneWidget,
      );
      expect(find.text('Spoofed Name'), findsNothing);
    });

    // -------------------------------------------------------------------------
    // 74. M3-CP-03E-09: Cross-user or inactive profile fails closed
    // -------------------------------------------------------------------------
    testWidgets(
        '74. Mismatched identity or inactive HobbiesProfile fails closed on /hobbies/profile with zero gallery resolver calls',
        (WidgetTester tester) async {
      int galleryCalls = 0;
      final mismatchedProfile = HobbiesProfile.samplePreviewProfile(
        hobbiesUserId: 'different_user_02',
      );
      final router = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.profile,
        currentHobbiesUserIdResolver: () => 'hobbies_owner_01',
        hobbiesProfileResolver: () => mismatchedProfile,
        profileGalleryPreviewResolver: () {
          galleryCalls++;
          return HobbiesProfileGalleryPreviewResult(
            hobbiesUserId: 'hobbies_owner_01',
            isAuthorizedByBoundary: true,
            items: <HobbiesMedia>[testItem1],
          );
        },
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('hobbies_profile_access_denied')),
        findsOneWidget,
      );
      expect(find.text('Nethmi Perera'), findsNothing);
      expect(find.byType(HobbiesBottomNavBar), findsNothing);
      expect(galleryCalls, 0);
    });

    // -------------------------------------------------------------------------
    // 75. M3-CP-03E-09: Reactive session & identity withdrawal purges /hobbies/profile
    // -------------------------------------------------------------------------
    testWidgets(
        '75. Reactive session revocation and refreshListenable withdrawal purge /hobbies/profile',
        (WidgetTester tester) async {
      final policy = _MutableReactiveHobbiesAccessPolicy(
        isAuthenticated: true,
        isHobbiesActivated: true,
      );
      final profile = HobbiesProfile.samplePreviewProfile(
        hobbiesUserId: 'hobbies_owner_01',
      );

      final sessionRouter = createHobbiesRouter(
        accessPolicy: policy,
        initialLocation: HobbiesRoutes.profile,
        currentHobbiesUserIdResolver: () => 'hobbies_owner_01',
        hobbiesProfileResolver: () => profile,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(sessionRouter));
      await tester.pumpAndSettle();
      expect(find.text('Nethmi Perera'), findsOneWidget);

      policy.setHobbiesActivated(false);
      await tester.pumpAndSettle();

      expect(sessionRouter.routeInformationProvider.value.uri.path,
          HobbiesRoutes.accessDenied);
      expect(find.byType(HobbiesProfileScreen), findsNothing);
      expect(find.text('Nethmi Perera'), findsNothing);

      final identityRefresh = ValueNotifier<String?>('hobbies_owner_01');
      addTearDown(identityRefresh.dispose);

      final identityRouter = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.profile,
        currentHobbiesUserIdResolver: () => identityRefresh.value,
        hobbiesProfileResolver: () => profile,
        refreshListenable: identityRefresh,
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(identityRouter));
      await tester.pumpAndSettle();
      expect(find.text('Nethmi Perera'), findsOneWidget);

      identityRefresh.value = 'other_user_99';
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('hobbies_profile_access_denied')),
        findsOneWidget,
      );
      expect(find.text('Nethmi Perera'), findsNothing);
    });

    // -------------------------------------------------------------------------
    // 76. M3-CP-03E-09: Profile Gallery CTA pushes /hobbies/gallery and returns safely
    // -------------------------------------------------------------------------
    testWidgets(
        '76. Opening Gallery from /hobbies/profile uses imperative push semantics and returns safely',
        (WidgetTester tester) async {
      final profile = HobbiesProfile.samplePreviewProfile(
        hobbiesUserId: 'hobbies_owner_01',
      );
      final fakeRepo =
          _FakeHobbiesGalleryRepository(media: <HobbiesMedia>[testItem1]);
      final useCase = GetHobbiesGalleryMediaUseCase(fakeRepo);

      final router = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.profile,
        currentHobbiesUserIdResolver: () => 'hobbies_owner_01',
        hobbiesProfileResolver: () => profile,
        profileGalleryPreviewResolver: () => HobbiesProfileGalleryPreviewResult(
          hobbiesUserId: 'hobbies_owner_01',
          isAuthorizedByBoundary: true,
          items: <HobbiesMedia>[testItem1],
        ),
        galleryViewModelBuilder: () => HobbiesGalleryViewModel(useCase),
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(router));
      await tester.pumpAndSettle();

      final galleryBtn =
          find.byKey(const Key('hobbies_profile_gallery_button'));
      await tester.ensureVisible(galleryBtn);
      await tester.pumpAndSettle();
      await tester.tap(galleryBtn);
      await tester.pumpAndSettle();

      expect(find.byType(HobbiesGalleryBinding), findsOneWidget);
      expect(
        GoRouterState.of(
          tester.element(find.byType(HobbiesGalleryBinding)),
        ).uri.path,
        HobbiesRoutes.gallery,
      );
      expect(router.canPop(), isTrue);

      router.pop();
      await tester.pumpAndSettle();

      expect(router.canPop(), isFalse);
      expect(find.byType(HobbiesProfileScreen), findsOneWidget);
      expect(
        router.routerDelegate.currentConfiguration.uri.path,
        HobbiesRoutes.profile,
      );
    });

    // -------------------------------------------------------------------------
    // 77. P07: /hobbies/profile withholds untrusted/mismatched/stale gallery responses
    //     while allowing trusted profile content and unrestricted full Gallery
    // -------------------------------------------------------------------------
    testWidgets(
        '77. /hobbies/profile enforces gallery identity binding, unavailable fallback, stale reactive purge, and 3-item preview without capping /hobbies/gallery (P07)',
        (WidgetTester tester) async {
      final profileA = HobbiesProfile.samplePreviewProfile(
        hobbiesUserId: 'hobbies_owner_A',
        displayName: 'Owner A',
      );
      final HobbiesMedia rogueMedia = const HobbiesMedia(
        id: 'rogue_media_1',
        title: 'Unauthorized Gallery Leak',
        hobbyTag: 'Painting',
      );

      // Mismatched gallery identity while profile identity matches -> profile remains, gallery withheld
      final mismatchGalleryRouter = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.profile,
        currentHobbiesUserIdResolver: () => 'hobbies_owner_A',
        hobbiesProfileResolver: () => profileA,
        profileGalleryPreviewResolver: () => HobbiesProfileGalleryPreviewResult(
          hobbiesUserId: 'hobbies_owner_B',
          isAuthorizedByBoundary: true,
          items: <HobbiesMedia>[rogueMedia],
        ),
      );
      await tester.pumpWidget(_buildHobbiesRouterApp(mismatchGalleryRouter));
      await tester.pumpAndSettle();

      expect(find.text('Owner A'), findsOneWidget);
      expect(find.text('Unauthorized Gallery Leak'), findsNothing);
      expect(
        find.byKey(const Key('hobbies_profile_gallery_access_denied')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('hobbies_profile_gallery_button')),
        findsNothing,
      );

      // Cross-module gallery scope and missing boundary proof also withheld
      final crossModuleRouter = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.profile,
        currentHobbiesUserIdResolver: () => 'hobbies_owner_A',
        hobbiesProfileResolver: () => profileA,
        profileGalleryPreviewResolver: () => HobbiesProfileGalleryPreviewResult(
          hobbiesUserId: 'hobbies_owner_A',
          moduleId: 'learning',
          isAuthorizedByBoundary: true,
          items: <HobbiesMedia>[rogueMedia],
        ),
      );
      await tester.pumpWidget(_buildHobbiesRouterApp(crossModuleRouter));
      await tester.pumpAndSettle();
      expect(find.text('Unauthorized Gallery Leak'), findsNothing);
      expect(
        find.byKey(const Key('hobbies_profile_gallery_access_denied')),
        findsOneWidget,
      );

      // Stale gallery response after reactive identity replacement A -> B
      final identityNotifier = ValueNotifier<String>('hobbies_owner_A');
      addTearDown(identityNotifier.dispose);
      final profileB = HobbiesProfile.samplePreviewProfile(
        hobbiesUserId: 'hobbies_owner_B',
        displayName: 'Owner B',
      );
      final reactiveStaleGalleryRouter = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.profile,
        currentHobbiesUserIdResolver: () => identityNotifier.value,
        hobbiesProfileResolver: () =>
            identityNotifier.value == 'hobbies_owner_A' ? profileA : profileB,
        // Simulates a stale gallery resolver still returning Owner A's payload after switch to B
        profileGalleryPreviewResolver: () => HobbiesProfileGalleryPreviewResult(
          hobbiesUserId: 'hobbies_owner_A',
          isAuthorizedByBoundary: true,
          items: <HobbiesMedia>[rogueMedia],
        ),
        refreshListenable: identityNotifier,
      );
      await tester
          .pumpWidget(_buildHobbiesRouterApp(reactiveStaleGalleryRouter));
      await tester.pumpAndSettle();
      expect(find.text('Unauthorized Gallery Leak'), findsOneWidget);

      identityNotifier.value = 'hobbies_owner_B';
      await tester.pumpAndSettle();
      expect(find.text('Owner B'), findsOneWidget);
      expect(find.text('Unauthorized Gallery Leak'), findsNothing);
      expect(
        find.byKey(const Key('hobbies_profile_gallery_access_denied')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('hobbies_profile_gallery_button')),
        findsNothing,
      );

      // Unavailable gallery contract renders unavailable without exposing items
      final unavailableGalleryRouter = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.profile,
        currentHobbiesUserIdResolver: () => 'hobbies_owner_A',
        hobbiesProfileResolver: () => profileA,
        profileGalleryPreviewResolver: () =>
            HobbiesProfileGalleryPreviewResult.unavailable(),
      );
      await tester.pumpWidget(_buildHobbiesRouterApp(unavailableGalleryRouter));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('hobbies_profile_gallery_unavailable')),
        findsOneWidget,
      );

      // Three-item inline preview on /hobbies/profile without restricting 5 items on /hobbies/gallery
      final List<HobbiesMedia> fullFiveItems = List<HobbiesMedia>.generate(
        5,
        (int i) => HobbiesMedia(
          id: 'full_gallery_$i',
          title: 'Gallery Canvas $i',
          hobbyTag: 'Painting',
        ),
      );
      final fakeRepo = _FakeHobbiesGalleryRepository(media: fullFiveItems);
      final useCase = GetHobbiesGalleryMediaUseCase(fakeRepo);

      final fullVsPreviewRouter = createHobbiesRouter(
        accessPolicy: authorizedPolicy,
        initialLocation: HobbiesRoutes.profile,
        currentHobbiesUserIdResolver: () => 'hobbies_owner_A',
        hobbiesProfileResolver: () => profileA,
        profileGalleryPreviewResolver: () => HobbiesProfileGalleryPreviewResult(
          hobbiesUserId: 'hobbies_owner_A',
          isAuthorizedByBoundary: true,
          items: fullFiveItems,
        ),
        galleryViewModelBuilder: () => HobbiesGalleryViewModel(useCase),
      );

      await tester.pumpWidget(_buildHobbiesRouterApp(fullVsPreviewRouter));
      await tester.pumpAndSettle();

      expect(find.text('Gallery Canvas 0'), findsOneWidget);
      expect(find.text('Gallery Canvas 1'), findsOneWidget);
      expect(find.text('Gallery Canvas 2'), findsOneWidget);
      expect(find.text('Gallery Canvas 3'), findsNothing);
      expect(find.text('Gallery Canvas 4'), findsNothing);

      final galleryBtn =
          find.byKey(const Key('hobbies_profile_gallery_button'));
      await tester.ensureVisible(galleryBtn);
      await tester.pumpAndSettle();
      await tester.tap(galleryBtn);
      await tester.pumpAndSettle();

      expect(find.byType(HobbiesGalleryScreen), findsOneWidget);
      final HobbiesGalleryScreen fullGalleryScreen =
          tester.widget<HobbiesGalleryScreen>(
        find.byType(HobbiesGalleryScreen),
      );
      expect(fullGalleryScreen.items, hasLength(5));

      final Finder galleryScrollable = find.descendant(
        of: find.byKey(const Key('hobbies_gallery_scroll_view')),
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        find.text('Gallery Canvas 3'),
        200.0,
        scrollable: galleryScrollable,
      );
      expect(find.text('Gallery Canvas 3'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Gallery Canvas 4'),
        200.0,
        scrollable: galleryScrollable,
      );
      expect(find.text('Gallery Canvas 4'), findsOneWidget);
    });
  });
}
