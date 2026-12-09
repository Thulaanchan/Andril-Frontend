import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:andril_mobile/app/router/hobbies_router.dart';
import 'package:andril_mobile/core/constants/app_config.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/features/common/notifications/domain/notification_request_context.dart';
import 'package:andril_mobile/features/common/notifications/presentation/screens/notification_inbox_screen.dart';
import 'package:andril_mobile/features/common/notifications/presentation/screens/notifications_route_factory.dart';
import 'package:andril_mobile/features/hobbies/activation/presentation/screens/hobbies_module_inactive_screen.dart';
import 'package:andril_mobile/features/hobbies/andril_map/domain/entities/hobbies_map_attraction.dart';
import 'package:andril_mobile/features/hobbies/andril_map/presentation/screens/hobbies_map_browse_screen.dart';
import 'package:andril_mobile/features/hobbies/andril_map/presentation/screens/hobbies_map_contribution_form_screen.dart';
import 'package:andril_mobile/features/hobbies/andril_map/presentation/screens/hobbies_map_place_details_screen.dart';
import 'package:andril_mobile/features/hobbies/andril_map/presentation/screens/hobbies_my_map_submissions_screen.dart';
import 'package:andril_mobile/features/hobbies/diary/domain/entities/hobbies_diary_entry.dart';
import 'package:andril_mobile/features/hobbies/diary/presentation/screens/hobbies_diary_screen.dart';
import 'package:andril_mobile/features/hobbies/flight_points/domain/entities/hobbies_flight_point_transaction.dart';
import 'package:andril_mobile/features/hobbies/flight_points/presentation/screens/hobbies_flight_points_overview_screen.dart';
import 'package:andril_mobile/features/hobbies/interests_goals/presentation/screens/hobbies_preferences_screen.dart';
import 'package:andril_mobile/features/hobbies/notifications/domain/entities/hobbies_notification.dart';
import 'package:andril_mobile/features/hobbies/notifications/presentation/screens/hobbies_notifications_screen.dart';
import 'package:andril_mobile/features/hobbies/presentation/widgets/hobbies_motion.dart';
import 'package:andril_mobile/features/hobbies/safety/presentation/screens/hobbies_safety_screen.dart';
import 'package:andril_mobile/features/hobbies/shared_integrations/presentation/screens/hobbies_shared_integrations_screen.dart';
import 'package:andril_mobile/features/hobbies/xp/presentation/screens/hobbies_xp_overview_screen.dart';

class _UiTestAccessPolicy implements HobbiesAccessPolicy {
  const _UiTestAccessPolicy({
    required this.isAuthenticated,
    required this.isHobbiesActivated,
  });

  @override
  final bool isAuthenticated;

  @override
  final bool isHobbiesActivated;
}

class _MinimalSessionSource implements SessionSource {
  final StreamController<SessionEvent> _events =
      StreamController<SessionEvent>.broadcast();

  @override
  Stream<SessionEvent> get events => _events.stream;

  @override
  Future<SessionEvent> restore() async =>
      const SessionEvent(SessionEventKind.signedIn, subject: 'm3_ui_user');

  @override
  Future<SessionResolution> resolve(
    SessionEvent event, {
    bool? recovery,
  }) async =>
      const SessionResolution('m3_ui_user', recovery: false);

  void dispose() => _events.close();
}

