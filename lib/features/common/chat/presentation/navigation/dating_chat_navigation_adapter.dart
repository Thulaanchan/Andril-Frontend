import 'package:flutter/material.dart';
import 'package:andril_mobile/app/dependencies/registrations/social/social_dependencies.dart';
import 'package:andril_mobile/app/router/routes/social/social_router.dart';
import 'package:andril_mobile/app/router/routes/social/social_routes.dart';
import 'package:andril_mobile/features/social/home/widgets/social_prototype_navigation.dart';
import '../../../notifications/domain/notification_request_context.dart';
import '../../../notifications/presentation/screens/notifications_unavailable_screen.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/features/social/discovery/domain/social_candidate.dart';
import 'package:andril_mobile/features/social/likes_matches/domain/social_relationship.dart';

import '../../preview/dating_chat_preview_host.dart';
import '../lifecycle/module_chat_lifecycle.dart';
import '../../domain/module_config.dart';
import 'dating_chat_handoff_coordinator.dart';

/// M4-owned navigation adapter bridging M5 Dating screens to the M4 Chat system.
///
/// Implements minimal callback wiring and navigation execution for:
/// 1. Dating Home Chat destination ([SocialHomeScreen.onDestinationSelected] index 3).
/// 2. Mutual Match celebration ([SocialMutualMatchScreen.onSendMessage]).
/// 3. Confirmed Connections ([SocialConnectionsScreen.onOpenChat]).
///
/// Preserves M5 visual styling and layout, enforces fail-closed authorization,
/// provides origin-aware back navigation, and remains strictly mock-only.
class DatingChatNavigationAdapter {
  /// The underlying handoff coordinator evaluating navigation requests.
  final DatingChatHandoffCoordinator coordinator;
  final SocialDependenciesScope scope;
  final bool _previewEnabled;
  final SocialRelationship? Function(String) _lookup;
  SessionController? _session;
  String? _subject;
  bool _invalidated = false;
  bool _presenting = false;
  VoidCallback? _unregister;
  ModuleChatLifecycle? _lifecycle;
  WidgetBuilder? _notificationPageBuilder;

  /// Creates a [DatingChatNavigationAdapter].
  ///
  /// Default construction never enables preview or production communication.
  DatingChatNavigationAdapter({required this.scope})
      : _previewEnabled = false,
        _lookup = ((_) => null),
        coordinator = DatingChatHandoffCoordinator(
            isAdult: false, hasSocialOptIn: false, isAuthorized: false) {
    _bind();
  }

  /// Explicit test/preview composition only. Synthetic matches are never grants.
  DatingChatNavigationAdapter.preview({
    required this.scope,
    SocialRelationship? Function(String)? relationshipLookup,
    DatingChatHandoffCoordinator? coordinator,
  })  : _previewEnabled = true,
        _lookup = relationshipLookup ?? defaultMockRelationshipLookup,
        coordinator = coordinator ??
            DatingChatHandoffCoordinator(
              relationshipLookup:
                  relationshipLookup ?? defaultMockRelationshipLookup,
            ) {
    _bind();
  }

  void _bind() {
    _session = scope.isDisposed ? null : scope.sessionController;
    _subject = _session?.subject;
    _session?.addListener(_checkSession);
    _unregister = _session?.registerPrivateStateClearer(dispose);
    if (_previewEnabled && _session != null) {
      _lifecycle = ModuleChatLifecycle.preview(
          session: _session!,
          moduleType: AndrilModuleType.social,
          moduleProfileId: 'preview-social',
          isModuleActive: () => hasPreviewAccess);
    }
  }

  bool get hasPreviewAccess {
    if (!_previewEnabled || _invalidated || scope.isDisposed) return false;
    final evidence = scope.accessEvidence;
    return _subject != null &&
        _session?.subject == _subject &&
        evidence != null &&
        evidence.userId == _subject &&
        !evidence.verifiedAt.isAfter(DateTime.now()) &&
        scope.isSocialAuthorized &&
        coordinator.isAdult &&
        coordinator.hasSocialOptIn &&
        coordinator.isAuthorized;
  }

  void _checkSession() {
    if (!hasPreviewAccess) {
      _invalidated = true;
      coordinator.clearPrivateState();
    }
  }

