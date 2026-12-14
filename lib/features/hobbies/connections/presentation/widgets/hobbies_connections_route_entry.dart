import '../../../../../shared_core/settings/navigation/settings_navigation.dart';
import 'dart:async';
import 'dart:io';
import '../../../../common/chat/presentation/navigation/group_chat_route_factory.dart';

import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:flutter/material.dart';

import '../../../../common/chat/domain/module_config.dart';
import '../../../../common/chat/presentation/screens/verified_social_text_chat_screen.dart';
import '../../../presentation/widgets/hobbies_bottom_nav_bar.dart';
import '../../data/repositories/http_hobbies_community_repository.dart';
import '../../domain/entities/hobbies_connection.dart';
import '../../domain/entities/hobbies_connection_request.dart';
import '../screens/hobbies_connections_screen.dart';

/// Route-owned wrapper connecting [HobbiesConnectionsScreen] to
/// [HttpHobbiesCommunityRepository] (`/api/v1/hobbies/connections*`).
class HobbiesConnectionsRouteEntry extends StatefulWidget {
  const HobbiesConnectionsRouteEntry({
    super.key,
    required this.repositoryBuilder,
    required this.onBackTap,
    required this.onTabSelected,
    required this.availableNavTabs,
    this.apiClient,
    this.sessionController,
    this.moduleProfileId,
    this.authorizationChanges,
  });

  final HttpHobbiesCommunityRepository Function()? repositoryBuilder;
  final VoidCallback onBackTap;
  final ValueChanged<HobbiesNavTab> onTabSelected;
  final Set<HobbiesNavTab> availableNavTabs;
  final AndrilApiClient? apiClient;
  final SessionController? sessionController;
  final String? Function()? moduleProfileId;
  final Listenable? authorizationChanges;

  @override
  State<HobbiesConnectionsRouteEntry> createState() =>
      _HobbiesConnectionsRouteEntryState();
}

