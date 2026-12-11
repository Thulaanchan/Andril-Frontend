import 'dart:io';

import 'package:flutter/material.dart';

import '../../shared_core/settings/navigation/settings_navigation.dart';
import '../../core/widgets/feedback/andril_access_denied_view.dart';

import 'package:go_router/go_router.dart';

import '../../core/network/api_client/andril_api_client.dart';
import '../../core/security/session/session_controller.dart';

import '../../features/common/chat/domain/contracts/chat_contract.dart';
import '../../features/common/chat/domain/module_config.dart';
import '../../features/common/chat/presentation/lifecycle/module_chat_lifecycle.dart';
import '../../features/common/chat/presentation/navigation/group_chat_route_factory.dart';
import '../../features/common/chat/presentation/navigation/chat_entry_handoff.dart';
import '../../features/common/chat/presentation/screens/andril_chat_screen.dart';
import '../../features/common/chat/presentation/screens/andril_chats_list_screen.dart';
import '../../features/common/notifications/domain/notification_request_context.dart';
import '../../features/common/notifications/presentation/screens/notifications_route_factory.dart';

import '../../features/hobbies/activation/presentation/screens/hobbies_module_inactive_screen.dart';
import '../../features/hobbies/onboarding/presentation/screens/hobbies_welcome_screen.dart';
import '../../features/hobbies/andril_map/domain/entities/hobbies_map_attraction.dart';
import '../../features/hobbies/andril_map/data/mapbox/hobbies_mapbox_config.dart';
import '../../features/hobbies/andril_map/presentation/widgets/hobbies_map_binding.dart';
import '../../features/hobbies/andril_map/presentation/widgets/hobbies_map_browse_route_entry.dart';
import '../../features/hobbies/andril_map/domain/entities/hobbies_map_contribution.dart';
import '../../features/hobbies/andril_map/data/repositories/http_hobbies_map_flight_points_repository.dart';
import '../../features/hobbies/andril_map/presentation/screens/hobbies_map_browse_screen.dart';
import '../../features/hobbies/andril_map/presentation/screens/hobbies_map_camera_capture_screen.dart';
import '../../features/hobbies/andril_map/presentation/screens/hobbies_map_contribution_form_screen.dart';
import '../../features/hobbies/andril_map/presentation/screens/hobbies_map_place_details_screen.dart';
import '../../features/hobbies/andril_map/presentation/screens/hobbies_my_map_submissions_screen.dart';
import '../../features/common/groups/data/repositories/hobbies_shared_groups_repository.dart';
import '../../features/hobbies/clubs/domain/entities/hobbies_club.dart';
import '../../features/hobbies/clubs/domain/entities/hobbies_club_creation_policy.dart';
import '../../features/hobbies/clubs/domain/entities/hobbies_club_join_request_preview.dart';
import '../../features/hobbies/clubs/domain/entities/hobbies_club_member_preview.dart';
import '../../features/hobbies/clubs/presentation/screens/hobbies_club_create_screen.dart';
import '../../features/hobbies/clubs/presentation/screens/hobbies_club_details_screen.dart';
import '../../features/hobbies/clubs/presentation/widgets/hobbies_club_details_route_entry.dart';
import '../../features/hobbies/clubs/presentation/screens/hobbies_club_discussion_screen.dart';
import '../../features/hobbies/clubs/presentation/screens/hobbies_club_management_screen.dart';
import '../../features/hobbies/clubs/presentation/screens/hobbies_club_reports_screen.dart';
import '../../features/hobbies/clubs/presentation/screens/hobbies_clubs_discovery_screen.dart';
import '../../features/hobbies/clubs/presentation/widgets/hobbies_clubs_discovery_route_entry.dart';
import '../../features/hobbies/connections/presentation/screens/hobbies_connections_screen.dart';
import '../../features/hobbies/connections/presentation/widgets/hobbies_connections_route_entry.dart';
import '../../features/hobbies/diary/domain/entities/hobbies_diary_entry.dart';
import '../../features/hobbies/diary/presentation/screens/hobbies_diary_screen.dart';
import '../../features/hobbies/discovery/domain/entities/hobbies_discovery_person.dart';
import '../../features/hobbies/discovery/presentation/screens/hobbies_people_discovery_screen.dart';
import '../../features/hobbies/discovery/presentation/screens/hobbies_recommendation_preferences_screen.dart';
import '../../features/hobbies/discovery/presentation/screens/hobbies_visitor_profile_screen.dart';
import '../../features/hobbies/discovery/presentation/widgets/hobbies_visitor_profile_route_entry.dart';
import '../../features/hobbies/discovery/presentation/widgets/hobbies_people_discovery_route_entry.dart';
import '../../features/hobbies/flight_points/domain/entities/hobbies_flight_point_transaction.dart';
import '../../features/hobbies/flight_points/presentation/screens/hobbies_flight_points_history_screen.dart';
import '../../features/hobbies/flight_points/presentation/screens/hobbies_flight_points_overview_screen.dart';
import '../../features/hobbies/flight_points/presentation/widgets/hobbies_flight_points_route_entry.dart';
import '../../features/hobbies/gallery/data/datasources/http_hobbies_gallery_data_source.dart';
import '../../features/hobbies/gallery/presentation/widgets/hobbies_gallery_owner_route_entry.dart';
import '../../features/hobbies/gallery/presentation/viewmodels/hobbies_gallery_viewmodel.dart';
import '../../features/hobbies/gallery/presentation/widgets/hobbies_gallery_binding.dart';
import '../../features/hobbies/home/screens/hobbies_home_screen.dart';
import '../../features/hobbies/home/screens/hobbies_home_route_entry.dart';
import '../../features/hobbies/connections/data/repositories/http_hobbies_community_repository.dart';
import '../../features/hobbies/interests_goals/presentation/widgets/hobbies_preferences_route_entry.dart';
import '../../features/hobbies/notifications/domain/entities/hobbies_notification.dart';
import '../../features/hobbies/notifications/presentation/screens/hobbies_notifications_screen.dart';
import '../../features/hobbies/presentation/widgets/andril_hobbies_scaffold.dart';
import '../../features/hobbies/presentation/widgets/hobbies_bottom_nav_bar.dart';
import '../../features/hobbies/profile/domain/entities/hobbies_profile.dart';
import '../../features/hobbies/profile/screens/hobbies_profile_screen.dart';
import '../../features/hobbies/safety/presentation/screens/hobbies_safety_screen.dart';
import '../../features/hobbies/shared_integrations/presentation/screens/hobbies_shared_integrations_screen.dart';
import '../../features/hobbies/xp/domain/entities/hobbies_xp_models.dart';
import '../../features/hobbies/xp/presentation/screens/hobbies_xp_history_screen.dart';
import '../../features/hobbies/xp/presentation/screens/hobbies_xp_overview_screen.dart';
import '../themes/hobbies/hobbies_colors.dart';
import '../themes/hobbies/hobbies_theme.dart';
import '../themes/hobbies/hobbies_typography.dart';

/// Contract for evaluating route access to protected Hobbies module surfaces.
///
/// Production gates fail closed until M2 publishes official authentication
/// and module-activation contracts.
abstract interface class HobbiesAccessPolicy {
  /// Whether the user has an active, authenticated identity session.
  bool get isAuthenticated;

  /// Whether the user has completed onboarding and activated the Hobbies module.
  bool get isHobbiesActivated;
}

/// Default production access policy failing closed pending M2 integration.
class ProductionHobbiesAccessPolicy implements HobbiesAccessPolicy {
  const ProductionHobbiesAccessPolicy();

  @override
  bool get isAuthenticated => false;

  @override
  bool get isHobbiesActivated => false;
}

/// Route path constants for the Hobbies module.
abstract final class HobbiesRoutes {
  HobbiesRoutes._();

  static const String welcome = '/hobbies/welcome';
  static const String accessDenied = '/hobbies/access-denied';
  static const String inactive = '/hobbies/inactive';
  static const String home = '/hobbies/home';
  static const String gallery = '/hobbies/gallery';
  static const String map = '/hobbies/map';
  static const String mapSubmissions = '/hobbies/map/submissions';
  static const String mapPlaceDetails = '/hobbies/map/places/:placeId';
  static const String mapCamera = '/hobbies/map/places/:placeId/camera';
  static const String mapContribution =
      '/hobbies/map/places/:placeId/contribution';
  static const String flightPoints = '/hobbies/flight-points';
  static const String flightPointsHistory = '/hobbies/flight-points/history';
  static const String xp = '/hobbies/xp';
  static const String xpHistory = '/hobbies/xp/history';
  static const String diary = '/hobbies/diary';
  static const String notifications = '/hobbies/notifications';
  static const String safety = '/hobbies/safety';
  static const String preferences = '/hobbies/preferences';
  static const String integrations = '/hobbies/integrations';
  static const String recommendationPreferences =
      '/hobbies/recommendations/preferences';
  static const String peopleDiscovery = '/hobbies/people';
  static const String visitorProfile = '/hobbies/people/:memberId';
  static const String chat = '/hobbies/chat';
  static const String connections = '/hobbies/connections';
  static const String clubs = '/hobbies/clubs';
  static const String clubCreate = '/hobbies/clubs/create';
  static const String clubDetails = '/hobbies/clubs/:clubId';
  static const String clubManage = '/hobbies/clubs/:clubId/manage';
  static const String clubDiscussion = '/hobbies/clubs/:clubId/discussions';
  static const String clubReports = '/hobbies/clubs/:clubId/reports';
  static const String profile = '/hobbies/profile';

