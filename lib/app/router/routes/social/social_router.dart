import '../../../../features/social/zones/group_contracts/live_social_zone_repository.dart';
import '../../../../features/social/zones/presentation/live_social_zone_screens.dart';
import '../../../../core/network/api_client/andril_api_client.dart';
import '../../../../features/social/interests_preferences/presentation/social_discovery_languages_host.dart';
import 'package:flutter/material.dart';

import '../../../../core/widgets/feedback/andril_access_denied_view.dart';
import '../../../../shared_core/settings/navigation/settings_navigation.dart';
import '../../../themes/social/social_theme.dart';

import '../../../../features/social/discovery/domain/social_candidate.dart';
import '../../../../features/social/discovery/presentation/live_social_member_profile.dart';
import '../../../../features/social/likes_matches/data/social_relationship_repository.dart';
import '../../../../features/social/likes_matches/domain/authorization/social_access_boundary.dart';
import '../../../../features/social/discovery/presentation/social_location_screen.dart';
import '../../../../features/social/discovery/presentation/social_discovery_screen.dart';
import '../../../../features/social/discovery/presentation/social_discovery_viewmodel.dart';
import '../../../../features/social/discovery/presentation/social_member_photo_gallery_screen.dart';
import '../../../../features/social/discovery/presentation/social_member_profile_screen.dart';
import '../../../../features/social/discovery/presentation/social_photo_viewer_screen.dart';
import '../../../../features/social/discovery/presentation/social_saved_profiles_screen.dart';
import '../../../../features/social/discovery/presentation/social_search_screen.dart';
import '../../../../features/social/discovery/presentation/social_search_viewmodel.dart';
import '../../../../features/social/home/screens/social_shell_screen.dart';
import '../../../../features/common/notifications/domain/notification_request_context.dart';
import '../../../../features/common/notifications/data/repositories/notifications_http_repository.dart';
import '../../../../features/common/notifications/presentation/screens/notifications_route_factory.dart';
import '../../../../features/common/notifications/presentation/screens/notifications_unavailable_screen.dart';
import '../../../../features/common/chat/presentation/navigation/group_chat_route_factory.dart';
import '../../../../features/common/chat/presentation/screens/verified_social_text_chat_screen.dart';
import '../../../../features/common/live_streaming/presentation/live_streaming_screen.dart';
import '../../../../features/common/safety_reporting/presentation/safety_report_screen.dart';
import '../../../../features/social/safety/presentation/social_safety_report_host.dart';
import '../../../../features/common/chat/domain/contracts/chat_contract.dart';
import '../../../../features/common/chat/domain/module_config.dart';
import '../../../themes/social/social_prototype_theme.dart';
import '../../../../features/social/interests_preferences/presentation/social_preferences_screen.dart';
import '../../../../features/social/interests_preferences/presentation/social_interest_selections_editor.dart';
import '../../../../features/social/interests_preferences/presentation/social_preferences_viewmodel.dart';
import '../../../../features/social/likes_matches/domain/social_relationship.dart';
import '../../../../features/social/likes_matches/presentation/social_connections_screen.dart';
import '../../../../features/social/likes_matches/presentation/social_match_history_screen.dart';
import '../../../../features/social/likes_matches/presentation/social_mutual_match_screen.dart';
import '../../../../features/social/likes_matches/presentation/social_received_likes_screen.dart';
import '../../../../features/social/likes_matches/presentation/social_relationship_viewmodel.dart';
import '../../../../features/social/likes_matches/presentation/social_sent_likes_screen.dart';
import '../../../../features/social/likes_matches/presentation/social_unmatched_screen.dart';
import '../../../../features/social/personality/presentation/screens/personality_answers_screen.dart';
import '../../../../features/social/personality/presentation/screens/personality_recorded_answers_screen.dart';
import '../../../../features/social/personality/presentation/screens/personality_intro_screen.dart';
import '../../../../features/social/personality/presentation/screens/personality_questionnaire_screen.dart';
import '../../../../features/social/personality/presentation/screens/personality_review_screen.dart';
import '../../../../features/social/personality/presentation/viewmodels/personality_questionnaire_viewmodel.dart';
import '../../../../features/social/profile/screens/create_social_profile_screen.dart';
import '../../../../features/social/profile/screens/social_edit_profile_screen.dart';
import '../../../../features/social/profile/screens/social_my_profile_screen.dart';
import '../../../../features/social/profile/viewmodels/social_profile_management_viewmodel.dart';
import '../../../../features/social/profile/viewmodels/social_profile_viewmodel.dart';
import '../../../../features/social/smart_matching/presentation/social_smart_matching_screen.dart';
import '../../../../features/social/smart_matching/presentation/social_personality_evidence_screen.dart';
import '../../../../features/social/zones/group_contracts/social_zone.dart';
import '../../../../features/social/zones/group_contracts/social_zone_management.dart';
import '../../../../features/social/zones/presentation/social_create_zone_screen.dart';
import '../../../../features/social/zones/presentation/social_my_zones_screen.dart';
import '../../../../features/social/zones/presentation/social_zone_details_screen.dart';
import '../../../../features/social/zones/presentation/social_zone_discovery_screen.dart';
import '../../../../features/social/zones/presentation/social_zone_management_screen.dart';
import '../../../../features/social/zones/presentation/social_zone_members_screen.dart';
import '../../../../features/social/zones/presentation/social_zone_moderation_screen.dart';
import '../../../../features/social/zones/presentation/social_zones_screen.dart';
import '../../../../features/social/zones/presentation/social_zone_read_screen.dart';
import '../../../../features/social/zones/presentation/social_zone_configuration_screen.dart';
import '../../../dependencies/registrations/social/social_dependencies.dart';
import 'social_routes.dart';

