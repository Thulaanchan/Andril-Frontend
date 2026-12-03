import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:andril_mobile/app/router/hobbies_router.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/features/common/chat/domain/module_config.dart';
import 'package:andril_mobile/features/common/chat/presentation/lifecycle/module_chat_lifecycle.dart';
import 'package:andril_mobile/features/hobbies/andril_map/presentation/screens/hobbies_map_browse_screen.dart';
import 'package:andril_mobile/features/hobbies/andril_map/domain/entities/hobbies_map_attraction.dart';
import 'package:andril_mobile/features/hobbies/andril_map/presentation/screens/hobbies_map_camera_capture_screen.dart';
import 'package:andril_mobile/features/hobbies/andril_map/presentation/screens/hobbies_map_contribution_form_screen.dart';
import 'package:andril_mobile/features/hobbies/diary/presentation/screens/hobbies_diary_screen.dart';
import 'package:andril_mobile/features/hobbies/flight_points/presentation/screens/hobbies_flight_points_overview_screen.dart';
import 'package:andril_mobile/features/hobbies/interests_goals/presentation/screens/hobbies_preferences_screen.dart';
import 'package:andril_mobile/features/hobbies/notifications/presentation/screens/hobbies_notifications_screen.dart';
import 'package:andril_mobile/features/hobbies/presentation/widgets/hobbies_bottom_nav_bar.dart';
import 'package:andril_mobile/features/hobbies/safety/presentation/screens/hobbies_safety_screen.dart';
import 'package:andril_mobile/features/hobbies/xp/presentation/screens/hobbies_xp_overview_screen.dart';

class _TestHobbiesAccessPolicy implements HobbiesAccessPolicy {
  _TestHobbiesAccessPolicy({
    required this.isAuthenticated,
    required this.isHobbiesActivated,
  });

  @override
  final bool isAuthenticated;

  @override
  final bool isHobbiesActivated;
}

class _TestSessionSource implements SessionSource {
  final StreamController<SessionEvent> _controller =
      StreamController<SessionEvent>.broadcast();

  @override
  Stream<SessionEvent> get events => _controller.stream;

  @override
  Future<SessionEvent> restore() async =>
      const SessionEvent(SessionEventKind.signedIn, subject: 'm3_user_1');

  @override
  Future<SessionResolution> resolve(
    SessionEvent event, {
    bool? recovery,
  }) async =>
      const SessionResolution('m3_user_1', recovery: false);

  void dispose() => _controller.close();
}

class _MutableHobbiesAccessPolicy extends ChangeNotifier
    implements HobbiesAccessPolicy {
  bool _isAuthenticated = true;
  bool _isHobbiesActivated = true;

  @override
  bool get isAuthenticated => _isAuthenticated;

  @override
  bool get isHobbiesActivated => _isHobbiesActivated;

  void revokeSession() {
    _isAuthenticated = false;
    _isHobbiesActivated = false;
    notifyListeners();
  }
}