  void dispose() {
    _lifecycle?.dispose();
    _session?.removeListener(_checkSession);
    _unregister?.call();
    _unregister = null;
    _invalidated = true;
    _notificationPageBuilder = null;
    coordinator.clearPrivateState();
  }

  /// Each handler is bound inside its destination's route context.
  /// No application entrypoint or production composition is changed.
  SocialRouter createPreviewRouter() {
    final router = SocialRouter(
      scope: scope,
      chatDestinationHandlerBuilder: createHomeDestinationHandler,
      mutualMatchHandlerBuilder: createMutualMatchHandler,
      connectionsChatHandlerBuilder: createConnectionsChatHandler,
    );
    _notificationPageBuilder = router.buildNotificationInbox;
    return router;
  }

  bool _canOpen(BuildContext context) =>
      context.mounted &&
      hasPreviewAccess &&
      !_presenting &&
      (ModalRoute.of(context)?.isCurrent ?? false);

  // ---------------------------------------------------------------------------
  // Default Synthetic Mock Relationships (Aira & Ava)
  // ---------------------------------------------------------------------------

  /// Standard mock candidate for Aira.
  static final SocialCandidate mockCandidateAira = SocialCandidate(
    id: 'soc_aira',
    displayName: 'Aira',
    age: 24,
    photoUrls: const ['assets/profile/aira_avatar.png'],
    biography: 'Design & photography enthusiast',
  );

  /// Standard mock candidate for Ava.
  static final SocialCandidate mockCandidateAva = SocialCandidate(
    id: 'soc_ava',
    displayName: 'Ava',
    age: 26,
    photoUrls: const ['assets/profile/ava_avatar.webp'],
    biography: 'Exploring nature and good coffee',
  );

  /// Synthetic preview-only mutual match relationship for Aira.
  static final SocialRelationship mockAiraRelationship = SocialRelationship(
    id: 'rel_aira_01',
    targetProfileId: 'soc_aira',
    candidate: mockCandidateAira,
    state: SocialRelationshipState.matched,
    callerInterest: DirectionalInterest.positive,
    matchEvidence: SocialMatchEvidence(
      matchId: 'match_guid_aira_01',
      matchedAtUtc: DateTime.utc(2026, 11, 20, 10, 30),
    ),
    createdAtUtc: DateTime.utc(2026, 11, 20, 10, 30),
  );

  /// Synthetic preview-only mutual match relationship for Ava.
  static final SocialRelationship mockAvaRelationship = SocialRelationship(
    id: 'rel_ava_01',
    targetProfileId: 'soc_ava',
    candidate: mockCandidateAva,
    state: SocialRelationshipState.matched,
    callerInterest: DirectionalInterest.positive,
    matchEvidence: SocialMatchEvidence(
      matchId: 'match_guid_ava_02',
      matchedAtUtc: DateTime.utc(2026, 11, 21, 14, 0),
    ),
    createdAtUtc: DateTime.utc(2026, 11, 21, 14, 0),
  );

  /// Default mock lookup resolving synthetic relationships for canonical Social personas.
  static SocialRelationship? defaultMockRelationshipLookup(
      String targetProfileId) {
    if (targetProfileId == 'soc_aira') return mockAiraRelationship;
    if (targetProfileId == 'soc_ava') return mockAvaRelationship;
    return null;
  }

  // ---------------------------------------------------------------------------
  // Entry Point 1: Dating Home Chat Destination
  // ---------------------------------------------------------------------------

  /// Evaluates and navigates to the Dating Chat List from the home bottom nav.
  ///
  /// Index `3` opens the Chat list. Any other index is ignored.
  Future<T?> openChatList<T>(
    BuildContext context, {
    String returnLocation = 'social_home',
  }) async {
    if (!_canOpen(context)) return null;
    final intent = coordinator.handleHomeDestinationSelected(
      DatingChatHandoffCoordinator.socialChatTabIndex,
      returnLocation: returnLocation,
    );

    return _presentHandoffIntent<T>(context, intent);
  }

