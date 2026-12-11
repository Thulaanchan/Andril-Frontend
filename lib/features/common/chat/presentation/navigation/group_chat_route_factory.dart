import 'dart:io';

import 'package:flutter/material.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:andril_mobile/features/common/chat/data/realtime/signalr_chat_hub_client.dart';
import 'package:andril_mobile/features/common/chat/domain/group_chat_models.dart';
import 'package:andril_mobile/features/common/chat/domain/module_config.dart';
import 'package:andril_mobile/features/common/chat/presentation/screens/group_chat_screens.dart';
import 'package:andril_mobile/features/common/chat/presentation/screens/verified_group_text_chat_screen.dart';
import '../../../notifications/domain/notification_request_context.dart';
import '../../../notifications/presentation/screens/notifications_route_factory.dart';

/// Safe route seam for module owners. Production routes deliberately remain
/// unavailable until an approved group communication authority is integrated.
class GroupChatRouteFactory {
  const GroupChatRouteFactory._();

  static Widget productionList(
    AndrilModuleConfig moduleConfig, {
    NotificationsRouteFactory? notifications,
    ValueChanged<int>? onDestinationSelected,
    bool showModuleNavigation = true,
  }) =>
      Builder(
          builder: (context) => GroupChatsScreen(
              moduleConfig: moduleConfig,
              showModuleNavigation: showModuleNavigation,
              onDestinationSelected: onDestinationSelected,
              onNotificationsTap: notifications == null
                  ? null
                  : () => Navigator.of(context).push<void>(MaterialPageRoute(
                      builder: (context) => notifications.build(
                          context,
                          NotificationModule
                              .values[moduleConfig.type.index])))));

  static Widget productionConversation(AndrilModuleConfig moduleConfig) =>
      GroupConversationScreen(moduleConfig: moduleConfig);

  static Widget verifiedConversation({
    required AndrilApiClient api,
    required BackendSession owner,
    required AndrilModuleType module,
    required String ownProfileId,
    required String conversationId,
    required String groupId,
    required Listenable authorizationChanges,
    required bool Function() isAuthorized,
    String title = 'Group conversation',
    SignalRChatHubClient? Function()? realtimeClientBuilder,
  }) =>
      VerifiedGroupTextChatScreen(
        api: api,
        owner: owner,
        module: module,
        ownProfileId: ownProfileId,
        conversationId: conversationId,
        groupId: groupId,
        authorizationChanges: authorizationChanges,
        isAuthorized: isAuthorized,
        title: title,
        realtimeClientBuilder: realtimeClientBuilder,
      );

  /// Product SignalR client for an already authorized group conversation.
  /// Returns null when the current backend credential is missing so HTTP
  /// history remains available and no socket is opened anonymously.
  static SignalRChatHubClient? realtimeClientForVerifiedConversation({
    required Uri apiOrigin,
    required SessionController session,
    required BackendSession owner,
    required String boundModule,
    SecurityContext? trustedSecurityContext,
  }) {
    final credential = session.credentialFor(owner);
    final token = credential?.accessToken.trim();
    if (token == null || token.isEmpty) return null;
    return SignalRChatHubClient(
      baseUri: apiOrigin,
      boundModule: boundModule,
      useNegotiate: true,
      trustedSecurityContext: trustedSecurityContext,
      accessTokenProvider: () => session.credentialFor(owner)?.accessToken,
    );
  }

  /// Explicit presentation preview for UI review and tests only.
  static Widget previewList({
    required AndrilModuleConfig moduleConfig,
    required List<GroupChatPreview> groups,
    required bool previewMembershipAuthorized,
  }) =>
      GroupChatsScreen(
        moduleConfig: moduleConfig,
        state: GroupChatSurfaceState.content,
        previewMode: true,
        previewMembershipAuthorized: previewMembershipAuthorized,
        groups: groups,
      );
}