void main() {
  group('HobbiesRouter M3 routes & Chat tab consistency', () {
    testWidgets(
      'Chat bottom-nav tab is consistently exposed across Explore, Connections, and Clubs when active',
      (tester) async {
        final sessionSource = _TestSessionSource();
        final session = SessionController(sessionSource);
        addTearDown(() {
          session.dispose();
          sessionSource.dispose();
        });
        await session.start();

        final policy = _TestHobbiesAccessPolicy(
          isAuthenticated: true,
          isHobbiesActivated: true,
        );
        final chatLifecycle = ModuleChatLifecycle.preview(
          session: session,
          moduleType: AndrilModuleType.hobbies,
          moduleProfileId: 'hob_profile_1',
          isModuleActive: () => true,
        );
        addTearDown(chatLifecycle.dispose);

        for (final route in <String>[
          HobbiesRoutes.peopleDiscovery,
          HobbiesRoutes.connections,
          HobbiesRoutes.clubs,
        ]) {
          final router = createHobbiesRouter(
            accessPolicy: policy,
            initialLocation: route,
            chatPreview: chatLifecycle,
          );
          await tester.pumpWidget(MaterialApp.router(routerConfig: router));
          await tester.pumpAndSettle();

          final navBar = tester.widget<HobbiesBottomNavBar>(
            find.byType(HobbiesBottomNavBar),
          );
          expect(
            navBar.availableTabs,
            contains(HobbiesNavTab.chat),
            reason: 'Expected Chat tab on $route',
          );
        }
      },
    );

    testWidgets(
      'Newly wired M3 secondary routes fail closed when disconnected',
      (tester) async {
        final policy = _TestHobbiesAccessPolicy(
          isAuthenticated: true,
          isHobbiesActivated: true,
        );

        Future<void> pumpRoute(String location, Type expectedScreen) async {
          final router = createHobbiesRouter(
            accessPolicy: policy,
            initialLocation: location,
          );
          await tester.pumpWidget(MaterialApp.router(routerConfig: router));
          await tester.pumpAndSettle();
          expect(find.byType(expectedScreen), findsOneWidget);
        }

        await pumpRoute(HobbiesRoutes.map, HobbiesMapBrowseScreen);
        await pumpRoute(
          HobbiesRoutes.flightPoints,
          HobbiesFlightPointsOverviewScreen,
        );
        await pumpRoute(HobbiesRoutes.xp, HobbiesXpOverviewScreen);
        await pumpRoute(HobbiesRoutes.diary, HobbiesDiaryScreen);
        await pumpRoute(
          HobbiesRoutes.notifications,
          HobbiesNotificationsScreen,
        );
        await pumpRoute(HobbiesRoutes.safety, HobbiesSafetyScreen);
        await pumpRoute(HobbiesRoutes.preferences, HobbiesPreferencesScreen);
      },
    );

    testWidgets('Unauthenticated deep link to Map redirects to welcome', (
      tester,
    ) async {
      final policy = _TestHobbiesAccessPolicy(
        isAuthenticated: false,
        isHobbiesActivated: false,
      );
      final GoRouter router = createHobbiesRouter(
        accessPolicy: policy,
        initialLocation: HobbiesRoutes.map,
      );
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();
      expect(find.byType(HobbiesMapBrowseScreen), findsNothing);
      expect(find.textContaining('Welcome to Hobbies'), findsOneWidget);
    });

    testWidgets('Live camera deep link requires Hobbies authorization',
        (tester) async {
      final router = createHobbiesRouter(
        accessPolicy: _TestHobbiesAccessPolicy(
          isAuthenticated: false,
          isHobbiesActivated: false,
        ),
        initialLocation: HobbiesRoutes.mapCameraLocation('place-1'),
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();
      expect(find.textContaining('Welcome to Hobbies'), findsOneWidget);
    });

    testWidgets('Place details opens the live camera route', (tester) async {
      const place = HobbiesMapAttraction(
        id: 'place-1',
        name: 'Test Place',
        category: 'Nature',
        description: 'A mapped attraction.',
        latitude: 6.9,
        longitude: 79.8,
      );
      final router = createHobbiesRouter(
        accessPolicy: _TestHobbiesAccessPolicy(
          isAuthenticated: true,
          isHobbiesActivated: true,
        ),
        mapAttractionByIdResolver: (id) => id == place.id ? place : null,
        mapContributionSubmit: (_) async => false,
        initialLocation: HobbiesRoutes.mapPlaceDetailsLocation(place.id),
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('hobbies_map_contribute_btn')));
      await tester.pumpAndSettle();
      expect(find.byType(HobbiesMapCameraCaptureScreen), findsOneWidget);
    });

    testWidgets('Contribution deep link without a live capture fails closed',
        (tester) async {
      final router = createHobbiesRouter(
        accessPolicy: _TestHobbiesAccessPolicy(
          isAuthenticated: true,
          isHobbiesActivated: true,
        ),
        initialLocation: HobbiesRoutes.mapContributionLocation('place-1'),
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();
      expect(find.textContaining('Capture unavailable'), findsOneWidget);
    });

    testWidgets('Contribution route rejects a forged capture draft',
        (tester) async {
      const place = HobbiesMapAttraction(
        id: 'place-1',
        name: 'Test Place',
        category: 'Nature',
        description: 'A mapped attraction.',
        latitude: 6.9,
        longitude: 79.8,
      );
      final router = createHobbiesRouter(
        accessPolicy: _TestHobbiesAccessPolicy(
          isAuthenticated: true,
          isHobbiesActivated: true,
        ),
        mapAttractionByIdResolver: (id) => id == place.id ? place : null,
        mapContributionSubmit: (_) async => true,
        initialLocation: HobbiesRoutes.mapPlaceDetailsLocation(place.id),
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();
      router.go(
        HobbiesRoutes.mapContributionLocation(place.id),
        extra: const HobbiesMapContributionDraft(
          attractionId: 'place-1',
          photoRef: '/tmp/forged.jpg',
          caption: '',
          elapsedSeconds: 1,
          distanceMeters: 1,
          gpsAccuracyMeters: 1,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(HobbiesMapContributionFormScreen), findsNothing);
      expect(find.textContaining('Capture unavailable'), findsOneWidget);
    });

    testWidgets('Camera stays unavailable without an authorized submitter',
        (tester) async {
      const place = HobbiesMapAttraction(
        id: 'place-1',
        name: 'Test Place',
        category: 'Nature',
        description: 'A mapped attraction.',
        latitude: 6.9,
        longitude: 79.8,
      );
      final router = createHobbiesRouter(
        accessPolicy: _TestHobbiesAccessPolicy(
          isAuthenticated: true,
          isHobbiesActivated: true,
        ),
        mapAttractionByIdResolver: (id) => id == place.id ? place : null,
        initialLocation: HobbiesRoutes.mapCameraLocation(place.id),
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();
      expect(find.text('Map contribution is unavailable.'), findsOneWidget);
      expect(find.byType(HobbiesMapCameraCaptureScreen), findsNothing);
    });

    testWidgets(
      'Reactive revocation immediately purges pushed M3 route (/hobbies/map)',
      (tester) async {
        final policy = _MutableHobbiesAccessPolicy();
        addTearDown(policy.dispose);

        final router = createHobbiesRouter(
          accessPolicy: policy,
          initialLocation: HobbiesRoutes.map,
        );
        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pumpAndSettle();
        expect(find.byType(HobbiesMapBrowseScreen), findsOneWidget);

        policy.revokeSession();
        await tester.pumpAndSettle();
        expect(find.byType(HobbiesMapBrowseScreen), findsNothing);
        expect(find.textContaining('Welcome to Hobbies'), findsOneWidget);
      },
    );

    testWidgets(
      'Home notification bell navigates when notificationsResolver is supplied',
      (tester) async {
        final policy = _TestHobbiesAccessPolicy(
          isAuthenticated: true,
          isHobbiesActivated: true,
        );
        final router = createHobbiesRouter(
          accessPolicy: policy,
          initialLocation: HobbiesRoutes.home,
          notificationsResolver: () => const [],
        );
        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const Key('hobbies_app_header_notifications_button')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(HobbiesNotificationsScreen), findsOneWidget);
      },
    );
  });
}