  static String mapPlaceDetailsLocation(String placeId) =>
      '/hobbies/map/places/${Uri.encodeComponent(placeId)}';

  static String mapCameraLocation(String placeId) =>
      '${mapPlaceDetailsLocation(placeId)}/camera';

  static String mapContributionLocation(String placeId) =>
      '${mapPlaceDetailsLocation(placeId)}/contribution';

  static String visitorProfileLocation(String memberId) =>
      '/hobbies/people/${Uri.encodeComponent(memberId)}';

  static String clubDiscussionLocation(String clubId) =>
      '/hobbies/clubs/${Uri.encodeComponent(clubId)}/discussions';

  static String clubReportsLocation(String clubId) =>
      '/hobbies/clubs/${Uri.encodeComponent(clubId)}/reports';

  static String clubDetailsLocation(String clubId) =>
      '/hobbies/clubs/${Uri.encodeComponent(clubId)}';

  static String clubManageLocation(String clubId) =>
      '/hobbies/clubs/${Uri.encodeComponent(clubId)}/manage';
}

/// Creates and configures the standalone [GoRouter] instance for the Hobbies module.
///
/// Security & Architecture Rules:
/// - Sole Injection Path: Uses [galleryViewModelBuilder] and trusted club resolvers
///   as the only authorized data creation/resolution mechanisms. Route arguments or
///   `state.extra` are strictly ignored to prevent arbitrary, stale, or unverified
///   payloads from bypassing active profile or club boundaries.
/// - Route Ownership: Creates one route-owned ViewModel per route entry and disposes it
///   upon route exit.
/// - Fail-Closed Fallback: When trusted resolvers/builders are omitted, renders safe
///   pending/unavailable states without fabricating mock data or permissions.
/// - Reactive Session Boundary: Optionally accepts [refreshListenable] (or listens to [accessPolicy]
///   when it implements [Listenable]) to trigger immediate route re-evaluation on logout or
///   module deactivation.
GoRouter createHobbiesRouter({
  HobbiesAccessPolicy accessPolicy = const ProductionHobbiesAccessPolicy(),
  HobbiesGalleryViewModel Function()? galleryViewModelBuilder,
  HttpHobbiesGalleryDataSource Function()? galleryDataSourceBuilder,
  HttpHobbiesCommunityRepository Function()? communityRepositoryBuilder,
  HttpHobbiesMapFlightPointsRepository Function()? mapRepositoryBuilder,
  HobbiesSharedGroupsRepository Function()? clubsRepositoryBuilder,
  HobbiesClub? Function(String clubId)? clubDetailsResolver,
  HobbiesClubDetailsState Function(String clubId)? clubDetailsStateResolver,
  HobbiesClubCreationQuota? Function()? clubCreationQuotaResolver,
  ValueChanged<HobbiesClubCreationDraft>? onCreateClubSubmit,
  bool? Function(String clubId)? clubManagementAuthorityResolver,
  String? Function()? currentHobbiesUserIdResolver,
  List<HobbiesClubMemberPreview>? Function(String clubId)? clubMembersResolver,
  List<HobbiesClubJoinRequestPreview>? Function(String clubId)?
  clubJoinRequestsResolver,
  HobbiesProfile? Function()? hobbiesProfileResolver,
  HobbiesProfileState Function()? hobbiesProfileStateResolver,
  HobbiesProfileGalleryPreviewResult? Function()? profileGalleryPreviewResolver,
  VoidCallback? onEditHobbiesProfileTap,
  VoidCallback? onEditHobbiesPreferencesTap,
  List<HobbiesMapAttraction>? Function()? mapAttractionsResolver,
  Future<List<HobbiesMapAttraction>> Function()? mapAttractionsLoader,
  HobbiesMapAttraction? Function(String placeId)? mapAttractionByIdResolver,
  Future<bool> Function(HobbiesMapContributionDraft)? mapContributionSubmit,
  List<HobbiesMapContribution>? Function()? mapSubmissionsResolver,
  HobbiesFlightPointsSummary? Function()? flightPointsSummaryResolver,
  List<HobbiesFlightPointTransaction>? Function()?
  flightPointsTransactionsResolver,
  HobbiesXpProfile? Function()? xpProfileResolver,
  List<HobbiesXpTransaction>? Function()? xpTransactionsResolver,
  List<HobbiesDiaryEntry>? Function()? diaryEntriesResolver,
  List<HobbiesNotificationItem>? Function()? notificationsResolver,
  HobbiesDiscoveryPerson? Function(String memberId)? visitorProfileResolver,
  String initialLocation = HobbiesRoutes.home,
  List<NavigatorObserver>? observers,
  Listenable? refreshListenable,
  ModuleChatLifecycle? chatPreview,
  NotificationsRouteFactory? notifications,
  SessionController? notificationSessionController,
  AndrilApiClient? notificationApiClient,
  Listenable? notificationProfileChanges,
}) {
  // Only a draft issued by this router's live camera callback may reach the
  // contribution form. Route extras supplied by a deep link are untrusted.
  HobbiesMapContributionDraft? verifiedMapCapture;
  final notificationRoutes =
      notifications ??
      (() {
        final session = notificationSessionController;
        final api = notificationApiClient;
        if (session == null || api == null) return null;
        return NotificationsRouteFactory(
          sessionController: session,
          apiClient: api,
          profileChanges: notificationProfileChanges,
          moduleProfileId: (module) => module == NotificationModule.hobbies
              ? currentHobbiesUserIdResolver?.call()
              : null,
        );
      })();
  final Listenable? effectiveRefresh =
      refreshListenable ??
      (accessPolicy is Listenable ? accessPolicy as Listenable : null);

  final Set<HobbiesNavTab> navTabs = _availableHobbiesNavTabs(chatPreview);

  return GoRouter(
    initialLocation: initialLocation,
    observers: observers,
    refreshListenable: chatPreview == null
        ? effectiveRefresh
        : Listenable.merge([effectiveRefresh, chatPreview]),
    redirect: (BuildContext context, GoRouterState state) {
      if (!accessPolicy.isAuthenticated || !accessPolicy.isHobbiesActivated) {
        verifiedMapCapture = null;
      }
      return _handleHobbiesRedirect(context, state, accessPolicy);
    },
    routes: <RouteBase>[
      GoRoute(
        path: HobbiesRoutes.welcome,
        name: 'hobbies-welcome',
        builder: (BuildContext context, GoRouterState state) =>
            HobbiesWelcomeScreen(
              canEnter:
                  accessPolicy.isAuthenticated &&
                  accessPolicy.isHobbiesActivated,
              onContinue: () {
                if (accessPolicy.isAuthenticated &&
                    accessPolicy.isHobbiesActivated) {
                  context.go(HobbiesRoutes.home);
                } else {
                  context.go(HobbiesRoutes.accessDenied);
                }
              },
            ),
      ),
      GoRoute(
        path: HobbiesRoutes.accessDenied,
        name: 'hobbies-access-denied',
        builder: (BuildContext context, GoRouterState state) =>
            _HobbiesAccessDeniedScreen(accessPolicy: accessPolicy),
      ),
      GoRoute(
        path: HobbiesRoutes.inactive,
        name: 'hobbies-inactive',
        builder: (BuildContext context, GoRouterState state) =>
            HobbiesModuleInactiveScreen(
              onBackToHubTap: () => context.go(HobbiesRoutes.welcome),
            ),
      ),
      GoRoute(
        path: HobbiesRoutes.home,
        name: 'hobbies-home',
        builder: (BuildContext context, GoRouterState state) {
          final notificationTap =
              notificationRoutes != null || notificationsResolver != null
              ? () => context.push(HobbiesRoutes.notifications)
              : null;
          final onPersonTap = (String memberId) =>
              context.push(HobbiesRoutes.visitorProfileLocation(memberId));
          final onNavTab = (HobbiesNavTab tab) => _handleHobbiesNavTabSelected(
            context,
            tab,
            currentTab: HobbiesNavTab.home,
            chatPreview: chatPreview,
          );
          final mapRepoBuilder = mapRepositoryBuilder;
          final communityRepoBuilder = communityRepositoryBuilder;
          if (mapRepoBuilder != null && communityRepoBuilder != null) {
            return HobbiesHomeRouteEntry(
              mapRepositoryBuilder: mapRepoBuilder,
              communityRepositoryBuilder: communityRepoBuilder,
              useReferenceArtwork: true,
              onSettingsTap: () => SettingsNavigation.open(context),
              onSafetyTap: () => context.push(HobbiesRoutes.safety),
              onIntegrationsTap: () => context.push(HobbiesRoutes.integrations),
              onRecommendationPreferencesTap: () =>
                  context.push(HobbiesRoutes.recommendationPreferences),
              onNotificationTap: notificationTap,
              onMapTap: () => context.push(HobbiesRoutes.map),
              onXpTap: () => context.push(HobbiesRoutes.xp),
              onDiaryTap: () => context.push(HobbiesRoutes.diary),
              onGalleryTap: () => context.push(HobbiesRoutes.gallery),
              onExploreTap: () => context.go(HobbiesRoutes.peopleDiscovery),
              onSeeAllRecommendationsTap: () =>
                  context.go(HobbiesRoutes.peopleDiscovery),
              onPersonTap: onPersonTap,
              onConnectionsTap: () => context.go(HobbiesRoutes.connections),
              onNavTabSelected: onNavTab,
              availableNavTabs: navTabs,
            );
          }
          return HobbiesHomeScreen(
            useReferenceArtwork: true,
            state: HobbiesHomeScreenState.unavailable,
            onSettingsTap: () => SettingsNavigation.open(context),
            onSafetyTap: () => context.push(HobbiesRoutes.safety),
            onIntegrationsTap: () => context.push(HobbiesRoutes.integrations),
            onRecommendationPreferencesTap: () =>
                context.push(HobbiesRoutes.recommendationPreferences),
            onNotificationTap: notificationTap,
            onMapTap: () => context.push(HobbiesRoutes.map),
            onXpTap: () => context.push(HobbiesRoutes.xp),
            onDiaryTap: () => context.push(HobbiesRoutes.diary),
            onGalleryTap: () => context.push(HobbiesRoutes.gallery),
            onExploreTap: () => context.go(HobbiesRoutes.peopleDiscovery),
            onSeeAllRecommendationsTap: () =>
                context.go(HobbiesRoutes.peopleDiscovery),
            onPersonTap: onPersonTap,
            onConnectionsTap: () => context.go(HobbiesRoutes.connections),
            onNavTabSelected: onNavTab,
            availableNavTabs: navTabs,
          );
        },
      ),
      GoRoute(
        path: HobbiesRoutes.peopleDiscovery,
        name: 'hobbies-people-discovery',
        builder: (BuildContext context, GoRouterState state) =>
            communityRepositoryBuilder != null
            ? HobbiesPeopleDiscoveryRouteEntry(
                repositoryBuilder: communityRepositoryBuilder,
                onPersonTap: (String memberId) => context.push(
                  HobbiesRoutes.visitorProfileLocation(memberId),
                ),
                onBackTap: () => context.go(HobbiesRoutes.home),
                onConnectionsTap: () => context.go(HobbiesRoutes.connections),
                onClubsTap: () => context.push(HobbiesRoutes.clubs),
                onTabSelected: (HobbiesNavTab tab) =>
                    _handleHobbiesNavTabSelected(
                      context,
                      tab,
                      currentTab: HobbiesNavTab.explore,
                      chatPreview: chatPreview,
                    ),
                availableNavTabs: navTabs,
              )
            : HobbiesPeopleDiscoveryScreen(
                supportsLocationFilter: false,
                supportsVerificationFilter: false,
                onBackTap: () => context.go(HobbiesRoutes.home),
                onConnectionsTap: () => context.go(HobbiesRoutes.connections),
                onClubsTap: () => context.push(HobbiesRoutes.clubs),
                onTabSelected: (HobbiesNavTab tab) =>
                    _handleHobbiesNavTabSelected(
                      context,
                      tab,
                      currentTab: HobbiesNavTab.explore,
                      chatPreview: chatPreview,
                    ),
                availableNavTabs: navTabs,
              ),
      ),
      GoRoute(
        path: HobbiesRoutes.visitorProfile,
        name: 'hobbies-visitor-profile',
        builder: (BuildContext context, GoRouterState state) {
          final String memberId = (state.pathParameters['memberId'] ?? '')
              .trim();
          return _ReactiveHobbiesRouteBoundary(
            refreshListenable: effectiveRefresh,
            accessPolicy: accessPolicy,
            unauthenticatedFallback: (_) => const HobbiesVisitorProfileScreen(
              state: HobbiesVisitorProfileState.accessDenied,
            ),
            builder: (BuildContext ctx) {
              void back() {
                if (ctx.canPop()) {
                  ctx.pop();
                } else {
                  ctx.go(HobbiesRoutes.peopleDiscovery);
                }
              }

              if (memberId.isEmpty) {
                return HobbiesVisitorProfileScreen(
                  state: HobbiesVisitorProfileState.unavailable,
                  onBackTap: back,
                );
              }
              final owner = currentHobbiesUserIdResolver?.call();
              if (visitorProfileResolver == null &&
                  communityRepositoryBuilder != null &&
                  owner != null &&
                  owner.isNotEmpty &&
                  owner != memberId) {
                return HobbiesVisitorProfileRouteEntry(
                  key: ValueKey((owner, memberId)),
                  memberId: memberId,
                  repositoryBuilder: communityRepositoryBuilder,
                  onBackTap: back,
                  onConnectionsTap: () => ctx.push(HobbiesRoutes.connections),
                );
              }
              final HobbiesDiscoveryPerson? person = visitorProfileResolver
                  ?.call(memberId);
              if (person == null || person.id != memberId) {
                return HobbiesVisitorProfileScreen(
                  state: HobbiesVisitorProfileState.unavailable,
                  onBackTap: back,
                );
              }
              return HobbiesVisitorProfileScreen(
                person: person,
                state: HobbiesVisitorProfileState.ready,
                onBackTap: back,
              );
            },
          );
        },
      ),
      GoRoute(
        path: HobbiesRoutes.connections,
        name: 'hobbies-connections',
        builder: (BuildContext context, GoRouterState state) =>
            communityRepositoryBuilder != null
            ? HobbiesConnectionsRouteEntry(
                repositoryBuilder: communityRepositoryBuilder,
                apiClient: notificationApiClient,
                sessionController: notificationSessionController,
                moduleProfileId: currentHobbiesUserIdResolver,
                authorizationChanges: notificationProfileChanges,
                onBackTap: () => context.go(HobbiesRoutes.home),
                onTabSelected: (HobbiesNavTab tab) =>
                    _handleHobbiesNavTabSelected(
                      context,
                      tab,
                      currentTab: null,
                      chatPreview: chatPreview,
                    ),
                availableNavTabs: navTabs,
              )
            : HobbiesConnectionsScreen(
                onBackTap: () => context.go(HobbiesRoutes.home),
                onTabSelected: (HobbiesNavTab tab) =>
                    _handleHobbiesNavTabSelected(
                      context,
                      tab,
                      currentTab: null,
                      chatPreview: chatPreview,
                    ),
                availableNavTabs: navTabs,
              ),
      ),
      GoRoute(
        path: HobbiesRoutes.clubs,
        name: 'hobbies-clubs',
        builder: (BuildContext context, GoRouterState state) {
          final HobbiesClubCreationQuota? quota = clubCreationQuotaResolver
              ?.call();
          final bool canCreate = quota != null && quota.isCreationAuthorized;

          if (clubsRepositoryBuilder != null) {
            return HobbiesClubsDiscoveryRouteEntry(
              repositoryBuilder: clubsRepositoryBuilder,
              onBackTap: () => context.go(HobbiesRoutes.home),
              onCreateClubTap: canCreate
                  ? () => context.push(HobbiesRoutes.clubCreate)
                  : null,
              onClubTap: (String clubId) =>
                  context.push(HobbiesRoutes.clubDetailsLocation(clubId)),
              onTabSelected: (HobbiesNavTab tab) =>
                  _handleHobbiesNavTabSelected(
                    context,
                    tab,
                    currentTab: HobbiesNavTab.clubs,
                    chatPreview: chatPreview,
                  ),
              availableNavTabs: navTabs,
            );
          }

          return HobbiesClubsDiscoveryScreen(
            onBackTap: () => context.go(HobbiesRoutes.home),
            onCreateClubTap: canCreate
                ? () => context.push(HobbiesRoutes.clubCreate)
                : null,
            onClubTap: (String clubId) =>
                context.push(HobbiesRoutes.clubDetailsLocation(clubId)),
            onTabSelected: (HobbiesNavTab tab) => _handleHobbiesNavTabSelected(
              context,
              tab,
              currentTab: HobbiesNavTab.clubs,
              chatPreview: chatPreview,
            ),
            currentTab: HobbiesNavTab.clubs,
            availableNavTabs: navTabs,
          );
        },
      ),
      // Static create route precedes parameterized :clubId route so 'create'
      // is never captured as a Club ID.
      GoRoute(
        path: HobbiesRoutes.clubCreate,
        name: 'hobbies-club-create',
        builder: (BuildContext context, GoRouterState state) {
          // Security Invariant: Arbitrary `state.extra` is strictly ignored.
          final HobbiesClubCreationQuota? quota = clubCreationQuotaResolver
              ?.call();

          void handleBack() {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(HobbiesRoutes.clubs);
            }
          }

          if (quota == null) {
            return HobbiesClubCreateScreen(
              state: HobbiesClubCreateState.unavailable,
              onBackTap: handleBack,
              onCancelTap: handleBack,
            );
          }

          if (quota.isQuotaReached) {
            return HobbiesClubCreateScreen(
              state: HobbiesClubCreateState.quotaReached,
              creationQuota: quota,
              onBackTap: handleBack,
              onCancelTap: handleBack,
            );
          }

          if (!quota.isCreationAuthorized) {
            return HobbiesClubCreateScreen(
              state: HobbiesClubCreateState.unavailable,
              creationQuota: quota,
              onBackTap: handleBack,
              onCancelTap: handleBack,
            );
          }

          return HobbiesClubCreateScreen(
            state: HobbiesClubCreateState.ready,
            creationQuota: quota,
            onSubmit: onCreateClubSubmit,
            onBackTap: handleBack,
            onCancelTap: handleBack,
          );
        },
      ),
      GoRoute(
        path: HobbiesRoutes.clubManage,
        name: 'hobbies-club-manage',
        builder: (BuildContext context, GoRouterState state) {
          final String clubId = state.pathParameters['clubId'] ?? '';

          void handleBack(BuildContext ctx) {
            if (ctx.canPop()) {
              ctx.pop();
            } else {
              ctx.go(
                clubId.isEmpty
                    ? HobbiesRoutes.clubs
                    : HobbiesRoutes.clubDetailsLocation(clubId),
              );
            }
          }

          return _ReactiveHobbiesRouteBoundary(
            refreshListenable: effectiveRefresh,
            accessPolicy: accessPolicy,
            unauthenticatedFallback: (BuildContext ctx) =>
                HobbiesClubManagementScreen(
                  state: HobbiesClubManagementState.accessDenied,
                  onBackTap: () => handleBack(ctx),
                ),
            builder: (BuildContext ctx) {
              // Security Invariant: Arbitrary `state.extra` is strictly ignored.
              // Only trusted injected resolvers may supply Club & organizer context.
              final HobbiesClub? resolvedClub = clubId.isEmpty
                  ? null
                  : clubDetailsResolver?.call(clubId);

              if (resolvedClub != null && resolvedClub.id != clubId) {
                return HobbiesClubManagementScreen(
                  state: HobbiesClubManagementState.accessDenied,
                  onBackTap: () => handleBack(ctx),
                );
              }

              final HobbiesClubDetailsState resolvedDetailsState =
                  clubDetailsStateResolver?.call(clubId) ??
                  (resolvedClub != null
                      ? HobbiesClubDetailsState.ready
                      : HobbiesClubDetailsState.unavailable);

              switch (resolvedDetailsState) {
                case HobbiesClubDetailsState.loading:
                  return HobbiesClubManagementScreen(
                    state: HobbiesClubManagementState.loading,
                    onBackTap: () => handleBack(ctx),
                  );
                case HobbiesClubDetailsState.error:
                  return HobbiesClubManagementScreen(
                    state: HobbiesClubManagementState.error,
                    onBackTap: () => handleBack(ctx),
                  );
                case HobbiesClubDetailsState.empty:
                  return HobbiesClubManagementScreen(
                    state: HobbiesClubManagementState.empty,
                    onBackTap: () => handleBack(ctx),
                  );
                case HobbiesClubDetailsState.accessDenied:
                  return HobbiesClubManagementScreen(
                    state: HobbiesClubManagementState.accessDenied,
                    onBackTap: () => handleBack(ctx),
                  );
                case HobbiesClubDetailsState.unavailable:
                  return HobbiesClubManagementScreen(
                    state: HobbiesClubManagementState.unavailable,
                    onBackTap: () => handleBack(ctx),
                  );
                case HobbiesClubDetailsState.ready:
                  if (resolvedClub == null) {
                    return HobbiesClubManagementScreen(
                      state: HobbiesClubManagementState.unavailable,
                      onBackTap: () => handleBack(ctx),
                    );
                  }
                  final bool? explicitAuthority =
                      clubManagementAuthorityResolver?.call(clubId);
                  final bool isAuthorized =
                      HobbiesClubManagementScreen.isTrustedManagementAuthorized(
                        club: resolvedClub,
                        canManageClub: explicitAuthority,
                        expectedClubId: clubId,
                      );

                  if (!isAuthorized) {
                    return HobbiesClubManagementScreen(
                      state: HobbiesClubManagementState.accessDenied,
                      onBackTap: () => handleBack(ctx),
                    );
                  }

                  return HobbiesClubManagementScreen(
                    club: resolvedClub,
                    state: HobbiesClubManagementState.ready,
                    canManageClub: explicitAuthority,
                    currentHobbiesUserId: currentHobbiesUserIdResolver?.call(),
                    members: clubMembersResolver?.call(clubId),
                    joinRequests: clubJoinRequestsResolver?.call(clubId),
                    onViewPublicClubTap: () =>
                        ctx.go(HobbiesRoutes.clubDetailsLocation(clubId)),
                    onBackTap: () => handleBack(ctx),
                  );
              }
            },
          );
        },
      ),
      GoRoute(
        path: HobbiesRoutes.clubDetails,
        name: 'hobbies-club-details',
        builder: (BuildContext context, GoRouterState state) {
          final String clubId = state.pathParameters['clubId'] ?? '';

          void handleBack(BuildContext ctx) {
            if (ctx.canPop()) {
              ctx.pop();
            } else {
              ctx.go(HobbiesRoutes.clubs);
            }
          }

          return _ReactiveHobbiesRouteBoundary(
            refreshListenable: effectiveRefresh,
            accessPolicy: accessPolicy,
            unauthenticatedFallback: (BuildContext ctx) =>
                HobbiesClubDetailsScreen(
                  state: HobbiesClubDetailsState.accessDenied,
                  onBackTap: () => handleBack(ctx),
                ),
            builder: (BuildContext ctx) {
              // Security Invariant: Arbitrary `state.extra` is strictly ignored.
              // Only the trusted injected resolver may supply club details.
              if (clubsRepositoryBuilder != null &&
                  clubDetailsResolver == null) {
                return HobbiesClubDetailsRouteEntry(
                  key: ValueKey((currentHobbiesUserIdResolver?.call(), clubId)),
                  clubId: clubId,
                  repositoryBuilder: clubsRepositoryBuilder,
                  onBackTap: () => handleBack(ctx),
                );
              }
              final HobbiesClub? resolvedClub = clubId.isEmpty
                  ? null
                  : clubDetailsResolver?.call(clubId);

              if (resolvedClub != null && resolvedClub.id != clubId) {
                return HobbiesClubDetailsScreen(
                  state: HobbiesClubDetailsState.accessDenied,
                  onBackTap: () => handleBack(ctx),
                );
              }

              final HobbiesClubDetailsState resolvedState =
                  clubDetailsStateResolver?.call(clubId) ??
                  (resolvedClub != null
                      ? HobbiesClubDetailsState.ready
                      : HobbiesClubDetailsState.unavailable);

              final bool isClosed =
                  resolvedClub != null &&
                  (resolvedClub.isClosed == true ||
                      resolvedClub.membershipStatus ==
                          HobbiesClubMembershipStatus.closed);
              final bool? explicitAuthority = clubId.isEmpty
                  ? null
                  : clubManagementAuthorityResolver?.call(clubId);
              final bool canManage =
                  resolvedState == HobbiesClubDetailsState.ready &&
                  HobbiesClubManagementScreen.isTrustedManagementAuthorized(
                    club: resolvedClub,
                    canManageClub: explicitAuthority,
                    expectedClubId: clubId,
                  );
              final List<HobbiesClubMemberPreview>? authorizedMembers =
                  resolvedClub != null &&
                      resolvedClub.id == clubId &&
                      resolvedState == HobbiesClubDetailsState.ready &&
                      !isClosed &&
                      (resolvedClub.membershipStatus?.isMemberOrOwner ?? false)
                  ? clubMembersResolver?.call(clubId)
                  : null;

              return HobbiesClubDetailsScreen(
                club: resolvedClub,
                state: resolvedState,
                members: authorizedMembers,
                onManageClubTap: canManage
                    ? () => ctx.push(HobbiesRoutes.clubManageLocation(clubId))
                    : null,
                onBackTap: () => handleBack(ctx),
              );
            },
          );
        },
      ),
      GoRoute(
        path: HobbiesRoutes.chat,
        builder: (context, state) => _hobbiesChatEntry(context, chatPreview),
        routes: [
          GoRoute(
            path: ':conversationId',
            builder: (context, state) => _hobbiesChatEntry(
              context,
              chatPreview,
              conversationId: state.pathParameters['conversationId'],
              api: notificationApiClient,
              session: notificationSessionController,
              ownProfileId: currentHobbiesUserIdResolver?.call(),
              accessPolicy: accessPolicy,
            ),
          ),
        ],
      ),
      GoRoute(
        path: HobbiesRoutes.gallery,
        name: 'hobbies-gallery',
        builder: (BuildContext context, GoRouterState state) {
          // Security Invariant: Arbitrary `state.extra` is strictly ignored.
          // Only the trusted injected builder is authorized to create the ViewModel.
          return _HobbiesGalleryRouteEntry(
            viewModelBuilder: galleryViewModelBuilder,
            dataSourceBuilder: galleryDataSourceBuilder,
          );
        },
      ),
      GoRoute(
        path: HobbiesRoutes.profile,
        name: 'hobbies-profile',
        builder: (BuildContext context, GoRouterState state) {
          void handleBack(BuildContext ctx) {
            if (ctx.canPop()) {
              ctx.pop();
            } else {
              ctx.go(HobbiesRoutes.home);
            }
          }

          return _ReactiveHobbiesRouteBoundary(
            refreshListenable: effectiveRefresh,
            accessPolicy: accessPolicy,
            unauthenticatedFallback: (BuildContext ctx) => HobbiesProfileScreen(
              state: HobbiesProfileState.accessDenied,
              isAuthenticated: accessPolicy.isAuthenticated,
              isHobbiesActivated: accessPolicy.isHobbiesActivated,
              onBackTap: () => handleBack(ctx),
            ),
            builder: (BuildContext ctx) {
              // Security Invariant: Arbitrary `state.extra` is strictly ignored.
              // Require trusted active Hobbies identity before reading profile or gallery payloads.
              final String? rawUserId = currentHobbiesUserIdResolver?.call();
              final String? currentUserId =
                  (rawUserId == null || rawUserId.trim().isEmpty)
                  ? null
                  : rawUserId.trim();

              if (currentUserId == null) {
                return HobbiesProfileScreen(
                  state: HobbiesProfileState.accessDenied,
                  isAuthenticated: accessPolicy.isAuthenticated,
                  isHobbiesActivated: accessPolicy.isHobbiesActivated,
                  onBackTap: () => handleBack(ctx),
                );
              }

              void handleProfileTabSelected(HobbiesNavTab tab) =>
                  _handleHobbiesNavTabSelected(
                    ctx,
                    tab,
                    currentTab: HobbiesNavTab.profile,
                    chatPreview: chatPreview,
                  );

              final HobbiesProfile? resolvedProfile = hobbiesProfileResolver
                  ?.call();
              final HobbiesProfileState requestedState =
                  hobbiesProfileStateResolver?.call() ??
                  (resolvedProfile != null
                      ? HobbiesProfileState.ready
                      : HobbiesProfileState.unavailable);

              if (requestedState != HobbiesProfileState.ready) {
                final HobbiesProfileState safeState =
                    (resolvedProfile != null &&
                        !HobbiesProfile.isTrustedProfile(
                          resolvedProfile,
                          expectedHobbiesUserId: currentUserId,
                          isAuthenticated: accessPolicy.isAuthenticated,
                          isHobbiesActivated: accessPolicy.isHobbiesActivated,
                        ))
                    ? HobbiesProfileState.accessDenied
                    : requestedState;

                return HobbiesProfileScreen(
                  state: safeState,
                  isAuthenticated: accessPolicy.isAuthenticated,
                  isHobbiesActivated: accessPolicy.isHobbiesActivated,
                  currentHobbiesUserId: currentUserId,
                  onBackTap: () => handleBack(ctx),
                  onTabSelected: handleProfileTabSelected,
                  currentNavTab: HobbiesNavTab.profile,
                  availableNavTabs: navTabs,
                );
              }

              final bool isProfileAuthorized = HobbiesProfile.isTrustedProfile(
                resolvedProfile,
                expectedHobbiesUserId: currentUserId,
                isAuthenticated: accessPolicy.isAuthenticated,
                isHobbiesActivated: accessPolicy.isHobbiesActivated,
              );

              if (!isProfileAuthorized) {
                return HobbiesProfileScreen(
                  state: HobbiesProfileState.accessDenied,
                  isAuthenticated: accessPolicy.isAuthenticated,
                  isHobbiesActivated: accessPolicy.isHobbiesActivated,
                  currentHobbiesUserId: currentUserId,
                  onBackTap: () => handleBack(ctx),
                );
              }

              final HobbiesProfileGalleryPreviewResult? resolvedGalleryResult =
                  profileGalleryPreviewResolver?.call();
              final bool isGalleryUnavailable =
                  profileGalleryPreviewResolver == null ||
                  resolvedGalleryResult == null ||
                  !resolvedGalleryResult.isIntegrationAvailable;
              final bool isGalleryAccessDenied =
                  !isGalleryUnavailable &&
                  !HobbiesProfileGalleryPreviewResult.isTrustedGalleryPreview(
                    resolvedGalleryResult,
                    expectedHobbiesUserId: currentUserId,
                    isAuthenticated: accessPolicy.isAuthenticated,
                    isHobbiesActivated: accessPolicy.isHobbiesActivated,
                  );

              return HobbiesProfileScreen(
                profile: resolvedProfile,
                state: HobbiesProfileState.ready,
                galleryPreviewResult:
                    (!isGalleryUnavailable && !isGalleryAccessDenied)
                    ? resolvedGalleryResult
                    : null,
                isGalleryUnavailable: isGalleryUnavailable,
                isGalleryAccessDenied: isGalleryAccessDenied,
                isAuthenticated: accessPolicy.isAuthenticated,
                isHobbiesActivated: accessPolicy.isHobbiesActivated,
                currentHobbiesUserId: currentUserId,
                onBackTap: () => handleBack(ctx),
                onEditProfileTap: onEditHobbiesProfileTap,
                onEditPreferencesTap:
                    onEditHobbiesPreferencesTap ??
                    () => ctx.push(HobbiesRoutes.preferences),
                onGalleryTap: (!isGalleryUnavailable && !isGalleryAccessDenied)
                    ? () => ctx.push(HobbiesRoutes.gallery)
                    : null,
                onFlightPointsTap: () => ctx.push(HobbiesRoutes.flightPoints),
                onXpTap: () => ctx.push(HobbiesRoutes.xp),
                onMapContributionsTap: () =>
                    ctx.push(HobbiesRoutes.mapSubmissions),
                onClubsTap: () => ctx.go(HobbiesRoutes.clubs),
                onConnectionsTap: () => ctx.go(HobbiesRoutes.connections),
                onTabSelected: handleProfileTabSelected,
                currentNavTab: HobbiesNavTab.profile,
                availableNavTabs: navTabs,
              );
            },
          );
        },
      ),
      GoRoute(
        path: HobbiesRoutes.map,
        name: 'hobbies-map',
        builder: (BuildContext context, GoRouterState state) =>
            _guardedHobbiesRoute(
              refreshListenable: effectiveRefresh,
              accessPolicy: accessPolicy,
              builder: (BuildContext ctx) {
                if (mapAttractionsLoader != null) {
                  return HobbiesMapBinding(
                    loadAttractions: mapAttractionsLoader,
                    onBackTap: () =>
                        ctx.canPop() ? ctx.pop() : ctx.go(HobbiesRoutes.home),
                    onAttractionTap: (place) => ctx.push(
                      HobbiesRoutes.mapPlaceDetailsLocation(place.id),
                    ),
                    onSubmissionsTap: () =>
                        ctx.push(HobbiesRoutes.mapSubmissions),
                  );
                }
                if (mapRepositoryBuilder != null) {
                  return HobbiesMapBrowseRouteEntry(
                    repositoryBuilder: mapRepositoryBuilder,
                    mapboxConfig: HobbiesMapboxConfig.fromEnvironment(),
                    onAttractionTap: (place) => ctx.push(
                      HobbiesRoutes.mapPlaceDetailsLocation(place.id),
                    ),
                    onSubmissionsTap: () =>
                        ctx.push(HobbiesRoutes.mapSubmissions),
                    onBackTap: () =>
                        ctx.canPop() ? ctx.pop() : ctx.go(HobbiesRoutes.home),
                  );
                }
                final List<HobbiesMapAttraction>? attractions =
                    mapAttractionsResolver?.call();
                return HobbiesMapBrowseScreen(
                  mapboxConfig: HobbiesMapboxConfig.fromEnvironment(),
                  initialAttractions: attractions,
                  state: attractions == null
                      ? HobbiesMapBrowseState.unavailable
                      : (attractions.isEmpty
                            ? HobbiesMapBrowseState.empty
                            : HobbiesMapBrowseState.ready),
                  onAttractionTap: (HobbiesMapAttraction place) =>
                      ctx.push(HobbiesRoutes.mapPlaceDetailsLocation(place.id)),
                  onSubmissionsTap: () =>
                      ctx.push(HobbiesRoutes.mapSubmissions),
                );
              },
            ),
      ),
      GoRoute(
        path: HobbiesRoutes.mapSubmissions,
        name: 'hobbies-map-submissions',
        builder: (BuildContext context, GoRouterState state) =>
            _guardedHobbiesRoute(
              refreshListenable: effectiveRefresh,
              accessPolicy: accessPolicy,
              builder: (BuildContext ctx) {
                final List<HobbiesMapContribution>? items =
                    mapSubmissionsResolver?.call();
                return HobbiesMyMapSubmissionsScreen(
                  submissions: items,
                  state: items == null
                      ? HobbiesMapSubmissionsState.unavailable
                      : (items.isEmpty
                            ? HobbiesMapSubmissionsState.empty
                            : HobbiesMapSubmissionsState.ready),
                );
              },
            ),
      ),
      GoRoute(
        path: HobbiesRoutes.mapPlaceDetails,
        name: 'hobbies-map-place-details',
        builder: (BuildContext context, GoRouterState state) =>
            _guardedHobbiesRoute(
              refreshListenable: effectiveRefresh,
              accessPolicy: accessPolicy,
              builder: (BuildContext ctx) {
                final String placeId = (state.pathParameters['placeId'] ?? '')
                    .trim();
                final HobbiesMapAttraction? place = placeId.isEmpty
                    ? null
                    : mapAttractionByIdResolver?.call(placeId);
                return HobbiesMapPlaceDetailsScreen(
                  attraction: place,
                  onBackTap: () =>
                      ctx.canPop() ? ctx.pop() : ctx.go(HobbiesRoutes.map),
                  useDeviceCaptureFlow:
                      place != null && mapContributionSubmit != null,
                  onStartLiveCapture:
                      place == null || mapContributionSubmit == null
                      ? null
                      : () =>
                            ctx.push(HobbiesRoutes.mapCameraLocation(place.id)),
                );
              },
            ),
      ),
      GoRoute(
        path: HobbiesRoutes.mapCamera,
        name: 'hobbies-map-camera',
        builder: (BuildContext context, GoRouterState state) =>
            _guardedHobbiesRoute(
              refreshListenable: effectiveRefresh,
              accessPolicy: accessPolicy,
              builder: (BuildContext ctx) {
                final placeId = (state.pathParameters['placeId'] ?? '').trim();
                final place = placeId.isEmpty
                    ? null
                    : mapAttractionByIdResolver?.call(placeId);
                if (place == null || mapContributionSubmit == null) {
                  return const Scaffold(
                    body: Center(
                      child: Text('Map contribution is unavailable.'),
                    ),
                  );
                }
                return HobbiesMapCameraCaptureScreen(
                  attraction: place,
                  useDeviceCamera: true,
                  onVerifiedPhotoCaptured:
                      ({
                        required capturedPath,
                        required elapsedSeconds,
                        required distanceMeters,
                        required gpsAccuracyMeters,
                      }) {
                        verifiedMapCapture = HobbiesMapContributionDraft(
                          attractionId: place.id,
                          photoRef: capturedPath,
                          caption: '',
                          elapsedSeconds: elapsedSeconds,
                          distanceMeters: distanceMeters,
                          gpsAccuracyMeters: gpsAccuracyMeters,
                        );
                        ctx.push(
                          HobbiesRoutes.mapContributionLocation(place.id),
                          extra: verifiedMapCapture,
                        );
                      },
                );
              },
            ),
      ),
      GoRoute(
        path: HobbiesRoutes.mapContribution,
        name: 'hobbies-map-contribution',
        builder: (BuildContext context, GoRouterState state) =>
            _guardedHobbiesRoute(
              refreshListenable: effectiveRefresh,
              accessPolicy: accessPolicy,
              builder: (BuildContext ctx) {
                final placeId = (state.pathParameters['placeId'] ?? '').trim();
                final place = placeId.isEmpty
                    ? null
                    : mapAttractionByIdResolver?.call(placeId);
                final capture = state.extra;
                if (place == null ||
                    mapContributionSubmit == null ||
                    capture is! HobbiesMapContributionDraft ||
                    !identical(capture, verifiedMapCapture) ||
                    capture.attractionId != place.id) {
                  return const Scaffold(
                    body: Center(
                      child: Text(
                        'Capture unavailable. Start a new live session.',
                      ),
                    ),
                  );
                }
                return HobbiesMapContributionFormScreen(
                  attraction: place,
                  capturedPhotoRef: capture.photoRef,
                  elapsedSeconds: capture.elapsedSeconds,
                  distanceMeters: capture.distanceMeters,
                  gpsAccuracyMeters: capture.gpsAccuracyMeters,
                  onSubmit: (draft) async {
                    final accepted = await mapContributionSubmit(draft);
                    if (accepted) verifiedMapCapture = null;
                    return accepted;
                  },
                  onRetake: () {
                    verifiedMapCapture = null;
                    ctx.go(HobbiesRoutes.mapCameraLocation(place.id));
                  },
                );
              },
            ),
      ),
      GoRoute(
        path: HobbiesRoutes.flightPoints,
        name: 'hobbies-flight-points',
        builder: (BuildContext context, GoRouterState state) =>
            _guardedHobbiesRoute(
              refreshListenable: effectiveRefresh,
              accessPolicy: accessPolicy,
              builder: (BuildContext ctx) {
                if (flightPointsSummaryResolver == null &&
                    mapRepositoryBuilder != null) {
                  return HobbiesFlightPointsRouteEntry(
                    repositoryBuilder: mapRepositoryBuilder,
                    onExploreMapTap: () => ctx.push(HobbiesRoutes.map),
                    onViewHistoryTap: () =>
                        ctx.push(HobbiesRoutes.flightPointsHistory),
                  );
                }
                final HobbiesFlightPointsSummary? summary =
                    flightPointsSummaryResolver?.call();
                final List<HobbiesFlightPointTransaction>? txs =
                    flightPointsTransactionsResolver?.call();
                return HobbiesFlightPointsOverviewScreen(
                  summary: summary,
                  recentTransactions: txs,
                  state: summary == null
                      ? HobbiesFlightPointsState.unavailable
                      : HobbiesFlightPointsState.ready,
                  onExploreMapTap: () => ctx.push(HobbiesRoutes.map),
                  onViewHistoryTap: () =>
                      ctx.push(HobbiesRoutes.flightPointsHistory),
                );
              },
            ),
      ),
      GoRoute(
        path: HobbiesRoutes.flightPointsHistory,
        name: 'hobbies-flight-points-history',
        builder: (BuildContext context, GoRouterState state) =>
            _guardedHobbiesRoute(
              refreshListenable: effectiveRefresh,
              accessPolicy: accessPolicy,
              builder: (BuildContext ctx) {
                if (flightPointsTransactionsResolver == null &&
                    mapRepositoryBuilder != null) {
                  return HobbiesFlightPointsHistoryRouteEntry(
                    repositoryBuilder: mapRepositoryBuilder,
                  );
                }
                final List<HobbiesFlightPointTransaction>? txs =
                    flightPointsTransactionsResolver?.call();
                return HobbiesFlightPointsHistoryScreen(
                  transactions: txs,
                  state: txs == null
                      ? HobbiesFlightPointsState.unavailable
                      : (txs.isEmpty
                            ? HobbiesFlightPointsState.empty
                            : HobbiesFlightPointsState.ready),
                );
              },
            ),
      ),
      GoRoute(
        path: HobbiesRoutes.xp,
        name: 'hobbies-xp',
        builder: (BuildContext context, GoRouterState state) =>
            _guardedHobbiesRoute(
              refreshListenable: effectiveRefresh,
              accessPolicy: accessPolicy,
              builder: (BuildContext ctx) {
                final HobbiesXpProfile? xp = xpProfileResolver?.call();
                return HobbiesXpOverviewScreen(
                  profile: xp,
                  screenState: xp == null
                      ? HobbiesXpScreenState.unavailable
                      : HobbiesXpScreenState.ready,
                  onViewHistoryTap: () => ctx.push(HobbiesRoutes.xpHistory),
                );
              },
            ),
      ),
      GoRoute(
        path: HobbiesRoutes.xpHistory,
        name: 'hobbies-xp-history',
        builder: (BuildContext context, GoRouterState state) =>
            _guardedHobbiesRoute(
              refreshListenable: effectiveRefresh,
              accessPolicy: accessPolicy,
              builder: (BuildContext ctx) {
                final List<HobbiesXpTransaction>? txs = xpTransactionsResolver
                    ?.call();
                return HobbiesXpHistoryScreen(
                  isAvailable: txs != null,
                  transactions: txs ?? const <HobbiesXpTransaction>[],
                  onBackTap: () =>
                      ctx.canPop() ? ctx.pop() : ctx.go(HobbiesRoutes.xp),
                );
              },
            ),
      ),
      GoRoute(
        path: HobbiesRoutes.diary,
        name: 'hobbies-diary',
        builder: (BuildContext context, GoRouterState state) =>
            _guardedHobbiesRoute(
              refreshListenable: effectiveRefresh,
              accessPolicy: accessPolicy,
              builder: (BuildContext ctx) {
                final List<HobbiesDiaryEntry>? entries = diaryEntriesResolver
                    ?.call();
                return HobbiesDiaryScreen(
                  screenState: entries == null
                      ? HobbiesDiaryScreenState.unavailable
                      : HobbiesDiaryScreenState.ready,
                  entries: entries ?? const <HobbiesDiaryEntry>[],
                );
              },
            ),
      ),
      GoRoute(
        path: HobbiesRoutes.notifications,
        name: 'hobbies-notifications',
        builder: (BuildContext context, GoRouterState state) =>
            _guardedHobbiesRoute(
              refreshListenable: effectiveRefresh,
              accessPolicy: accessPolicy,
              builder: (BuildContext ctx) {
                if (notificationRoutes != null) {
                  return Theme(
                    data: HobbiesTheme.lightTheme,
                    child: notificationRoutes.build(
                      ctx,
                      NotificationModule.hobbies,
                    ),
                  );
                }
                final List<HobbiesNotificationItem>? items =
                    notificationsResolver?.call();
                return HobbiesNotificationsScreen(
                  screenState: items == null
                      ? HobbiesNotificationsScreenState.unavailable
                      : HobbiesNotificationsScreenState.ready,
                  notifications: items ?? const <HobbiesNotificationItem>[],
                  onOpenRoute: (String route) {
                    if (route.startsWith('/hobbies/')) {
                      ctx.push(route);
                    }
                  },
                );
              },
            ),
      ),
      GoRoute(
        path: HobbiesRoutes.safety,
        name: 'hobbies-safety',
        builder: (BuildContext context, GoRouterState state) =>
            _guardedHobbiesRoute(
              refreshListenable: effectiveRefresh,
              accessPolicy: accessPolicy,
              builder: (ctx) => HobbiesSafetyScreen(
                onReviewPrivacy: () => SettingsNavigation.open(ctx),
              ),
            ),
      ),
      GoRoute(
        path: HobbiesRoutes.preferences,
        name: 'hobbies-preferences',
        builder: (BuildContext context, GoRouterState state) =>
            _guardedHobbiesRoute(
              refreshListenable: effectiveRefresh,
              accessPolicy: accessPolicy,
              builder: (BuildContext ctx) => HobbiesPreferencesRouteEntry(
                repositoryBuilder: communityRepositoryBuilder,
                onBack: () =>
                    ctx.canPop() ? ctx.pop() : ctx.go(HobbiesRoutes.profile),
              ),
            ),
      ),
      GoRoute(
        path: HobbiesRoutes.integrations,
        name: 'hobbies-integrations',
        builder: (BuildContext context, GoRouterState state) =>
            _guardedHobbiesRoute(
              refreshListenable: effectiveRefresh,
              accessPolicy: accessPolicy,
              builder: (ctx) => HobbiesSharedIntegrationsScreen(
                onContextPreferencesTap: () =>
                    ctx.push(HobbiesRoutes.recommendationPreferences),
                onReviewPrivacy: () => SettingsNavigation.open(ctx),
                onOpenSettings: () => SettingsNavigation.open(ctx),
              ),
            ),
      ),
      GoRoute(
        path: HobbiesRoutes.recommendationPreferences,
        name: 'hobbies-recommendation-preferences',
        builder: (context, state) => _guardedHobbiesRoute(
          refreshListenable: effectiveRefresh,
          accessPolicy: accessPolicy,
          builder: (ctx) => HobbiesRecommendationPreferencesScreen(
            onReviewPrivacy: () => SettingsNavigation.open(ctx),
            onBack: () => ctx.canPop() ? ctx.pop() : ctx.go(HobbiesRoutes.home),
          ),
        ),
      ),
      GoRoute(
        path: HobbiesRoutes.clubDiscussion,
        name: 'hobbies-club-discussion',
        builder: (BuildContext context, GoRouterState state) =>
            _guardedHobbiesRoute(
              refreshListenable: effectiveRefresh,
              accessPolicy: accessPolicy,
              builder: (BuildContext ctx) {
                final String clubId = (state.pathParameters['clubId'] ?? '')
                    .trim();
                final HobbiesClub? club = clubId.isEmpty
                    ? null
                    : clubDetailsResolver?.call(clubId);
                final bool isMember =
                    club != null &&
                    club.id == clubId &&
                    (club.membershipStatus?.isMemberOrOwner ?? false);
                return HobbiesClubDiscussionScreen(
                  clubId: clubId,
                  clubName: club?.name ?? 'Club Discussions',
                  isMemberAuthorized: isMember,
                  isBackendAvailable: false,
                );
              },
            ),
      ),
      GoRoute(
        path: HobbiesRoutes.clubReports,
        name: 'hobbies-club-reports',
        builder: (BuildContext context, GoRouterState state) =>
            _guardedHobbiesRoute(
              refreshListenable: effectiveRefresh,
              accessPolicy: accessPolicy,
              builder: (BuildContext ctx) {
                final String clubId = (state.pathParameters['clubId'] ?? '')
                    .trim();
                final HobbiesClub? club = clubId.isEmpty
                    ? null
                    : clubDetailsResolver?.call(clubId);
                final bool? explicitAuthority = clubId.isEmpty
                    ? null
                    : clubManagementAuthorityResolver?.call(clubId);
                final bool canModerate =
                    HobbiesClubManagementScreen.isTrustedManagementAuthorized(
                      club: club,
                      canManageClub: explicitAuthority,
                      expectedClubId: clubId,
                    );
                return HobbiesClubReportsScreen(
                  clubId: clubId,
                  isModeratorAuthorized: canModerate,
                  isBackendAvailable: false,
                );
              },
            ),
      ),
    ],
  );
}

