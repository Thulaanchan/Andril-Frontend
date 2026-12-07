import 'package:flutter/material.dart';

import '../../../../../core/network/api_client/andril_api_client.dart';
import '../../../../common/groups/data/repositories/hobbies_shared_groups_repository.dart';
import '../../../presentation/widgets/hobbies_bottom_nav_bar.dart';
import '../../domain/entities/hobbies_club.dart';
import '../screens/hobbies_clubs_discovery_screen.dart';

/// Route entry connecting [HobbiesClubsDiscoveryScreen] to
/// [HobbiesSharedGroupsRepository] (`GET /api/v1/groups/discover`).
class HobbiesClubsDiscoveryRouteEntry extends StatefulWidget {
  const HobbiesClubsDiscoveryRouteEntry({
    super.key,
    required this.repositoryBuilder,
    required this.onBackTap,
    this.onCreateClubTap,
    required this.onClubTap,
    required this.onTabSelected,
    required this.availableNavTabs,
  });

  final HobbiesSharedGroupsRepository Function() repositoryBuilder;
  final VoidCallback onBackTap;
  final VoidCallback? onCreateClubTap;
  final ValueChanged<String> onClubTap;
  final ValueChanged<HobbiesNavTab> onTabSelected;
  final Set<HobbiesNavTab> availableNavTabs;

  @override
  State<HobbiesClubsDiscoveryRouteEntry> createState() =>
      _HobbiesClubsDiscoveryRouteEntryState();
}

class _HobbiesClubsDiscoveryRouteEntryState
    extends State<HobbiesClubsDiscoveryRouteEntry> {
  HobbiesClubsState _state = HobbiesClubsState.loading;
  List<HobbiesClub>? _discoverableClubs;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _state = HobbiesClubsState.loading;
      _errorMessage = null;
    });
    try {
      final repo = widget.repositoryBuilder();
      final result = await repo.execute(SharedGroupOperation.discover);
      if (!mounted) return;
      final rows = result is List ? result : const <Object>[];
      final clubs = rows
          .whereType<Map<String, Object?>>()
          .map(
            (row) => HobbiesClub(
              id: row['id'] as String,
              name: row['name'] as String,
              description: '',
              category: 'Club',
            ),
          )
          .toList(growable: false);
      setState(() {
        _discoverableClubs = clubs;
        _state = HobbiesClubsState.ready;
      });
    } on HandoffFailure catch (err) {
      if (!mounted) return;
      setState(() {
        _state = err.issue == HandoffIssue.forbidden ||
                err.issue == HandoffIssue.reauthenticationRequired ||
                err.issue == HandoffIssue.verificationRequired
            ? HobbiesClubsState.accessDenied
            : HobbiesClubsState.error;
        _errorMessage = 'Unable to load Hobbies clubs right now.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _state = HobbiesClubsState.error;
        _errorMessage = 'Unable to load Hobbies clubs right now.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return HobbiesClubsDiscoveryScreen(
      initialDiscoverableClubs: _discoverableClubs,
      state: _state,
      errorMessage: _errorMessage,
      onRetry: _load,
      onBackTap: widget.onBackTap,
      onCreateClubTap: widget.onCreateClubTap,
      onClubTap: widget.onClubTap,
      onTabSelected: widget.onTabSelected,
      currentTab: HobbiesNavTab.clubs,
      availableNavTabs: widget.availableNavTabs,
    );
  }
}
