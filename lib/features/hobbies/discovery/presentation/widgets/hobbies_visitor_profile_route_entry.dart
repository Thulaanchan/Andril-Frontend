import 'package:flutter/material.dart';

import '../../../../../core/network/api_client/andril_api_client.dart';
import '../../../connections/data/repositories/http_hobbies_community_repository.dart';
import '../../../connections/domain/entities/hobbies_connection_request.dart';
import '../../domain/entities/hobbies_discovery_person.dart';
import '../screens/hobbies_visitor_profile_screen.dart';

/// Shows only a peer returned by the current actor's Hobbies Discovery read.
class HobbiesVisitorProfileRouteEntry extends StatefulWidget {
  const HobbiesVisitorProfileRouteEntry({
    super.key,
    required this.memberId,
    required this.repositoryBuilder,
    required this.onBackTap,
    required this.onConnectionsTap,
  });

  final String memberId;
  final HttpHobbiesCommunityRepository Function() repositoryBuilder;
  final VoidCallback onBackTap;
  final VoidCallback onConnectionsTap;

  @override
  State<HobbiesVisitorProfileRouteEntry> createState() =>
      _HobbiesVisitorProfileRouteEntryState();
}

class _HobbiesVisitorProfileRouteEntryState
    extends State<HobbiesVisitorProfileRouteEntry> {
  late var _read = _load();
  bool _updating = false;

  Future<
    ({
      HobbiesDiscoveryPerson person,
      HobbiesVisitorConnectionStatus status,
      HobbiesConnectionRequest? request,
      int? revision,
    })?
  >
  _load() async {
    final repository = widget.repositoryBuilder();
    final people = await repository.discoverPeople();
    final peer = people
        .where((item) => item.profileId == widget.memberId)
        .firstOrNull;
    if (peer == null) return null;
    final connections = await repository.listConnections();
    final connected = connections.connections.any(
      (item) => item.userId == peer.profileId,
    );
    final request = connections.requests
        .where((item) => item.userId == peer.profileId)
        .firstOrNull;
    final status = connected
        ? HobbiesVisitorConnectionStatus.connected
        : switch (request?.direction) {
            HobbiesConnectionRequestDirection.incoming =>
              HobbiesVisitorConnectionStatus.pendingReceived,
            HobbiesConnectionRequestDirection.outgoing =>
              HobbiesVisitorConnectionStatus.pendingSent,
            null => HobbiesVisitorConnectionStatus.none,
          };
    return (
      person: HobbiesDiscoveryPerson(
        id: peer.profileId,
        displayName: peer.displayName,
        primaryHobby: peer.activityStyle ?? 'Hobbies',
        interests: peer.interests,
        city: '',
        bio: '',
        isVerified: false,
      ),
      status: status,
      request: request,
      revision: connections.revisionsByConnectionId[request?.id],
    );
  }

  Future<void> _update(
    Future<Object?> Function(HttpHobbiesCommunityRepository) action,
  ) async {
    if (_updating) return;
    setState(() => _updating = true);
    try {
      await action(widget.repositoryBuilder());
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to update the connection.')),
      );
    }
    if (!mounted) return;
    setState(() {
      _updating = false;
      _read = _load();
    });
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _read,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return HobbiesVisitorProfileScreen(
          state: HobbiesVisitorProfileState.loading,
          onBackTap: widget.onBackTap,
        );
      }
      if (snapshot.hasError) {
        final error = snapshot.error;
        final denied =
            error is HandoffFailure &&
            const {
              HandoffIssue.forbidden,
              HandoffIssue.reauthenticationRequired,
              HandoffIssue.verificationRequired,
              HandoffIssue.sessionChanged,
            }.contains(error.issue);
        return HobbiesVisitorProfileScreen(
          state: denied
              ? HobbiesVisitorProfileState.accessDenied
              : HobbiesVisitorProfileState.error,
          onRetry: () => setState(() => _read = _load()),
          onBackTap: widget.onBackTap,
        );
      }
      final profile = snapshot.data;
      if (profile == null) {
        return HobbiesVisitorProfileScreen(onBackTap: widget.onBackTap);
      }
      final request = profile.request;
      final revision = profile.revision;
      VoidCallback? transition(int action) =>
          _updating || request == null || revision == null
          ? null
          : () => _update(
              (repo) => repo.transitionConnection(
                request.id,
                action: action,
                expectedRevision: revision,
              ),
            );
      return HobbiesVisitorProfileScreen(
        state: HobbiesVisitorProfileState.ready,
        person: profile.person,
        connectionStatus: profile.status,
        onConnectTap: _updating
            ? null
            : () => _update((repo) => repo.requestConnection(widget.memberId)),
        onCancelRequestTap: transition(HobbiesConnectionActionCode.cancel),
        onAcceptRequestTap: transition(HobbiesConnectionActionCode.accept),
        onConnectionsTap: widget.onConnectionsTap,
        onBackTap: widget.onBackTap,
      );
    },
  );
}