Widget _guardedHobbiesRoute({
  required Listenable? refreshListenable,
  required HobbiesAccessPolicy accessPolicy,
  required WidgetBuilder builder,
}) {
  return _ReactiveHobbiesRouteBoundary(
    refreshListenable: refreshListenable,
    accessPolicy: accessPolicy,
    unauthenticatedFallback: (_) =>
        _HobbiesAccessDeniedScreen(accessPolicy: accessPolicy),
    builder: builder,
  );
}

Set<HobbiesNavTab> _availableHobbiesNavTabs(ModuleChatLifecycle? chatPreview) {
  return <HobbiesNavTab>{
    HobbiesNavTab.home,
    HobbiesNavTab.explore,
    HobbiesNavTab.clubs,
    if (chatPreview != null &&
        chatPreview.moduleType == AndrilModuleType.hobbies &&
        chatPreview.isActive)
      HobbiesNavTab.chat,
    HobbiesNavTab.profile,
  };
}

void _handleHobbiesNavTabSelected(
  BuildContext context,
  HobbiesNavTab tab, {
  required HobbiesNavTab? currentTab,
  required ModuleChatLifecycle? chatPreview,
}) {
  if (tab == currentTab) return;
  if (tab == HobbiesNavTab.home) {
    context.go(HobbiesRoutes.home);
  } else if (tab == HobbiesNavTab.explore) {
    context.go(HobbiesRoutes.peopleDiscovery);
  } else if (tab == HobbiesNavTab.clubs) {
    context.go(HobbiesRoutes.clubs);
  } else if (tab == HobbiesNavTab.chat &&
      chatPreview != null &&
      chatPreview.moduleType == AndrilModuleType.hobbies &&
      chatPreview.isActive) {
    context.push(HobbiesRoutes.chat);
  } else if (tab == HobbiesNavTab.profile) {
    context.go(HobbiesRoutes.profile);
  }
}