/// Presentation screen displayed when Social module access is restricted.
class SocialAccessDeniedScreen extends StatelessWidget {
  final String? message;
  final VoidCallback? onReturn;
  final AndrilAccessState state;

  const SocialAccessDeniedScreen({
    super.key,
    this.message,
    this.onReturn,
    this.state = AndrilAccessState.denied,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AndrilSocialColors.cream,
      body: AndrilAccessDeniedView(
        moduleName: 'Social',
        state: state,
        accentColor: AndrilSocialColors.royalPurple,
        explanation: message,
        onReturn:
            onReturn ??
            (Navigator.of(context).canPop()
                ? () => Navigator.of(context).maybePop()
                : null),
        onSwitchModule: () => SettingsNavigation.open(context),
      ),
    );
  }
}

/// Scoped route generator and access controller for the Social module.
///
/// Follows M5 Router Governance (Tasks 147–148):
/// - Resolves approved Social routes safely to actual implemented screens.
/// - Validates caller authentication and authoritative adult opt-in evidence.
/// - Fails closed: unapproved or unguarded access redirects to [SocialAccessDeniedScreen].
/// - Validates required route arguments and prevents cross-module data leakage.
class SocialRouter {
  final SocialDependenciesScope scope;
  final ValueChanged<String>? onChatHandoff;

  /// M4-owned production route accepting an authorized conversation ID.
  final ValueChanged<String>? onVerifiedConversation;
  final ValueChanged<SocialRelationship>? onMutualMatchSendMessage;
  final ValueChanged<int>? onChatDestinationSelected;
  final ValueChanged<int> Function(BuildContext)? chatDestinationHandlerBuilder;
  final ValueChanged<SocialRelationship> Function(BuildContext)?
  mutualMatchHandlerBuilder;
  final ValueChanged<String> Function(BuildContext)?
  connectionsChatHandlerBuilder;
  final NotificationsRouteFactory? notifications;
  final String? Function()? datingProfileId;
  final bool Function(String zoneId)? liveViewerAuthority;
  final Future<bool> Function(SafetyReportDraft)? onSubmitMemberReport;

  const SocialRouter({
    required this.scope,
    this.onChatHandoff,
    this.onVerifiedConversation,
    this.onMutualMatchSendMessage,
    this.onChatDestinationSelected,
    this.chatDestinationHandlerBuilder,
    this.mutualMatchHandlerBuilder,
    this.connectionsChatHandlerBuilder,
    this.notifications,
    this.datingProfileId,
    this.liveViewerAuthority,
    this.onSubmitMemberReport,
  });