void main() {
  const testPlace = HobbiesMapAttraction(
    id: 'place_1',
    name: 'Emerald Lookout',
    category: 'Scenic',
    description: 'Panoramic forest lookout.',
    latitude: 6.9271,
    longitude: 79.8612,
    distanceMeters: 42.0,
    isFirstExplorerRewardAvailable: true,
  );

  group('FE-04 Reduced Motion & HobbiesSurfaceCard', () {
    testWidgets('HobbiesMotion respects MediaQuery.disableAnimationsOf',
        (tester) async {
      late Duration resolved;
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Builder(
            builder: (context) {
              resolved = HobbiesMotion.accessible(
                context,
                HobbiesMotion.standard,
              );
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(resolved, Duration.zero);
    });

    testWidgets('HobbiesAnimatedStateSwitcher snaps immediately when revoked',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: HobbiesAnimatedStateSwitcher(
            isAuthorized: false,
            child: Text('Revoked', key: ValueKey<String>('revoked')),
          ),
        ),
      );
      final switcher = tester.widget<AnimatedSwitcher>(
        find.byType(AnimatedSwitcher),
      );
      expect(switcher.duration, Duration.zero);
    });
  });

  group('FE-02 / FE-05 Responsive Viewports & Visual Fidelity', () {
    final List<Size> viewports = <Size>[
      const Size(320, 640),
      const Size(360, 800),
      const Size(390, 844),
      const Size(412, 915),
      const Size(800, 400),
    ];

    testWidgets(
      'New M3 Hobbies screens render without overflow across mobile viewports, landscape, and 1.3x text scale',
      (tester) async {
        final List<Widget> screens = <Widget>[
          const HobbiesMapBrowseScreen(
              state: HobbiesMapBrowseState.unavailable),
          const HobbiesMapPlaceDetailsScreen(attraction: testPlace),
          const HobbiesMyMapSubmissionsScreen(),
          const HobbiesFlightPointsOverviewScreen(
            state: HobbiesFlightPointsState.ready,
            summary: HobbiesFlightPointsSummary(
              currentBalance: 15,
              lifetimeEarned: 15,
              approvedPlacesCount: 1,
            ),
          ),
          HobbiesDiaryScreen(
            screenState: HobbiesDiaryScreenState.ready,
            entries: <HobbiesDiaryEntry>[
              HobbiesDiaryEntry(
                id: 'd1',
                dateKey: '2026-12-01',
                title: 'Sketching',
                content: 'Botanical notes.',
                updatedAt: DateTime(2026, 12, 1),
              ),
            ],
          ),
          HobbiesNotificationsScreen(
            screenState: HobbiesNotificationsScreenState.ready,
            notifications: <HobbiesNotificationItem>[
              HobbiesNotificationItem(
                id: 'n1',
                title: 'Photo Approved',
                message: '+5 FP awarded',
                category: HobbiesNotificationCategory.rewards,
                timestamp: DateTime(2026, 12, 1),
              ),
            ],
          ),
          const HobbiesPreferencesScreen(),
          const HobbiesXpOverviewScreen(),
          const HobbiesSafetyScreen(),
          const HobbiesSharedIntegrationsScreen(),
          const HobbiesModuleInactiveScreen(),
        ];

        for (final viewport in viewports) {
          tester.view.physicalSize = viewport;
          tester.view.devicePixelRatio = 1.0;

          for (final screen in screens) {
            await tester.pumpWidget(
              MaterialApp(
                home: MediaQuery(
                  data: MediaQueryData(
                    size: viewport,
                    textScaler: const TextScaler.linear(1.3),
                  ),
                  child: screen,
                ),
              ),
            );
            await tester.pump();
            expect(
              tester.takeException(),
              isNull,
              reason:
                  'Unexpected layout error on ${screen.runtimeType} at $viewport',
            );
          }
        }
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });
      },
    );

    testWidgets(
      'Diary renders Mon-Sun 7-column calendar table & Notifications renders unread dot',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: HobbiesDiaryScreen(
              screenState: HobbiesDiaryScreenState.ready,
              entries: <HobbiesDiaryEntry>[
                HobbiesDiaryEntry(
                  id: 'd1',
                  dateKey: '2026-12-01',
                  title: 'Morning Walk',
                  content: 'Spotted kingfisher.',
                  updatedAt: DateTime(2026, 12, 1),
                ),
              ],
            ),
          ),
        );
        expect(find.byType(Table), findsOneWidget);
        expect(find.text('Mon'), findsOneWidget);
        expect(find.text('Sun'), findsOneWidget);

        await tester.pumpWidget(
          MaterialApp(
            home: HobbiesNotificationsScreen(
              screenState: HobbiesNotificationsScreenState.ready,
              notifications: <HobbiesNotificationItem>[
                HobbiesNotificationItem(
                  id: 'unread_1',
                  title: 'Club Invite',
                  message: 'Join Trails',
                  category: HobbiesNotificationCategory.clubs,
                  timestamp: DateTime(2026, 12, 1),
                  isRead: false,
                ),
              ],
            ),
          ),
        );
        expect(
          find.byKey(const Key('hobbies_notification_unread_dot_unread_1')),
          findsOneWidget,
        );
      },
    );
  });

  group('FE-07 Double-Submit Guard & FE-08 M4 Notifications Contract', () {
    testWidgets('Map contribution form ignores duplicate taps after submission',
        (tester) async {
      int submits = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: HobbiesMapContributionFormScreen(
            attraction: testPlace,
            capturedPhotoRef: 'live_cam_001',
            elapsedSeconds: 20,
            distanceMeters: 25.0,
            gpsAccuracyMeters: 8.0,
            onSubmit: (_) async {
              submits++;
              return true;
            },
          ),
        ),
      );
      await tester.enterText(
        find.byKey(const Key('hobbies_map_form_caption_field')),
        'A short description of the attraction',
      );
      await tester.ensureVisible(
        find.byKey(const Key('hobbies_map_form_submit_btn')),
      );
      await tester.tap(find.byKey(const Key('hobbies_map_form_submit_btn')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('hobbies_map_form_submit_btn')));
      await tester.pump();
      expect(submits, 1);
    });

    testWidgets(
      'HobbiesRouter integrates M4 NotificationsRouteFactory on /hobbies/notifications and Home bell',
      (tester) async {
        final sessionSource = _MinimalSessionSource();
        final session = SessionController(sessionSource);
        addTearDown(() {
          session.dispose();
          sessionSource.dispose();
        });
        await session.start();

        final apiClient = AndrilApiClient(
          AppConfig.fromValues(
            environment: 'development',
            supabaseUrl: 'https://example.supabase.co',
            publicKey: 'sb_publishable_test',
            apiBaseUrl: 'https://api.example.com',
          ),
          session,
        );

        final notificationsFactory = NotificationsRouteFactory(
          sessionController: session,
          apiClient: apiClient,
          moduleProfileId: (module) =>
              module == NotificationModule.hobbies ? 'hob_profile_1' : null,
        );

        final router = createHobbiesRouter(
          accessPolicy: const _UiTestAccessPolicy(
            isAuthenticated: true,
            isHobbiesActivated: true,
          ),
          initialLocation: HobbiesRoutes.home,
          notifications: notificationsFactory,
        );

        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const Key('hobbies_app_header_notifications_button')),
        );
        await tester.pumpAndSettle();
        expect(find.byType(NotificationInboxScreen), findsOneWidget);
      },
    );
  });
}