/// Explicit preview only. Extras cannot provide identity or authority.
Widget _hobbiesChatEntry(
  BuildContext context,
  ModuleChatLifecycle? scope, {
  String? conversationId,
  AndrilApiClient? api,
  SessionController? session,
  String? ownProfileId,
  HobbiesAccessPolicy? accessPolicy,
}) {
  if (conversationId != null &&
      api != null &&
      session != null &&
      session.backendSession != null &&
      ownProfileId != null &&
      ownProfileId.trim().isNotEmpty) {
    final owner = session.backendSession!;
    String? canonicalId;
    try {
      canonicalId = canonicalChatId(conversationId);
    } catch (_) {
      canonicalId = null;
    }
    if (canonicalId != null) {
      return GroupChatRouteFactory.verifiedConversation(
        api: api,
        owner: owner,
        module: AndrilModuleType.hobbies,
        ownProfileId: ownProfileId,
        conversationId: canonicalId,
        groupId: canonicalId,
        title: 'Hobbies Chat',
        authorizationChanges: session,
        isAuthorized: () =>
            session.backendSession == owner &&
            (accessPolicy?.isAuthenticated ?? true) &&
            (accessPolicy?.isHobbiesActivated ?? true),
        realtimeClientBuilder: () =>
            GroupChatRouteFactory.realtimeClientForVerifiedConversation(
          apiOrigin: api.apiOrigin,
          session: session,
          owner: owner,
          boundModule: AndrilModuleType.hobbies.name,
          trustedSecurityContext:
              api.trustedSecurityContext as SecurityContext?,
        ),
      );
    }
  }
  if (scope == null || scope.moduleType != AndrilModuleType.hobbies) {
    return AndrilHobbiesScaffold(
      title: 'Hobbies Chat',
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Hobbies chat integration unavailable.'),
            TextButton(
              onPressed: () => context.go(HobbiesRoutes.home),
              child: const Text('Back to Hobbies'),
            ),
          ],
        ),
      ),
    );
  }
  final ticket = scope.generation;
  if (conversationId == null) {
    var opening = false;
    return ModuleChatScope(
      lifecycle: scope,
      child: AndrilChatsListScreen(
        moduleConfig: AndrilModuleConfig.hobbies,
        onBackPressed: () => context.go(HobbiesRoutes.home),
        onNotificationsTap: () => context.push(HobbiesRoutes.notifications),
        bottomNavigationBar: HobbiesBottomNavBar(
          currentTab: HobbiesNavTab.chat,
          availableTabs: _availableHobbiesNavTabs(scope),
          onTabSelected: (tab) => _handleHobbiesNavTabSelected(
            context,
            tab,
            currentTab: HobbiesNavTab.chat,
            chatPreview: scope,
          ),
        ),
        onOpenConversation: (item) {
          if (opening ||
              !context.mounted ||
              !scope.isCurrent(ticket) ||
              !scope.canOpen(item.id) ||
              !(ModalRoute.of(context)?.isCurrent ?? false))
            return;
          opening = true;
          context.go('${HobbiesRoutes.chat}/${Uri.encodeComponent(item.id)}');
        },
      ),
    );
  }
  final result = ChatEntryHandoffAdapter().handleConversationEntry(
    ConversationEntryRequest.forModule(
      moduleType: AndrilModuleType.hobbies,
      conversationId: conversationId,
      isAuthorized: scope.canOpen(conversationId),
    ),
  );
  if (!result.isSuccess) {
    return AndrilHobbiesScaffold(
      title: 'Hobbies Chat',
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Conversation unavailable.'),
            TextButton(
              onPressed: () => context.go(HobbiesRoutes.chat),
              child: const Text('Back to chats'),
            ),
          ],
        ),
      ),
    );
  }
  return ModuleChatScope(
    lifecycle: scope,
    child: AndrilChatScreen(
      moduleConfig: AndrilModuleConfig.hobbies,
      partner: result.partner,
      conversationId: conversationId,
      onBackPressed: () => context.go(HobbiesRoutes.chat),
    ),
  );
}

