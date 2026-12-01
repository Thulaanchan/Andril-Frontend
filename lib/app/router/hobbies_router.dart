import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/common/chat/domain/module_config.dart';
import '../../features/common/chat/presentation/lifecycle/module_chat_lifecycle.dart';
import '../../features/common/chat/presentation/navigation/chat_entry_handoff.dart';
import '../../features/common/chat/presentation/screens/andril_chat_screen.dart';
import '../../features/common/chat/presentation/screens/andril_chats_list_screen.dart';

import '../../features/hobbies/clubs/domain/entities/hobbies_club.dart';
import '../../features/hobbies/clubs/domain/entities/hobbies_club_creation_policy.dart';
import '../../features/hobbies/clubs/domain/entities/hobbies_club_join_request_preview.dart';
import '../../features/hobbies/clubs/domain/entities/hobbies_club_member_preview.dart';
import '../../features/hobbies/clubs/presentation/screens/hobbies_club_create_screen.dart';
import '../../features/hobbies/clubs/presentation/screens/hobbies_club_details_screen.dart';
import '../../features/hobbies/clubs/presentation/screens/hobbies_club_management_screen.dart';
import '../../features/hobbies/clubs/presentation/screens/hobbies_clubs_discovery_screen.dart';
import '../../features/hobbies/connections/presentation/screens/hobbies_connections_screen.dart';
import '../../features/hobbies/discovery/presentation/screens/hobbies_people_discovery_screen.dart';
import '../../features/hobbies/gallery/presentation/viewmodels/hobbies_gallery_viewmodel.dart';
import '../../features/hobbies/gallery/presentation/widgets/hobbies_gallery_binding.dart';
import '../../features/hobbies/home/screens/hobbies_home_screen.dart';
import '../../features/hobbies/presentation/widgets/andril_hobbies_scaffold.dart';
import '../../features/hobbies/presentation/widgets/hobbies_bottom_nav_bar.dart';
import '../../features/hobbies/profile/domain/entities/hobbies_profile.dart';
import '../../features/hobbies/profile/screens/hobbies_profile_screen.dart';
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
  static const String home = '/hobbies/home';
  static const String gallery = '/hobbies/gallery';
  static const String peopleDiscovery = '/hobbies/people';
  static const String chat = '/hobbies/chat';
  static const String connections = '/hobbies/connections';
  static const String clubs = '/hobbies/clubs';
  static const String clubCreate = '/hobbies/clubs/create';
  static const String clubDetails = '/hobbies/clubs/:clubId';
  static const String clubManage = '/hobbies/clubs/:clubId/manage';
  static const String profile = '/hobbies/profile';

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
  String initialLocation = HobbiesRoutes.home,
  List<NavigatorObserver>? observers,
  Listenable? refreshListenable,
  ModuleChatLifecycle? chatPreview,
}) {
  final Listenable? effectiveRefresh = refreshListenable ??
      (accessPolicy is Listenable ? accessPolicy as Listenable : null);

  return GoRouter(
    initialLocation: initialLocation,
    observers: observers,
    refreshListenable: chatPreview == null
        ? effectiveRefresh
        : Listenable.merge([effectiveRefresh, chatPreview]),
    redirect: (BuildContext context, GoRouterState state) =>
        _handleHobbiesRedirect(context, state, accessPolicy),
    routes: <RouteBase>[
      GoRoute(
        path: HobbiesRoutes.welcome,
        name: 'hobbies-welcome',
        builder: (BuildContext context, GoRouterState state) =>
            _HobbiesWelcomeScreen(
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
            const _HobbiesAccessDeniedScreen(),
      ),
      GoRoute(
        path: HobbiesRoutes.home,
        name: 'hobbies-home',
        builder: (BuildContext context, GoRouterState state) =>
            HobbiesHomeScreen(
          onGalleryTap: () => context.push(HobbiesRoutes.gallery),
          onExploreTap: () => context.go(HobbiesRoutes.peopleDiscovery),
          onSeeAllRecommendationsTap: () =>
              context.go(HobbiesRoutes.peopleDiscovery),
          onConnectionsTap: () => context.go(HobbiesRoutes.connections),
          onNavTabSelected: (HobbiesNavTab tab) {
            if (tab == HobbiesNavTab.explore) {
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
          },
          availableNavTabs: <HobbiesNavTab>{
            HobbiesNavTab.home,
            HobbiesNavTab.explore,
            HobbiesNavTab.clubs,
            if (chatPreview != null &&
                chatPreview.moduleType == AndrilModuleType.hobbies &&
                chatPreview.isActive)
              HobbiesNavTab.chat,
            HobbiesNavTab.profile,
          },
        ),
      ),
      GoRoute(
        path: HobbiesRoutes.peopleDiscovery,
        name: 'hobbies-people-discovery',
        builder: (BuildContext context, GoRouterState state) =>
            HobbiesPeopleDiscoveryScreen(
          onBackTap: () => context.go(HobbiesRoutes.home),
          onConnectionsTap: () => context.go(HobbiesRoutes.connections),
          onTabSelected: (HobbiesNavTab tab) {
            if (tab == HobbiesNavTab.home) {
              context.go(HobbiesRoutes.home);
            } else if (tab == HobbiesNavTab.clubs) {
              context.go(HobbiesRoutes.clubs);
            } else if (tab == HobbiesNavTab.profile) {
              context.go(HobbiesRoutes.profile);
            }
          },
          availableNavTabs: const <HobbiesNavTab>{
            HobbiesNavTab.home,
            HobbiesNavTab.explore,
            HobbiesNavTab.clubs,
            HobbiesNavTab.profile,
          },
        ),
      ),
      GoRoute(
        path: HobbiesRoutes.connections,
        name: 'hobbies-connections',
        builder: (BuildContext context, GoRouterState state) =>
            HobbiesConnectionsScreen(
          onBackTap: () => context.go(HobbiesRoutes.home),
          onTabSelected: (HobbiesNavTab tab) {
            if (tab == HobbiesNavTab.explore) {
              context.go(HobbiesRoutes.peopleDiscovery);
            } else if (tab == HobbiesNavTab.home) {
              context.go(HobbiesRoutes.home);
            } else if (tab == HobbiesNavTab.clubs) {
              context.go(HobbiesRoutes.clubs);
            } else if (tab == HobbiesNavTab.profile) {
              context.go(HobbiesRoutes.profile);
            }
          },
          availableNavTabs: const <HobbiesNavTab>{
            HobbiesNavTab.home,
            HobbiesNavTab.explore,
            HobbiesNavTab.clubs,
            HobbiesNavTab.profile,
          },
        ),
      ),
      GoRoute(
        path: HobbiesRoutes.clubs,
        name: 'hobbies-clubs',
        builder: (BuildContext context, GoRouterState state) {
          final HobbiesClubCreationQuota? quota =
              clubCreationQuotaResolver?.call();
          final bool canCreate =
              quota != null && quota.isCreationAuthorized;

          return HobbiesClubsDiscoveryScreen(
            onBackTap: () => context.go(HobbiesRoutes.home),
            onCreateClubTap:
                canCreate ? () => context.push(HobbiesRoutes.clubCreate) : null,
            onClubTap: (String clubId) =>
                context.push(HobbiesRoutes.clubDetailsLocation(clubId)),
            onTabSelected: (HobbiesNavTab tab) {
              if (tab == HobbiesNavTab.home) {
                context.go(HobbiesRoutes.home);
              } else if (tab == HobbiesNavTab.explore) {
                context.go(HobbiesRoutes.peopleDiscovery);
              } else if (tab == HobbiesNavTab.profile) {
                context.go(HobbiesRoutes.profile);
              }
            },
            currentTab: HobbiesNavTab.clubs,
            availableNavTabs: const <HobbiesNavTab>{
              HobbiesNavTab.home,
              HobbiesNavTab.explore,
              HobbiesNavTab.clubs,
              HobbiesNavTab.profile,
            },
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
          final HobbiesClubCreationQuota? quota =
              clubCreationQuotaResolver?.call();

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
              final HobbiesClub? resolvedClub =
                  clubId.isEmpty ? null : clubDetailsResolver?.call(clubId);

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
              final HobbiesClub? resolvedClub =
                  clubId.isEmpty ? null : clubDetailsResolver?.call(clubId);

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

              final bool isClosed = resolvedClub != null &&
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
                          (resolvedClub.membershipStatus?.isMemberOrOwner ??
                              false)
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

              void handleProfileTabSelected(HobbiesNavTab tab) {
                if (tab == HobbiesNavTab.home) {
                  ctx.go(HobbiesRoutes.home);
                } else if (tab == HobbiesNavTab.explore) {
                  ctx.go(HobbiesRoutes.peopleDiscovery);
                } else if (tab == HobbiesNavTab.clubs) {
                  ctx.go(HobbiesRoutes.clubs);
                }
              }

              final HobbiesProfile? resolvedProfile =
                  hobbiesProfileResolver?.call();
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
                  availableNavTabs: const <HobbiesNavTab>{
                    HobbiesNavTab.home,
                    HobbiesNavTab.explore,
                    HobbiesNavTab.clubs,
                    HobbiesNavTab.profile,
                  },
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
              final bool isGalleryAccessDenied = !isGalleryUnavailable &&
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
                onEditPreferencesTap: onEditHobbiesPreferencesTap,
                onGalleryTap: (!isGalleryUnavailable && !isGalleryAccessDenied)
                    ? () => ctx.push(HobbiesRoutes.gallery)
                    : null,
                onClubsTap: () => ctx.go(HobbiesRoutes.clubs),
                onConnectionsTap: () => ctx.go(HobbiesRoutes.connections),
                onTabSelected: handleProfileTabSelected,
                currentNavTab: HobbiesNavTab.profile,
                availableNavTabs: const <HobbiesNavTab>{
                  HobbiesNavTab.home,
                  HobbiesNavTab.explore,
                  HobbiesNavTab.clubs,
                  HobbiesNavTab.profile,
                },
              );
            },
          );
        },
      ),
    ],
  );
}