  Widget _buildPreferencesScreen() {
    final interests = scope.createInterestSelectionsRepository();
    if (interests != null) {
      return SocialInterestSelectionsEditor(
        repository: interests,
        onOpenMatchingPreferences: (context) {
          if (!interests.isCurrent) return;
          Navigator.of(context).pushNamed(SocialRoutes.discoveryFilters);
        },
        authorizationChanges: Listenable.merge([
          scope.sessionController,
          scope.notificationAuthorizationChanges,
        ]),
      );
    }
    return Builder(
      builder: (context) {
        final vm = scope.preferencesViewModel;
        return FutureBuilder<void>(
          future: vm.loadPreferences(),
          builder: (context, snapshot) {
            if (!scope.isSocialAuthorized) {
              return const SocialAccessDeniedScreen();
            }
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                backgroundColor: AndrilSocialColors.cream,
                body: SafeArea(
                  child: Center(child: CircularProgressIndicator()),
                ),
              );
            }
            final loaded =
                vm.status == SocialPreferencesStatus.ready ||
                vm.status == SocialPreferencesStatus.success;
            final hasApi = scope.notificationApiClient != null;
            return SocialPreferencesScreen(
              initialPreferences: loaded ? vm.preferences : null,
              initialErrorMessage: !loaded
                  ? 'Preferences could not be loaded. Saving is unavailable right now.'
                  : (hasApi
                        ? null
                        : 'Saving Social preferences is unavailable until the service is connected.'),
              onBack: () => Navigator.of(context).maybePop(),
              onSave: hasApi
                  ? (updated) => vm.savePreferences(updated)
                  : (_) async => false,
              onContinue: (_) => Navigator.of(context).maybePop(),
            );
          },
        );
      },
    );
  }

  /// Generates a [Route] for the given [RouteSettings].
  Route<dynamic> onGenerateRoute(RouteSettings settings) {
    final path = settings.name ?? '';

    // Route boundary check: enforce Social module path isolation
    if (!SocialRouteRegistry.isSocialPath(path) ||
        !SocialRouteRegistry.isApproved(path)) {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const SocialAccessDeniedScreen(
          message: 'Requested route is not an approved Social destination.',
        ),
      );
    }

    // Access authorization check: fail closed if guarded and unauthorized
    if (SocialRouteRegistry.isGuarded(path) && !scope.isSocialAuthorized) {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => SocialAccessDeniedScreen(state: _socialAccessState),
      );
    }

    // Argument validation
    if (!SocialRouteRegistry.validateArguments(path, settings.arguments)) {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const SocialAccessDeniedScreen(
          message: 'Invalid arguments provided for destination route.',
        ),
      );
    }

    final args = settings.arguments;

    final Widget screen = switch (path) {
      SocialRoutes.home => Builder(
        builder: (context) => SocialShellScreen(
          scope: scope,
          onChatHandoff: onChatHandoff,
          loadUnreadIndicator: _readUnreadIndicator,
          openNotificationInbox: () => Navigator.of(context).push<void>(
            MaterialPageRoute<void>(builder: buildNotificationInbox),
          ),
          onChatDestinationSelected:
              chatDestinationHandlerBuilder?.call(context) ??
              onChatDestinationSelected,
        ),
      ),
      SocialRoutes.accessDenied => SocialAccessDeniedScreen(
        message: args is String ? args : null,
        state: _socialAccessState,
      ),
      SocialRoutes.discovery => Builder(
        builder: (context) => SocialDiscoveryScreen(
          viewModel: args is SocialDiscoveryViewModel
              ? args
              : scope.createDiscoveryViewModel(),
          onViewProfileDetails: (candidate) => Navigator.of(
            context,
          ).pushNamed(SocialRoutes.memberProfile, arguments: candidate),
          onOpenFilters: () =>
              Navigator.of(context).pushNamed(SocialRoutes.discoveryFilters),
        ),
      ),
      SocialRoutes.memberProfile
          when args is SocialCandidate && scope.socialApi != null =>
        Builder(
          builder: (context) {
            final session = scope.sessionController;
            final owner = session?.backendSession;
            final evidence = scope.accessEvidence;
            return LiveSocialMemberProfile(
              candidate: args,
              repository: SocialRelationshipRepository(
                isBackendActivated: true,
                api: scope.notificationApiClient,
                sessionController: session,
                isAuthorized: () =>
                    !scope.isDisposed &&
                    scope.accessEvidence == evidence &&
                    session?.backendSession == owner &&
                    scope.isSocialAuthorized,
              ),
              onChanged: scope.createDiscoveryViewModel().refresh,
            );
          },
        ),
      SocialRoutes.memberProfile =>
        args is SocialCandidate
            ? Builder(
                builder: (context) => SocialMemberProfileScreen(
                  candidate: args,
                  onOpenGallery: args.photoUrls.isEmpty
                      ? null
                      : () => Navigator.of(
                          context,
                        ).pushNamed(SocialRoutes.memberPhotos, arguments: args),
                  onPhotoTap: args.photoUrls.isEmpty
                      ? null
                      : (index) => Navigator.of(context).pushNamed(
                          SocialRoutes.photoViewer,
                          arguments: {
                            'name': args.displayName,
                            'photos': args.photoUrls,
                            'index': index,
                          },
                        ),
                  onReport: args.id.trim().isEmpty
                      ? null
                      : () => Navigator.of(
                          context,
                        ).pushNamed(SocialRoutes.reportMember, arguments: args),
                  onBlock:
                      args.id.trim().isEmpty ||
                          scope.createSocialSafetyRepository() == null
                      ? null
                      : () => Navigator.of(
                          context,
                        ).pushNamed(SocialRoutes.reportMember, arguments: args),
                ),
              )
            : SocialDiscoveryScreen(
                viewModel: scope.createDiscoveryViewModel(),
              ),
      SocialRoutes.memberPhotos =>
        args is SocialCandidate
            ? Builder(
                builder: (context) => SocialMemberPhotoGalleryScreen(
                  memberName: args.displayName,
                  memberId: args.id,
                  photoUrls: args.photoUrls,
                  onPhotoSelected: (index) => Navigator.of(context).pushNamed(
                    SocialRoutes.photoViewer,
                    arguments: {
                      'name': args.displayName,
                      'photos': args.photoUrls,
                      'index': index,
                    },
                  ),
                ),
              )
            : args is Map<String, dynamic>
            ? SocialMemberPhotoGalleryScreen(
                memberName: args['name'] as String? ?? 'Member',
                memberId: args['id'] as String? ?? '',
                photoUrls:
                    (args['photos'] as List?)?.cast<String>() ?? const [],
              )
            : SocialDiscoveryScreen(
                viewModel: scope.createDiscoveryViewModel(),
              ),
      SocialRoutes.photoViewer =>
        args is Map<String, dynamic>
            ? SocialPhotoViewerScreen(
                memberName: args['name'] as String? ?? 'Photo',
                photoUrls:
                    (args['photos'] as List?)?.cast<String>() ?? const [],
                initialIndex: args['index'] as int? ?? 0,
              )
            : SocialDiscoveryScreen(
                viewModel: scope.createDiscoveryViewModel(),
              ),
      SocialRoutes.savedProfiles => SocialSavedProfilesScreen(
        savedProfiles: args is List<SocialCandidate> ? args : const [],
      ),
      SocialRoutes.discoveryFilters => Builder(
        builder: (context) {
          final vm = scope.createDiscoveryViewModel();
          final owner = vm.sessionController?.backendSession;
          final api = scope.notificationApiClient;
          final session = scope.sessionController;
          if (api == null || session == null)
            return const SocialAccessDeniedScreen(
              message: 'Saved discovery preferences are unavailable.',
            );
          return SocialDiscoveryLanguagesHost(
            api: api,
            session: session,
            filters: true,
            authorizationChanges: scope.notificationAuthorizationChanges,
            authorize: () {
              if (scope.isDisposed || !scope.isSocialAuthorized)
                throw const HandoffFailure(HandoffIssue.forbidden);
            },
            onOpenLocation: scope.notificationApiClient == null
                ? null
                : () {
                    if (scope.isDisposed || !scope.isSocialAuthorized) return;
                    final repository = scope.createSocialLocationRepository();
                    if (repository == null) return;
                    Navigator.of(context).push<void>(
                      MaterialPageRoute(
                        builder: (_) => SocialLocationScreen(
                          repository: repository,
                          authorizationChanges: Listenable.merge([
                            scope.sessionController,
                            scope.notificationAuthorizationChanges,
                          ]),
                        ),
                      ),
                    );
                  },
            onSaveFilters: (draft, minimum, visible) async {
              if (scope.isDisposed ||
                  !scope.isSocialAuthorized ||
                  owner == null ||
                  owner != vm.sessionController?.backendSession)
                return false;
              return vm.saveMatchingFilters(draft, minimum, visible);
            },
          );
        },
      ),
      SocialRoutes.search => SocialSearchScreen(
        viewModel: args is SocialSearchViewModel
            ? args
            : scope.createSearchViewModel(),
      ),
      SocialRoutes.connections => Builder(
        builder: (context) => SocialConnectionsScreen(
          viewModel: args is SocialRelationshipViewModel
              ? args
              : scope.createRelationshipViewModel(),
          onOpenChat:
              connectionsChatHandlerBuilder?.call(context) ?? onChatHandoff,
          onPrepareConversation:
              onVerifiedConversation == null &&
                  (scope.notificationApiClient == null ||
                      datingProfileId == null)
              ? null
              : (entry) async {
                  final matchId = entry.matchId;
                  if (matchId == null ||
                      scope.isDisposed ||
                      !scope.isSocialAuthorized)
                    return;
                  final session = scope.sessionController;
                  final owner = session?.backendSession;
                  final evidence = scope.accessEvidence;
                  final profile = datingProfileId?.call();
                  final api = scope.notificationApiClient;
                  bool current() =>
                      !scope.isDisposed &&
                      scope.isSocialAuthorized &&
                      scope.accessEvidence == evidence &&
                      owner != null &&
                      session?.backendSession == owner &&
                      session?.activeModule == 'social' &&
                      session?.isModuleHomeAuthorized('social') == true &&
                      datingProfileId?.call() == profile;
                  if (!current()) return;
                  final id = await scope.prepareMatchConversation(
                    entry.profileId,
                    matchId,
                  );
                  if (!context.mounted || !current()) return;
                  if (onVerifiedConversation != null) {
                    onVerifiedConversation!(id);
                    return;
                  }
                  if (session == null ||
                      owner == null ||
                      api == null ||
                      profile == null ||
                      profile == entry.profileId)
                    return;
                  await Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => VerifiedSocialTextChatScreen(
                        api: api,
                        owner: owner,
                        ownProfileId: profile,
                        peerProfileId: entry.profileId,
                        conversationId: id,
                        onBuyCoins: () {
                          if (!context.mounted || !current()) return;
                          final route = SettingsRoutes.onGenerateRoute(
                            const RouteSettings(
                              name: SettingsRoutes.coinWallet,
                            ),
                            session: session,
                            apiClient: api,
                          );
                          if (route != null) Navigator.of(context).push(route);
                        },
                        authorizationChanges: Listenable.merge([
                          session,
                          scope.notificationAuthorizationChanges,
                        ]),
                        isAuthorized: current,
                      ),
                    ),
                  );
                },
          onOpenSentLikes: scope.socialApi == null
              ? null
              : () {
                  if (scope.isDisposed || !scope.isSocialAuthorized) return;
                  Navigator.of(context).pushNamed(SocialRoutes.sentLikes);
                },
          onRevoked: scope.socialApi == null
              ? null
              : () async {
                  if (scope.isDisposed || !scope.isSocialAuthorized) return;
                  await scope.createDiscoveryViewModel().refresh();
                },
          onViewProfile: scope.socialApi == null
              ? null
              : (candidate) async {
                  if (scope.isDisposed || !scope.isSocialAuthorized) return;
                  final owner = scope.sessionController?.backendSession;
                  await Navigator.of(
                    context,
                  ).pushNamed(SocialRoutes.memberProfile, arguments: candidate);
                  if (!context.mounted ||
                      scope.isDisposed ||
                      !scope.isSocialAuthorized ||
                      scope.sessionController?.backendSession != owner)
                    return;
                  final model = args is SocialRelationshipViewModel
                      ? args
                      : scope.createRelationshipViewModel();
                  await model.loadConnections(refresh: true);
                },
        ),
      ),
      SocialRoutes.likes ||
      SocialRoutes.receivedLikes => SocialReceivedLikesScreen(
        viewModel: args is SocialRelationshipViewModel
            ? args
            : scope.createRelationshipViewModel(),
      ),
      SocialRoutes.sentLikes => Builder(
        builder: (context) => SocialSentLikesScreen(
          viewModel: args is SocialRelationshipViewModel
              ? args
              : scope.createRelationshipViewModel(),
          onViewProfile: scope.socialApi == null
              ? null
              : (candidate) async {
                  await Navigator.of(
                    context,
                  ).pushNamed(SocialRoutes.memberProfile, arguments: candidate);
                  if (context.mounted) {
                    final model = args is SocialRelationshipViewModel
                        ? args
                        : scope.createRelationshipViewModel();
                    await model.loadSentLikes(refresh: true);
                  }
                },
        ),
      ),
      SocialRoutes.mutualMatch =>
        args is SocialRelationship
            ? Builder(
                builder: (context) => SocialMutualMatchScreen(
                  relationship: args,
                  communicationBoundary: scope.communicationBoundary,
                  onSendMessage:
                      mutualMatchHandlerBuilder?.call(context) ??
                      onMutualMatchSendMessage,
                ),
              )
            : SocialConnectionsScreen(
                viewModel: scope.createRelationshipViewModel(),
              ),
      SocialRoutes.matchHistory => SocialMatchHistoryScreen(
        historyRecords: args is List<SocialMatchHistoryRecord>
            ? args
            : const [],
      ),
      SocialRoutes.unmatched => SocialUnmatchedScreen(
        targetName: args is String ? args : 'Member',
      ),
      SocialRoutes.preferences => _buildPreferencesScreen(),
      SocialRoutes.discoveryLanguages =>
        scope.notificationApiClient == null || scope.sessionController == null
            ? const SocialAccessDeniedScreen(
                message: 'Discovery preferences are unavailable.',
              )
            : SocialDiscoveryLanguagesHost(
                api: scope.notificationApiClient!,
                session: scope.sessionController!,
                authorizationChanges: scope.notificationAuthorizationChanges,
                authorize: () {
                  if (!scope.isSocialAuthorized)
                    throw const HandoffFailure(HandoffIssue.forbidden);
                },
              ),
      SocialRoutes.zones => Builder(
        builder: (context) {
          final repository = scope.createZoneReadRepository();
          if (repository != null) {
            return SocialZoneReadScreen(
              repository: repository,
              authorizationChanges: Listenable.merge([
                scope.sessionController,
                scope.notificationAuthorizationChanges,
              ]),
              onCreateZone: () =>
                  Navigator.of(context).pushNamed(SocialRoutes.createZone),
              onMyZones: () =>
                  Navigator.of(context).pushNamed(SocialRoutes.myZones),
            );
          }
          return SocialZonesScreen(
            viewModel: scope.zonesViewModel,
            onZoneSelected: (zone) => Navigator.of(
              context,
            ).pushNamed(SocialRoutes.zoneDetails, arguments: zone),
            onCreateZone: () =>
                Navigator.of(context).pushNamed(SocialRoutes.createZone),
            onMyZones: () =>
                Navigator.of(context).pushNamed(SocialRoutes.myZones),
          );
        },
      ),
      SocialRoutes.zoneDiscovery => Builder(
        builder: (context) {
          final repository = scope.createZoneReadRepository();
          return repository == null
              ? SocialZoneDiscoveryScreen(viewModel: scope.zonesViewModel)
              : SocialZoneReadScreen(
                  repository: repository,
                  authorizationChanges: Listenable.merge([
                    scope.sessionController,
                    scope.notificationAuthorizationChanges,
                  ]),
                );
        },
      ),
      SocialRoutes.zoneDetails
          when args is SocialZone &&
              scope.zoneRepository is LiveSocialZoneRepository =>
        LiveSocialZoneDetails(
          zoneId: args.id,
          repository: scope.zoneRepository as LiveSocialZoneRepository,
          viewModel: scope.zonesViewModel,
        ),
      SocialRoutes.zoneDetails =>
        args is SocialZone
            ? Builder(
                builder: (context) {
                  final repository = scope.createZoneReadRepository();
                  if (repository != null) {
                    return SocialZoneReadScreen(
                      repository: repository,
                      authorizationChanges: Listenable.merge([
                        scope.sessionController,
                        scope.notificationAuthorizationChanges,
                      ]),
                      zoneId: args.id,
                      onConfigure:
                          _canOpenZone(
                            args,
                            ZoneManagementPermission.editDetails,
                          )
                          ? () async {
                              await Navigator.of(context).pushNamed<void>(
                                SocialRoutes.zoneManagement,
                                arguments: args,
                              );
                            }
                          : null,
                    );
                  }
                  return SocialZoneDetailsScreen(
                    zone: args,
                    viewModel: scope.zonesViewModel,
                    onMembersPressed:
                        _canOpenZone(args, ZoneManagementPermission.viewMembers)
                        ? () => Navigator.of(
                            context,
                          ).pushNamed(SocialRoutes.zoneMembers, arguments: args)
                        : null,
                    onManagePressed:
                        _canOpenZone(args, ZoneManagementPermission.editDetails)
                        ? () => Navigator.of(context).pushNamed(
                            SocialRoutes.zoneManagement,
                            arguments: args,
                          )
                        : null,
                    onModeratePressed:
                        _canOpenZone(
                          args,
                          ZoneManagementPermission.moderateContent,
                        )
                        ? () => Navigator.of(context).pushNamed(
                            SocialRoutes.zoneModeration,
                            arguments: args,
                          )
                        : null,
                    onGroupChatPressed: args.isJoined
                        ? () => Navigator.of(context).pushNamed(
                            SocialRoutes.groupMessages,
                            arguments: args,
                          )
                        : null,
                    onLiveStagePressed:
                        args.isJoined &&
                            (liveViewerAuthority?.call(args.id) ?? false)
                        ? () => Navigator.of(
                            context,
                          ).pushNamed(SocialRoutes.liveViewer, arguments: args)
                        : null,
                  );
                },
              )
            : SocialZonesScreen(viewModel: scope.zonesViewModel),
      SocialRoutes.zoneMembers =>
        args is SocialZone
            ? _canOpenZone(args, ZoneManagementPermission.viewMembers)
                  ? SocialZoneMembersScreen(
                      zone: args,
                      viewModel: scope.zoneManagementViewModel,
                    )
                  : const SocialAccessDeniedScreen()
            : SocialZonesScreen(viewModel: scope.zonesViewModel),
      SocialRoutes.zoneManagement =>
        args is SocialZone
            ? _canOpenZone(args, ZoneManagementPermission.editDetails)
                  ? Builder(
                      builder: (context) {
                        final repository = scope.createZoneReadRepository();
                        if (repository != null) {
                          return SocialZoneConfigurationScreen(
                            repository: repository,
                            authorizationChanges: Listenable.merge([
                              scope.sessionController,
                              scope.notificationAuthorizationChanges,
                            ]),
                            zoneId: args.id,
                            hasHostAuthority: () =>
                                !scope.isDisposed &&
                                _canOpenZone(
                                  args,
                                  ZoneManagementPermission.editDetails,
                                ),
                          );
                        }
                        return SocialZoneManagementScreen(
                          zone: args,
                          viewModel: scope.zoneManagementViewModel,
                          onManageMembers: () =>
                              Navigator.of(context).pushNamed(
                                SocialRoutes.zoneMembers,
                                arguments: args,
                              ),
                          onModerateZone:
                              _canOpenZone(
                                args,
                                ZoneManagementPermission.moderateContent,
                              )
                              ? () => Navigator.of(context).pushNamed(
                                  SocialRoutes.zoneModeration,
                                  arguments: args,
                                )
                              : null,
                        );
                      },
                    )
                  : const SocialAccessDeniedScreen()
            : SocialZonesScreen(viewModel: scope.zonesViewModel),
      SocialRoutes.zoneModeration =>
        args is SocialZone
            ? _canOpenZone(args, ZoneManagementPermission.moderateContent)
                  ? SocialZoneModerationScreen(
                      zone: args,
                      viewModel: scope.zoneManagementViewModel,
                    )
                  : const SocialAccessDeniedScreen()
            : SocialZonesScreen(viewModel: scope.zonesViewModel),
      SocialRoutes.createZone => Builder(
        builder: (context) {
          final repository = scope.createZoneReadRepository();
          return repository == null
              ? SocialCreateZoneScreen(viewModel: scope.zoneManagementViewModel)
              : SocialZoneConfigurationScreen(
                  repository: repository,
                  authorizationChanges: Listenable.merge([
                    scope.sessionController,
                    scope.notificationAuthorizationChanges,
                  ]),
                );
        },
      ),
      SocialRoutes.myZones => SocialMyZonesScreen(
        viewModel: scope.zonesViewModel,
      ),
      SocialRoutes.groupMessages =>
        args is SocialZone && args.isJoined
            ? _buildGroupMessagesRoute(args)
            : const SocialAccessDeniedScreen(),
      SocialRoutes.liveViewer =>
        args is SocialZone &&
                args.isJoined &&
                (liveViewerAuthority?.call(args.id) ?? false)
            ? LiveStreamingScreen(
                role: LiveStreamRole.viewer,
                status: LiveStreamStatus.unavailable,
                title: args.name,
                hasSessionAuthority: true,
              )
            : const SocialAccessDeniedScreen(),
      SocialRoutes.reportMember =>
        args is SocialCandidate && args.id.trim().isNotEmpty
            ? (onSubmitMemberReport != null
                  ? SafetyReportScreen(
                      module: AndrilModuleType.social,
                      targetId: args.id,
                      targetLabel: args.displayName,
                      onSubmit: onSubmitMemberReport,
                    )
                  : Builder(
                      builder: (context) {
                        final repo = scope.createSocialSafetyRepository();
                        if (repo == null) {
                          return SafetyReportScreen(
                            module: AndrilModuleType.social,
                            targetId: args.id,
                            targetLabel: args.displayName,
                          );
                        }
                        final session = scope.sessionController;
                        return SocialSafetyReportHost(
                          repository: repo,
                          targetProfileId: args.id,
                          targetLabel: args.displayName,
                          isAuthorized: () =>
                              !scope.isDisposed && scope.isSocialAuthorized,
                          authorizationChanges: session == null
                              ? scope.notificationAuthorizationChanges
                              : Listenable.merge([
                                  session,
                                  scope.notificationAuthorizationChanges,
                                ]),
                        );
                      },
                    ))
            : const SocialAccessDeniedScreen(),
      SocialRoutes.personalityIntro => Builder(
        builder: (context) => PersonalityIntroScreen(
          onStart: () => Navigator.of(context).pushNamed(
            SocialRoutes.personalityQuestionnaire,
            arguments: scope.createPersonalityQuestionnaireViewModel(),
          ),
          onSkip: () => Navigator.of(context).maybePop(),
          onRecordSkip: scope.notificationApiClient == null
              ? null
              : () {
                  if (scope.isDisposed || !scope.isSocialAuthorized) return;
                  final repo = scope.createPrivateQuestionnaireRepository();
                  if (repo == null) return;
                  Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => PersonalityRecordedAnswersScreen(
                        repository: repo,
                        authorizationChanges: Listenable.merge([
                          scope.sessionController,
                          scope.notificationAuthorizationChanges,
                        ]),
                        recordSkip: true,
                      ),
                    ),
                  );
                },
        ),
      ),
      SocialRoutes.personalityQuestionnaire => Builder(
        builder: (context) {
          final vm = args is PersonalityQuestionnaireViewModel
              ? args
              : scope.createPersonalityQuestionnaireViewModel();
          return PersonalityQuestionnaireScreen(
            viewModel: vm,
            onCancel: () => Navigator.of(context).maybePop(),
            onComplete: () => Navigator.of(
              context,
            ).pushNamed(SocialRoutes.personalityReview, arguments: vm),
          );
        },
      ),
      SocialRoutes.personalityReview =>
        args is PersonalityQuestionnaireViewModel
            ? Builder(
                builder: (context) => PersonalityReviewScreen(
                  viewModel: args,
                  onEditQuestion: (index) {
                    args.goToQuestion(index);
                    Navigator.of(context).maybePop();
                  },
                  onPersist: scope.notificationApiClient == null
                      ? null
                      : () async {
                          if (scope.isDisposed ||
                              !scope.isSocialAuthorized ||
                              !identical(
                                args,
                                scope.createPersonalityQuestionnaireViewModel(),
                              )) {
                            return false;
                          }
                          return args.submitAnswers();
                        },
                  onDone: () => Navigator.of(context).popUntil(
                    (route) =>
                        route.settings.name == SocialRoutes.home ||
                        route.isFirst,
                  ),
                ),
              )
            : const SocialAccessDeniedScreen(),
      SocialRoutes.personalityAnswers => Builder(
        builder: (context) {
          final repo = scope.createPrivateQuestionnaireRepository();
          if (repo == null) {
            return args is PersonalityQuestionnaireViewModel
                ? PersonalityAnswersScreen(viewModel: args)
                : const SocialAccessDeniedScreen();
          }
          return PersonalityRecordedAnswersScreen(
            repository: repo,
            authorizationChanges: Listenable.merge([
              scope.sessionController,
              scope.notificationAuthorizationChanges,
            ]),
          );
        },
      ),
      SocialRoutes.smartMatching => Builder(
        builder: (context) => SocialSmartMatchingScreen(
          onOpenOwnPersonality: scope.notificationApiClient == null
              ? null
              : () {
                  if (scope.isDisposed || !scope.isSocialAuthorized) return;
                  final repo = scope.createPersonalityEvidenceRepository();
                  if (repo == null) return;
                  Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => SocialPersonalityEvidenceScreen(
                        repository: repo,
                        authorizationChanges: Listenable.merge([
                          scope.sessionController,
                          scope.notificationAuthorizationChanges,
                        ]),
                      ),
                    ),
                  );
                },
        ),
      ),
      SocialRoutes.myProfile => Builder(
        builder: (context) {
          final vm = args is SocialProfileManagementViewModel
              ? args
              : scope.createProfileManagementViewModel();
          return SocialMyProfileScreen(
            viewModel: vm,
            onEditProfile: () => Navigator.of(
              context,
            ).pushNamed(SocialRoutes.editProfile, arguments: vm),
            onTakePersonalityQuiz: () =>
                Navigator.of(context).pushNamed(SocialRoutes.personalityIntro),
            onSettings: () => SettingsNavigation.open(context),
            onDiscoveryPreferences: () =>
                Navigator.of(context).pushNamed(SocialRoutes.preferences),
          );
        },
      ),
      SocialRoutes.editProfile =>
        args is SocialProfileManagementViewModel
            ? SocialEditProfileScreen(viewModel: args)
            : SocialEditProfileScreen(
                viewModel: scope.createProfileManagementViewModel(),
              ),
      SocialRoutes.createProfile =>
        args is SocialProfileViewModel
            ? CreateSocialProfileScreen(viewModel: args)
            : const SocialAccessDeniedScreen(
                message: 'Initial profile setup ViewModel required.',
              ),
      _ => const SocialAccessDeniedScreen(
        message: 'Unhandled destination path.',
      ),
    };

    return MaterialPageRoute<void>(settings: settings, builder: (_) => screen);
  }

  AndrilAccessState get _socialAccessState {
    final status = scope.accessBoundary.evaluateAccess(
      sessionController: scope.sessionController,
      evidence: scope.accessEvidence,
    );
    return switch (status) {
      SocialAccessStatus.underage => AndrilAccessState.ageRestricted,
      SocialAccessStatus.optInRequired => AndrilAccessState.consentRequired,
      SocialAccessStatus.unavailable ||
      SocialAccessStatus.stale => AndrilAccessState.unavailable,
      _ => AndrilAccessState.denied,
    };
  }

  bool _canOpenZone(SocialZone zone, ZoneManagementPermission permission) {
    if (!scope.isSocialAuthorized ||
        !scope.zoneManagementViewModel.isAuthorized)
      return false;
    final evidence = scope.zoneManagementViewModel.permissionEvidence;
    final subject = scope.sessionController?.subject;
    return evidence != null &&
        subject != null &&
        evidence.userId == subject &&
        evidence.zoneId == zone.id &&
        evidence.hasPermission(permission);
  }

  Widget buildNotificationInbox(BuildContext context) => Theme(
    data: SocialPrototypeTheme.lightTheme,
    child:
        (notifications ?? _trustedNotifications())?.build(
          context,
          NotificationModule.social,
        ) ??
        const NotificationsUnavailableScreen(module: NotificationModule.social),
  );

  Future<bool?> _readUnreadIndicator() async {
    if (scope.isDisposed || !scope.isSocialAuthorized) return null;
    final factory = notifications ?? _trustedNotifications();
    if (factory == null) return null;
    final session = factory.sessionController;
    final owner = session.backendSession;
    final profile = factory.moduleProfileId(NotificationModule.social)?.trim();
    bool current() =>
        !scope.isDisposed &&
        scope.isSocialAuthorized &&
        owner != null &&
        session.backendSession == owner &&
        session.activeModule == 'social' &&
        session.isModuleHomeAuthorized('social') &&
        profile != null &&
        profile.isNotEmpty &&
        factory.moduleProfileId(NotificationModule.social)?.trim() == profile;
    if (!current() || owner == null || profile == null) return null;
    try {
      final items =
          await NotificationsHttpRepository(
            sessionController: session,
            apiClient: factory.apiClient,
          ).listNotifications(
            context: NotificationRequestContext(
              module: NotificationModule.social,
              moduleProfileId: profile,
              session: owner,
            ),
            maxItems: 100,
          );
      if (!current()) return null;
      // A bounded list can prove an unread item exists, not a total unread count.
      return items.any((item) => !item.isRead) ? true : null;
    } catch (_) {
      return null;
    }
  }

  NotificationsRouteFactory? _trustedNotifications() {
    if (!scope.isSocialAuthorized) return null;
    final session = scope.sessionController;
    final api = scope.notificationApiClient;
    final evidence = scope.accessEvidence;
    if (session == null || api == null || evidence == null) return null;
    return NotificationsRouteFactory(
      sessionController: session,
      apiClient: api,
      profileChanges: scope.notificationAuthorizationChanges,
      // Only the authenticated boundary may provide the canonical Dating
      // profile binding. Access evidence userId is an account subject.
      moduleProfileId: (module) =>
          module == NotificationModule.social ? datingProfileId?.call() : null,
    );
  }

  Widget _buildGroupMessagesRoute(SocialZone zone) {
    final session = scope.sessionController;
    final owner = session?.backendSession;
    final api = scope.notificationApiClient;
    final profile = datingProfileId?.call();
    final evidence = scope.accessEvidence;
    String? canonicalGroupId;
    try {
      canonicalGroupId = canonicalChatId(zone.id);
    } catch (_) {
      canonicalGroupId = null;
    }
    if (session == null ||
        owner == null ||
        api == null ||
        profile == null ||
        evidence == null ||
        canonicalGroupId == null) {
      return GroupChatRouteFactory.productionConversation(
        AndrilModuleConfig.social,
      );
    }
    return GroupChatRouteFactory.verifiedConversation(
      api: api,
      owner: owner,
      module: AndrilModuleType.social,
      ownProfileId: profile,
      conversationId: canonicalGroupId,
      groupId: canonicalGroupId,
      title: zone.name,
      authorizationChanges: Listenable.merge([
        session,
        scope.notificationAuthorizationChanges,
      ]),
      isAuthorized: () =>
          !scope.isDisposed &&
          scope.isSocialAuthorized &&
          scope.accessEvidence == evidence &&
          session.backendSession == owner &&
          session.activeModule == 'social' &&
          session.isModuleHomeAuthorized('social') &&
          datingProfileId?.call() == profile,
    );
  }
}