/// Handles access-boundary redirection for all Hobbies module routes.
String? _handleHobbiesRedirect(
  BuildContext context,
  GoRouterState state,
  HobbiesAccessPolicy policy,
) {
  final String location = state.uri.path;
  final bool isWelcome = location == HobbiesRoutes.welcome;
  final bool isDenied = location == HobbiesRoutes.accessDenied;

  // Public/unrestricted routes within Hobbies
  if (isWelcome || isDenied) {
    return null;
  }

  // Handle protected /hobbies/... routes
  if (location.startsWith('/hobbies')) {
    if (!policy.isAuthenticated) {
      // Unauthenticated access fails closed to Welcome screen
      return HobbiesRoutes.welcome;
    }
    if (!policy.isHobbiesActivated) {
      // Authenticated but non-activated access is directed to Access Denied
      return HobbiesRoutes.accessDenied;
    }
    return null;
  }

  // Module isolation: non-hobbies routes fail closed to hobbies welcome
  return HobbiesRoutes.welcome;
}

/// Route-level entry managing ViewModel lifecycle and fallback rendering.
class _HobbiesGalleryRouteEntry extends StatefulWidget {
  final HobbiesGalleryViewModel Function()? viewModelBuilder;
  final HttpHobbiesGalleryDataSource Function()? dataSourceBuilder;

