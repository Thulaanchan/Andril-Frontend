import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:flutter/foundation.dart';

import '../../domain/contracts/chat_contract.dart';
import '../../data/contracts/development_chat_transport.dart';
import '../../data/repositories/development_contract_chat_repository.dart';
import '../../data/repositories/http_development_chat_transport.dart';
import '../../data/repositories/preview_chat_repository.dart';
import '../lifecycle/module_chat_lifecycle.dart';
import '../viewmodels/chat_viewmodel.dart';

/// Explicit constructor injection following existing feature scopes. Nothing is
/// registered with product routers, Dio or authentication. No endpoint exists to
/// safely bind the existing preview-only screens to a production repository.
class ChatDependencies {
  static ChatViewModel unavailableProduction(
          {required ModuleChatLifecycle lifecycle,
          required ChatRequestScope scope}) =>
      developmentPreparation(
          lifecycle: lifecycle,
          scope: scope,
          transport: UnavailableProductionChatTransport());
  static ChatViewModel developmentPreparation(
      {required ModuleChatLifecycle lifecycle,
      required ChatRequestScope scope,
      required DevelopmentChatTransport transport}) {
    final ticket = lifecycle.generation;
    return ChatViewModel(
        lifecycle: lifecycle,
        repository: DevelopmentContractChatRepository(
            scope: scope,
            transport: transport,
            isCurrent: () =>
                lifecycle.isCurrent(ticket) &&
                lifecycle.session.subject == scope.subject &&
                lifecycle.moduleType == scope.module &&
                lifecycle.moduleProfileId.toLowerCase() == scope.profileId));
  }

  static ChatViewModel httpDevelopment({
    required ModuleChatLifecycle lifecycle,
    required ChatRequestScope scope,
    required SessionController sessionController,
    required AndrilApiClient apiClient,
    required VoidCallback authorizeAccess,
    String? groupId,
  }) =>
      developmentPreparation(
        lifecycle: lifecycle,
        scope: scope,
        transport: HttpDevelopmentChatTransport(
          api: apiClient,
          session: sessionController,
          authorizeAccess: authorizeAccess,
          groupId: groupId,
        ),
      );

  static ChatViewModel preview(
          {required ModuleChatLifecycle lifecycle,
          required ChatRequestScope scope,
          required Iterable<CanonicalChatMessage> samples}) =>
      ChatViewModel(
          lifecycle: lifecycle,
          repository: PreviewChatRepository(scope: scope, samples: samples));
}