class _HobbiesConnectionsRouteEntryState
    extends State<HobbiesConnectionsRouteEntry> {
  HobbiesConnectionsState _state = HobbiesConnectionsState.loading;
  List<HobbiesConnection>? _connections;
  List<HobbiesConnectionRequest>? _requests;
  Map<String, int> _revisions = const <String, int>{};
  int _activeRequestId = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final builder = widget.repositoryBuilder;
    if (builder == null) {
      setState(() {
        _state = HobbiesConnectionsState.ready;
        _connections = null;
        _requests = null;
      });
      return;
    }

    final requestId = ++_activeRequestId;
    setState(() {
      _state = HobbiesConnectionsState.loading;
    });

    try {
      final snapshot = await builder().listConnections();
      if (!mounted || requestId != _activeRequestId) return;
      setState(() {
        _connections = snapshot.connections;
        _requests = snapshot.requests;
        _revisions = snapshot.revisionsByConnectionId;
        _state = HobbiesConnectionsState.ready;
      });
    } on HandoffFailure catch (e) {
      if (!mounted || requestId != _activeRequestId) return;
      setState(() {
        _connections = null;
        _requests = null;
        _state = _isDenied(e.issue)
            ? HobbiesConnectionsState.accessDenied
            : HobbiesConnectionsState.error;
      });
    } catch (_) {
      if (!mounted || requestId != _activeRequestId) return;
      setState(() {
        _connections = null;
        _requests = null;
        _state = HobbiesConnectionsState.error;
      });
    }
  }

  Future<void> _transition(String connectionId, int action) async {
    final builder = widget.repositoryBuilder;
    if (builder == null) return;
    final expectedRevision = _revisions[connectionId];
    if (expectedRevision == null || expectedRevision < 1) {
      setState(() => _state = HobbiesConnectionsState.error);
      return;
    }
    try {
      await builder().transitionConnection(
        connectionId,
        action: action,
        expectedRevision: expectedRevision,
      );
      if (!mounted) return;
      await _load();
    } on HandoffFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _state = _isDenied(e.issue)
            ? HobbiesConnectionsState.accessDenied
            : HobbiesConnectionsState.error;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _state = HobbiesConnectionsState.error;
      });
    }
  }

  Future<void> _openChat(HobbiesConnection connection) async {
    final api = widget.apiClient;
    final controller = widget.sessionController;
    final ownProfileId = widget.moduleProfileId?.call();
    final owner = controller?.backendSession;
    bool authorized() =>
        mounted &&
        controller != null &&
        owner != null &&
        controller.backendSession == owner &&
        controller.phase == SessionPhase.signedIn &&
        controller.activeModule == 'hobbies' &&
        controller.isModuleHomeAuthorized('hobbies') &&
        widget.moduleProfileId?.call() == ownProfileId &&
        ownProfileId != null &&
        ownProfileId.isNotEmpty;
    if (api == null ||
        controller == null ||
        owner == null ||
        ownProfileId == null ||
        !authorized()) {
      return;
    }
    void authorize() {
      if (!authorized()) throw const HandoffFailure(HandoffIssue.forbidden);
    }

    final conversationId = connection.id;
    try {
      final result = await api.createDirectChatConversation(
        owner,
        module: NotificationModuleWireValue.hobbies,
        conversationId: conversationId,
        peerProfileId: connection.userId,
        authorizeAccess: authorize,
      );
      authorize();
      if (result['conversationId'] != conversationId || !mounted) return;
      final changes = Listenable.merge([
        controller,
        if (widget.authorizationChanges != null) widget.authorizationChanges!,
      ]);
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => VerifiedSocialTextChatScreen(
            onBuyCoins: () {
              if (!authorized()) return;
              final route = SettingsRoutes.onGenerateRoute(
                const RouteSettings(name: SettingsRoutes.coinWallet),
                session: controller,
                apiClient: api,
              );
              if (route != null) Navigator.of(context).push(route);
            },
            api: api,
            owner: owner,
            module: AndrilModuleType.hobbies,
            ownProfileId: ownProfileId,
            peerProfileId: connection.userId,
            conversationId: conversationId,
            realtimeClientBuilder: () => authorized()
                ? GroupChatRouteFactory.realtimeClientForVerifiedConversation(
                    apiOrigin: api.apiOrigin,
                    session: controller,
                    owner: owner,
                    boundModule: 'hobbies',
                    trustedSecurityContext:
                        api.trustedSecurityContext as SecurityContext?,
                  )
                : null,
            authorizationChanges: changes,
            isAuthorized: authorized,
          ),
        ),
      );
    } on HandoffFailure catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.issue == HandoffIssue.forbidden ||
                    error.issue == HandoffIssue.reauthenticationRequired
                ? 'Hobbies conversation access is unavailable.'
                : 'Could not open this conversation. Try again.',
          ),
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open this conversation. Try again.'),
          ),
        );
      }
    }
  }

  static bool _isDenied(HandoffIssue issue) =>
      issue == HandoffIssue.forbidden ||
      issue == HandoffIssue.reauthenticationRequired ||
      issue == HandoffIssue.verificationRequired;

  @override
  Widget build(BuildContext context) {
    return HobbiesConnectionsScreen(
      initialConnections: _connections,
      initialRequests: _requests,
      state: _state,
      onRetry: _load,
      onChatTap: (connection) => unawaited(_openChat(connection)),
      onBackTap: widget.onBackTap,
      onTabSelected: widget.onTabSelected,
      availableNavTabs: widget.availableNavTabs,
      onAcceptRequestTap: (id) =>
          _transition(id, HobbiesConnectionActionCode.accept),
      onDeclineRequestTap: (id) =>
          _transition(id, HobbiesConnectionActionCode.decline),
      onCancelRequestTap: (id) =>
          _transition(id, HobbiesConnectionActionCode.cancel),
    );
  }
}