  const _HobbiesGalleryRouteEntry({
    this.viewModelBuilder,
    this.dataSourceBuilder,
  });

  @override
  State<_HobbiesGalleryRouteEntry> createState() =>
      _HobbiesGalleryRouteEntryState();
}

class _HobbiesGalleryRouteEntryState extends State<_HobbiesGalleryRouteEntry> {
  HobbiesGalleryViewModel? _routeOwnedViewModel;

  @override
  void initState() {
    super.initState();
    if (widget.dataSourceBuilder == null && widget.viewModelBuilder != null) {
      _routeOwnedViewModel = widget.viewModelBuilder!();
    }
  }

  @override
  void dispose() {
    _routeOwnedViewModel?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.dataSourceBuilder != null) {
      return HobbiesGalleryOwnerRouteEntry(
        sourceBuilder: widget.dataSourceBuilder!,
      );
    }
    final HobbiesGalleryViewModel? vm = _routeOwnedViewModel;

    if (vm == null) {
      return const _HobbiesGalleryPendingScreen();
    }

    return HobbiesGalleryBinding(viewModel: vm, autoLoad: true);
  }
}

/// Provisional route-integration UI: Access denied screen when Hobbies is not activated.
class _HobbiesAccessDeniedScreen extends StatelessWidget {
  const _HobbiesAccessDeniedScreen({required this.accessPolicy});