  /// Convenience handler for [SocialHomeScreen.onDestinationSelected].
  ValueChanged<int> createHomeDestinationHandler(BuildContext context) {
    return (destinationIndex) {
      if (destinationIndex == DatingChatHandoffCoordinator.socialChatTabIndex) {
        openChatList(context);
      }
    };
  }

  // ---------------------------------------------------------------------------
  // Entry Point 2: Mutual Match "Send Message" Action (Screen S12)
  // ---------------------------------------------------------------------------

  /// Evaluates and navigates to conversation detail from a mutual match celebration.
  Future<T?> openMutualMatchChat<T>(
    BuildContext context,
    SocialRelationship relationship, {
    String returnLocation = 'mutual_match',
  }) async {
    if (!_canOpen(context)) return null;
    final intent = coordinator.handleMutualMatchSendMessage(
      relationship,
      returnLocation: returnLocation,
    );

    if (intent.isDenied) return _presentHandoffIntent<T>(context, intent);
    return _presentHandoffIntent<T>(
        context,
        coordinator.handleConnectionsOpenChat(relationship.targetProfileId,
            lookup: _lookup, returnLocation: returnLocation));
  }

  /// Convenience handler for [SocialMutualMatchScreen.onSendMessage].
  ValueChanged<SocialRelationship> createMutualMatchHandler(
      BuildContext context) {
    return (relationship) {
      openMutualMatchChat(context, relationship);
    };
  }

  // ---------------------------------------------------------------------------
  // Entry Point 3: Connections "Open Chat" Action (Screen S13)
  // ---------------------------------------------------------------------------

  /// Evaluates and navigates to conversation detail from a confirmed connection card.
  Future<T?> openConnectionsChat<T>(
    BuildContext context,
    String targetProfileId, {
    String returnLocation = 'connections',
  }) async {
    if (!_canOpen(context)) return null;
    final intent = coordinator.handleConnectionsOpenChat(
      targetProfileId,
      lookup: _lookup,
      returnLocation: returnLocation,
    );

    return _presentHandoffIntent<T>(context, intent);
  }

  /// Convenience handler for [SocialConnectionsScreen.onOpenChat].
  ValueChanged<String> createConnectionsChatHandler(
    BuildContext context,
  ) {
    return (targetProfileId) {
      openConnectionsChat(context, targetProfileId);
    };
  }

  // ---------------------------------------------------------------------------
  // Navigation Presentation & Back Navigation
  // ---------------------------------------------------------------------------

  Future<T?> _presentHandoffIntent<T>(
    BuildContext context,
    DatingChatHandoffIntent intent,
  ) async {
    if (!_canOpen(context)) return null;
    _presenting = true;
    try {
      return await Navigator.of(context).push<T>(
        MaterialPageRoute<T>(
          settings: const RouteSettings(name: '/preview/social-chat'),
          builder: (ctx) => DatingChatPreviewHost(
            coordinator: coordinator,
            initialIntent: intent,
            canAccess: () => hasPreviewAccess,
            accessChanges: _session,
            relationshipLookup: _lookup,
            lifecycle: _lifecycle,
            onNotificationsTap: () {
              if (!ctx.mounted ||
                  !hasPreviewAccess ||
                  !(ModalRoute.of(ctx)?.isCurrent ?? false)) return;
              Navigator.of(ctx).push<void>(MaterialPageRoute<void>(
                  builder: (context) =>
                      _notificationPageBuilder?.call(context) ??
                      const NotificationsUnavailableScreen(
                          module: NotificationModule.social)));
            },
            bottomNavigationBar: SocialPrototypeNavigation(
                currentIndex: 3,
                onTap: (index) {
                  if (index == 3 ||
                      !ctx.mounted ||
                      !hasPreviewAccess ||
                      !(ModalRoute.of(ctx)?.isCurrent ?? false)) return;
                  final route = switch (index) {
                    0 => SocialRoutes.home,
                    1 => SocialRoutes.zones,
                    2 => SocialRoutes.discovery,
                    4 => SocialRoutes.myProfile,
                    _ => null
                  };
                  if (route != null) Navigator.of(ctx).pushNamed(route);
                }),
          ),
        ),
      );
    } finally {
      _presenting = false;
      coordinator.clearPrivateState();
    }
  }
}
