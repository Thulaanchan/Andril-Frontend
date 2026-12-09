import 'package:flutter/material.dart';

import '../../../../../core/network/api_client/andril_api_client.dart';
import '../../../../common/groups/data/repositories/hobbies_shared_groups_repository.dart';
import '../../domain/entities/hobbies_club.dart';
import '../screens/hobbies_club_details_screen.dart';

/// Route entry connecting [HobbiesClubDetailsScreen] to
/// [HobbiesSharedGroupsRepository] (`GET /api/v1/groups/{groupId}` +
/// `participation/me`, `join-requests`, `leave`).
class HobbiesClubDetailsRouteEntry extends StatefulWidget {
  const HobbiesClubDetailsRouteEntry({
    super.key,
    required this.clubId,
    required this.repositoryBuilder,
    required this.onBackTap,
  });

  final String clubId;
  final HobbiesSharedGroupsRepository Function() repositoryBuilder;
  final VoidCallback onBackTap;

  @override
  State<HobbiesClubDetailsRouteEntry> createState() =>
      _HobbiesClubDetailsRouteEntryState();
}

class _HobbiesClubDetailsRouteEntryState
    extends State<HobbiesClubDetailsRouteEntry> {
  HobbiesClubDetailsState _state = HobbiesClubDetailsState.loading;
  HobbiesClub? _club;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (widget.clubId.trim().isEmpty) {
      setState(() {
        _state = HobbiesClubDetailsState.empty;
        _club = null;
      });
      return;
    }
    setState(() {
      _state = HobbiesClubDetailsState.loading;
      _errorMessage = null;
    });
    try {
      final repo = widget.repositoryBuilder();
      final rawDetails = await repo.execute(
        SharedGroupOperation.details,
        groupId: widget.clubId,
      );
      final rawParticipation = await repo.execute(
        SharedGroupOperation.participation,
        groupId: widget.clubId,
      );
      if (!mounted) return;
      final details = rawDetails as Map<String, Object?>;
      final participation = rawParticipation as Map<String, Object?>;
      final pState = participation['state'] as int;
      final membershipStatus = switch (pState) {
        1 => HobbiesClubMembershipStatus.pendingApproval,
        2 => HobbiesClubMembershipStatus.member,
        _ => HobbiesClubMembershipStatus.notMember,
      };
      final isPrivate = details['visibility'] == 'private';
      setState(() {
        _club = HobbiesClub(
          id: details['id'] as String,
          name: details['name'] as String,
          description: (details['description'] as String?) ?? '',
          category: 'Club',
          isPrivate: isPrivate,
          isClosed: false,
          membershipStatus: membershipStatus,
          canJoin: !isPrivate &&
              membershipStatus == HobbiesClubMembershipStatus.notMember,
          canRequestJoin: isPrivate &&
              membershipStatus == HobbiesClubMembershipStatus.notMember,
        );
        _state = HobbiesClubDetailsState.ready;
      });
    } on HandoffFailure catch (err) {
      if (!mounted) return;
      setState(() {
        _state = err.issue == HandoffIssue.forbidden ||
                err.issue == HandoffIssue.reauthenticationRequired ||
                err.issue == HandoffIssue.verificationRequired
            ? HobbiesClubDetailsState.accessDenied
            : HobbiesClubDetailsState.error;
        _errorMessage = 'Unable to load club details right now.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _state = HobbiesClubDetailsState.error;
        _errorMessage = 'Unable to load club details right now.';
      });
    }
  }

  Future<void> _runMembershipOp(SharedGroupOperation operation) async {
    try {
      final repo = widget.repositoryBuilder();
      await repo.execute(operation, groupId: widget.clubId);
      if (!mounted) return;
      await _load();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _state = HobbiesClubDetailsState.error;
        _errorMessage = 'Unable to update club membership right now.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return HobbiesClubDetailsScreen(
      club: _club,
      state: _state,
      errorMessage: _errorMessage,
      onBackTap: widget.onBackTap,
      onRetry: _load,
      onJoinClubTap: () => _runMembershipOp(SharedGroupOperation.requestJoin),
      onRequestJoinTap: () =>
          _runMembershipOp(SharedGroupOperation.requestJoin),
      onCancelRequestTap: () =>
          _runMembershipOp(SharedGroupOperation.cancelJoin),
      onLeaveClubTap: () => _runMembershipOp(SharedGroupOperation.leave),
    );
  }
}