/// Explicit preview only. Extras cannot provide identity or authority.
Widget _hobbiesChatEntry(
  BuildContext context,
  ModuleChatLifecycle? scope, {
  String? conversationId,
}) {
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
        onOpenConversation: (item) {
          if (opening ||
              !context.mounted ||
              !scope.isCurrent(ticket) ||
              !scope.canOpen(item.id) ||
              !(ModalRoute.of(context)?.isCurrent ?? false)) return;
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

  const _HobbiesGalleryRouteEntry({
    this.viewModelBuilder,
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
    if (widget.viewModelBuilder != null) {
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
    final HobbiesGalleryViewModel? vm = _routeOwnedViewModel;

    if (vm == null) {
      return const _HobbiesGalleryPendingScreen();
    }

    return HobbiesGalleryBinding(
      viewModel: vm,
      autoLoad: true,
    );
  }
}

/// Provisional route-integration UI: Welcome / landing screen for the Hobbies module.
class _HobbiesWelcomeScreen extends StatelessWidget {
  final VoidCallback onContinue;

  const _HobbiesWelcomeScreen({
    required this.onContinue,
  });

  @override
  Widget build(BuildContext context) {
    return AndrilHobbiesScaffold(
      title: 'Welcome to Hobbies',
      showWave: true,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Icon(
                Icons.palette_outlined,
                size: 64.0,
                color: HobbiesColors.primary,
              ),
              const SizedBox(height: 16.0),
              Text(
                'Explore Hobbies & Creative Media',
                textAlign: TextAlign.center,
                style: HobbiesTypography.screenTitle.copyWith(
                  color: HobbiesTheme.textDark,
                ),
              ),
              const SizedBox(height: 8.0),
              Text(
                'Explore your interests and share your hobby moments.',
                textAlign: TextAlign.center,
                style: HobbiesTypography.secondaryText.copyWith(
                  color: HobbiesTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 24.0),
              FilledButton(
                key: const Key('hobbies_welcome_continue_button'),
                onPressed: onContinue,
                style: FilledButton.styleFrom(
                  backgroundColor: HobbiesColors.primary,
                  foregroundColor: HobbiesTheme.textDark,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32.0,
                    vertical: 14.0,
                  ),
                ),
                child: const Text('Enter Hobbies'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Provisional route-integration UI: Access denied screen when Hobbies is not activated.
class _HobbiesAccessDeniedScreen extends StatelessWidget {
  const _HobbiesAccessDeniedScreen();

  @override
  Widget build(BuildContext context) {
    return AndrilHobbiesScaffold(
      title: 'Access Restricted',
      showWave: true,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Icon(
                Icons.lock_outline_rounded,
                size: 64.0,
                color: HobbiesTheme.errorColor,
              ),
              const SizedBox(height: 16.0),
              Text(
                'Hobbies Profile Inactive',
                textAlign: TextAlign.center,
                style: HobbiesTypography.screenTitle.copyWith(
                  color: HobbiesTheme.textDark,
                ),
              ),
              const SizedBox(height: 8.0),
              Text(
                'Access to Hobbies features requires an active Hobbies profile and verified account.',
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
