import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:flutter/material.dart';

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
  });

  final HttpHobbiesCommunityRepository Function()? repositoryBuilder;
  final VoidCallback onBackTap;
  final ValueChanged<HobbiesNavTab> onTabSelected;
  final Set<HobbiesNavTab> availableNavTabs;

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