  final HobbiesAccessPolicy accessPolicy;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: HobbiesColors.background,
      body: AndrilAccessDeniedView(
        moduleName: 'Hobbies',
        state: accessPolicy.isAuthenticated && !accessPolicy.isHobbiesActivated
            ? AndrilAccessState.setupRequired
            : AndrilAccessState.denied,
        accentColor: HobbiesColors.primary,
        onReturn: () => context.go(HobbiesRoutes.welcome),
        onSwitchModule: accessPolicy.isAuthenticated
            ? () => SettingsNavigation.open(context)
            : null,
      ),
    );
  }
}

/// Provisional route-integration UI: Fail-closed fallback screen when data service is unconnected.
class _HobbiesGalleryPendingScreen extends StatelessWidget {
  const _HobbiesGalleryPendingScreen();

  @override
  Widget build(BuildContext context) {
    return AndrilHobbiesScaffold(
      title: 'Photo Gallery',
      showWave: true,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Icon(
                Icons.cloud_off_rounded,
                size: 56.0,
                color: HobbiesTheme.textSecondary,
              ),
              const SizedBox(height: 16.0),
              Text(
                'Gallery Integration Pending',
                textAlign: TextAlign.center,
                style: HobbiesTypography.screenTitle.copyWith(
                  color: HobbiesTheme.textDark,
                ),
              ),
              const SizedBox(height: 8.0),
              Text(
                'The Hobbies Photo Gallery data service has not yet been connected to backend storage.',
                textAlign: TextAlign.center,
                style: HobbiesTypography.secondaryText.copyWith(
                  color: HobbiesTheme.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Narrow reactive boundary for Club Details and Management routes so
/// notifications on [refreshListenable] immediately re-evaluate trusted
/// resolvers without requiring full router navigation replacement.
class _ReactiveHobbiesRouteBoundary extends StatelessWidget {
  final Listenable? refreshListenable;
  final HobbiesAccessPolicy accessPolicy;
  final WidgetBuilder builder;
  final WidgetBuilder unauthenticatedFallback;

  const _ReactiveHobbiesRouteBoundary({
    required this.refreshListenable,
    required this.accessPolicy,
    required this.builder,
    required this.unauthenticatedFallback,
  });

  @override
  Widget build(BuildContext context) {
    Widget buildGuarded(BuildContext innerContext) {
      if (!accessPolicy.isAuthenticated || !accessPolicy.isHobbiesActivated) {
        return unauthenticatedFallback(innerContext);
      }
      return builder(innerContext);
    }

    final Listenable? listenable = refreshListenable;
    if (listenable == null) {
      return buildGuarded(context);
    }
    return ListenableBuilder(
      listenable: listenable,
      builder: (BuildContext innerContext, Widget? child) =>
          buildGuarded(innerContext),
    );
  }
}
